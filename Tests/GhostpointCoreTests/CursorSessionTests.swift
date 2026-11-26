import Foundation
import Testing
@testable import GhostpointCore

@MainActor
struct CursorSessionTests {
    let cursor = FakeCursor()
    let clock = FakeScheduler()
    let session: CursorSession

    init() {
        session = CursorSession(driver: cursor, scheduler: clock)
    }

    // MARK: Toggle

    @Test func toggleHidesThenShowsAndUnwindsEveryHide() {
        session.toggle()
        #expect(session.isHidden)
        #expect(!cursor.isCursorVisible)

        cursor.otherAppShowsCursor()
        session.noteActivity() // re-hide stacks a second hide
        #expect(cursor.hideCount == 2)

        session.toggle()
        #expect(!session.isHidden)
        #expect(cursor.isCursorVisible)
        #expect(cursor.hideCount == 0)
    }

    @Test func onChangeFiresOnToggle() {
        var changes = 0
        session.onChange = { changes += 1 }
        session.setHidden(true)
        session.setHidden(true) // no-op
        session.setHidden(false)
        #expect(changes == 2)
    }

    @Test func noTimersRunWhileVisible() {
        session.setHidden(true)
        #expect(!clock.pending.isEmpty)
        session.setHidden(false)
        #expect(clock.pending.isEmpty)
        session.noteActivity()
        #expect(clock.pending.isEmpty)
    }

    // MARK: Watcher

    @Test func activityReHidesImmediately() {
        session.setHidden(true)
        cursor.otherAppShowsCursor()
        session.noteActivity()
        #expect(!cursor.isCursorVisible)
    }

    @Test func tickReHidesWithoutActivity() {
        session.setHidden(true)
        clock.advance(by: 5) // well past the burst
        cursor.otherAppShowsCursor()
        clock.advance(by: 0.5)
        #expect(!cursor.isCursorVisible)
    }

    @Test func checksFastAfterActivityThenSlowsDown() {
        session.setHidden(true)
        #expect(clock.pending.map(\.delay) == [Timing().fastInterval])

        clock.advance(by: 1.1) // burst over
        let slow = clock.pending
        #expect(slow.count == 1)
        #expect(slow[0].delay == Timing().slowInterval)
        #expect(slow[0].tolerance > 0)

        session.noteActivity()
        #expect(clock.pending.map(\.delay) == [Timing().fastInterval])
    }

    @Test func repeatedActivityDoesNotStackTimers() {
        session.setHidden(true)
        for _ in 0..<100 { session.noteActivity() }
        #expect(clock.pending.count == 1)
    }

    // MARK: Hold-to-reveal

    @Test func holdingRevealModifierRevealsAfterDelayAndReleaseHides() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.4)
        #expect(!session.isRevealing)
        #expect(!cursor.isCursorVisible)

        clock.advance(by: 0.2)
        #expect(session.isRevealing)
        #expect(cursor.isCursorVisible)
        #expect(session.isHidden) // still "on", just revealed

        session.modifiersChanged([])
        #expect(!session.isRevealing)
        #expect(!cursor.isCursorVisible)
    }

    @Test func shortPressDoesNotReveal() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.0)
        session.modifiersChanged([])
        clock.advance(by: 2)
        #expect(!session.isRevealing)
        #expect(!cursor.isCursorVisible)
    }

    @Test func changingOtherModifiersRestartsCountdown() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.0)
        session.modifiersChanged([.command, .shift])
        clock.advance(by: 1.0)
        #expect(!session.isRevealing)
        clock.advance(by: 0.6)
        #expect(session.isRevealing)
    }

    @Test func staysRevealedWhileKeyHeldEvenIfOthersChange() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.6)
        session.modifiersChanged([.command, .shift])
        #expect(session.isRevealing)
    }

    @Test func watcherDoesNotFightReveal() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.6)
        session.noteActivity()
        clock.advance(by: 2)
        #expect(cursor.isCursorVisible)
    }

    @Test func otherModifierDoesNotReveal() {
        session.setHidden(true)
        session.modifiersChanged(.option)
        clock.advance(by: 3)
        #expect(!session.isRevealing)
    }

    @Test func offDisablesReveal() {
        session.setRevealModifier(.off)
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 3)
        #expect(!session.isRevealing)
        #expect(!cursor.isCursorVisible)
    }

    @Test func customModifierReveals() {
        session.setRevealModifier(.option)
        session.setHidden(true)
        session.modifiersChanged(.option)
        clock.advance(by: 1.6)
        #expect(session.isRevealing)
    }

    @Test func switchingModifierWhileRevealedConceals() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.6)
        session.setRevealModifier(.control)
        #expect(!session.isRevealing)
        #expect(!cursor.isCursorVisible)
    }

    @Test func holdingWhileVisibleDoesNothing() {
        session.modifiersChanged(.command)
        clock.advance(by: 3)
        #expect(!session.isRevealing)
        #expect(clock.pending.isEmpty)
    }

    @Test func showingWhileRevealedLeavesCursorVisibleAndBalanced() {
        session.setHidden(true)
        session.modifiersChanged(.command)
        clock.advance(by: 1.6)
        session.setHidden(false)
        session.modifiersChanged([])
        #expect(cursor.isCursorVisible)
        #expect(cursor.hideCount == 0)
        #expect(!session.isRevealing)
    }

    @Test func sampledModifiersDriveRevealWhenNotificationsAreMissing() {
        var held: ModifierKeys = []
        session.sampleModifiers = { held }
        session.setHidden(true)
        held = .command
        clock.advance(by: 0.5) // a tick samples ⌘ and starts the countdown
        clock.advance(by: 1.6)
        #expect(session.isRevealing)
        held = []
        clock.advance(by: 0.6)
        #expect(!session.isRevealing)
    }
}
