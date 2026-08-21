//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift open source project
//
// Copyright (c) 2026 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See http://swift.org/LICENSE.txt for license information
// See http://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

@testable import Basics
import Dispatch
import Testing

struct CancellatorDeadlineTests {
    @Test(arguments: [Duration.seconds(30), .seconds(86_400), .seconds(1), .milliseconds(100), .nanoseconds(1)])
    func handlersReceiveFourFifthsOfTheWindow(window: Duration) {
        let now = SuspendingClock.now
        let allotted = Cancellator.handlersDeadline(for: now + window, at: now) - now

        // Stated as a ratio, so the expectation performs no division of its own. It holds exactly for any
        // window that is a multiple of 5 attoseconds, which every argument above is.
        #expect(allotted * 5 == window * 4)
    }

    @Test(arguments: [Duration.seconds(30), .milliseconds(1), .zero])
    func anElapsedDeadlineIsNotExtended(elapsed: Duration) {
        let now = SuspendingClock.now
        let deadline = now - elapsed

        #expect(Cancellator.handlersDeadline(for: deadline, at: now) == deadline)
    }

    @Test(arguments: [
        (Duration.seconds(30), Int64(30_000_000_000)),
        (.milliseconds(80), 80_000_000),
        (.zero, 0),
        (.seconds(-30), -30_000_000_000),
    ])
    func dispatchTimeCarriesTheOffsetFromNow(offset: Duration, nanoseconds: Int64) {
        let base = DispatchTime.now()
        let now = SuspendingClock.now

        // Injecting both readings is what makes this exact: the accessor's own reads would otherwise land
        // between the test's, and only a tolerance could absorb the gap. `Double(nanoseconds) / 1e9` reaches
        // the same `Double` as `offset.timeInterval` by different arithmetic, so the two sides stay independent.
        #expect((now + offset).dispatchTime(from: base, at: now) == base + Double(nanoseconds) / 1e9)
    }

    @Test
    func theDefaultReadingsAreBothTakenAtTheCallSite() {
        let offset = Duration.seconds(30)
        let before = DispatchTime.now()
        let converted = (SuspendingClock.now + offset).dispatchTime()

        // Bounds the defaults rather than pinning them, since the readings they take cannot be observed from
        // here. `dispatchTimeCarriesTheOffsetFromNow` is what pins the arithmetic they feed.
        #expect(converted > before)
        #expect(converted < DispatchTime.now() + (offset + .seconds(1)).timeInterval)
    }
}
