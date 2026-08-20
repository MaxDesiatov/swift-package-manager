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

import Basics
import Testing

struct DurationExtensionsTests {
    @Test(arguments: [
        (duration: Duration.nanoseconds(3_000_000_000), rendered: "3.00s", timeInterval: 3.0),
        (duration: Duration.nanoseconds(1_500_000_000), rendered: "1.50s", timeInterval: 1.5),
        (duration: Duration.nanoseconds(500_000_000), rendered: "0.50s", timeInterval: 0.5),
        (duration: Duration.nanoseconds(7_000_000), rendered: "0.01s", timeInterval: 0.007),
        (duration: Duration.nanoseconds(10_000), rendered: "0.00s", timeInterval: 1e-05),
        (duration: Duration.nanoseconds(0), rendered: "0.00s", timeInterval: 0.0),
        (duration: Duration.nanoseconds(-10_000_000_000), rendered: "-10.00s", timeInterval: -10.0),
        // Negative durations carry a negative attoseconds component, so it is added, not subtracted.
        (duration: Duration.nanoseconds(-1_500_000_000), rendered: "-1.50s", timeInterval: -1.5),
        (duration: Duration.nanoseconds(-1_000_000), rendered: "-0.00s", timeInterval: -0.001),
        (duration: Duration(secondsComponent: 0, attosecondsComponent: 1), rendered: "0.00s", timeInterval: 1e-18),
        (duration: Duration.milliseconds(-1_999), rendered: "-2.00s", timeInterval: -1.999),
        (duration: Duration.milliseconds(1_999), rendered: "2.00s", timeInterval: 1.999),
        (duration: Duration.microseconds(1_500), rendered: "0.00s", timeInterval: 0.0015),
    ])
    func rendersSecondsToTwoPlaces(duration: Duration, rendered: String, timeInterval: Double) {
        #expect(duration.descriptionInSeconds == rendered)
        #expect(duration.timeInterval == timeInterval)
    }
}
