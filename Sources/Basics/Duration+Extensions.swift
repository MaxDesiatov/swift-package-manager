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

import struct Foundation.TimeInterval

extension Duration {
    /// The duration as fractional seconds.
    public var timeInterval: TimeInterval {
        let components = self.components
        return TimeInterval(components.seconds) + TimeInterval(components.attoseconds) / 1e18
    }

    /// The duration in seconds to two decimal places, suffixed with `s`: `"0.50s"`.
    ///
    /// Adding a `locale:` argument here would localise the decimal separator; the documented output
    /// uses a period.
    public var descriptionInSeconds: String {
        String(format: "%.2f", self.timeInterval) + "s"
    }
}
