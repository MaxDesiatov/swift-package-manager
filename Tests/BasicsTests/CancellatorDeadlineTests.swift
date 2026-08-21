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
import _InternalTestSupport
import Testing

import class Foundation.Thread

struct CancellatorDeadlineTests {
    private struct Cycle {
        let allotted: Duration?
        let cancelled: Int
    }

    /// Cancels with a deadline `window` away from the moment the cycle starts, and reports how much of
    /// that window the registered handler was given.
    ///
    /// `_cancel` runs on a thread of its own, for two reasons. It blocks its caller until its handlers
    /// finish or the deadline expires, and parking a cooperative thread in that wait can starve the handler
    /// tasks it is waiting for. Reading the clock on that same thread keeps scheduling delay out of the
    /// measurement: `_cancel` divides the window that remains when *it* runs, so a deadline built before
    /// the hop leaves that delay in the result.
    private func cancellationCycle(
        window: Duration,
        observabilityScope: ObservabilityScope
    ) async throws -> Cycle {
        let cancellator = Cancellator(observabilityScope: observabilityScope)
        let received = ThreadSafeBox<SuspendingClock.Instant?>()
        cancellator.register(name: "probe") { (handlerDeadline: SuspendingClock.Instant) in
            received.put(handlerDeadline)
        }

        typealias Started = (start: SuspendingClock.Instant, cancelled: Int)
        let started = await withCheckedContinuation { (continuation: CheckedContinuation<Started, Never>) in
            Thread.detachNewThread {
                let start = SuspendingClock.now
                continuation.resume(returning: (start, cancellator._cancel(deadline: start + window)))
            }
        }

        // An elapsed deadline expires the wait inside `_cancel` before the handler has run.
        for _ in 0 ..< 500 {
            if received.get() != nil {
                break
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        return Cycle(allotted: received.get().map { $0 - started.start }, cancelled: started.cancelled)
    }

    @Test
    func handlersReceiveFourFifthsOfTheWindow() async throws {
        let observability = ObservabilitySystem.makeForTesting()
        // Wide enough that a loaded machine still schedules the handler inside the window.
        let window = Duration.seconds(30)
        let cycle = try await self.cancellationCycle(window: window, observabilityScope: observability.topScope)

        #expect(cycle.cancelled == 1)
        let allotted = try #require(cycle.allotted, "the handler task was not scheduled within five seconds")
        #expect(allotted >= window * 4 / 5)
        #expect(allotted < window * 4 / 5 + .milliseconds(100))
        // A conversion yielding an elapsed deadline would expire the cycle's own wait and warn.
        expectNoDiagnostics(observability.diagnostics)
    }

    @Test
    func anElapsedDeadlineIsNotExtended() async throws {
        let observability = ObservabilitySystem.makeForTesting()
        let cycle = try await self.cancellationCycle(
            window: .seconds(-30),
            observabilityScope: observability.topScope
        )

        let allotted = try #require(cycle.allotted, "the handler task was not scheduled within five seconds")
        #expect(allotted == .seconds(-30))
    }
}
