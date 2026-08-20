//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift open source project
//
// Copyright (c) 2020-2023 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See http://swift.org/LICENSE.txt for license information
// See http://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

import Foundation

public struct HTTPClientConfiguration: Sendable {
    // FIXME: this should be unified with ``AuthorizationProvider`` protocol or renamed to avoid unintended shadowing.
    public typealias AuthorizationProvider = @Sendable (URL)
        -> String?

    public init(
        requestHeaders: HTTPClientHeaders? = nil,
        requestTimeout: Duration? = nil,
        authorizationProvider: AuthorizationProvider? = nil,
        retryStrategy: HTTPClientRetryStrategy? = nil,
        circuitBreakerStrategy: HTTPClientCircuitBreakerStrategy? = nil,
        maxConcurrentRequests: Int? = nil,
        maxConcurrentRequestsPerHost: Int? = nil
    ) {
        self.requestHeaders = requestHeaders
        self.requestTimeout = requestTimeout
        self.authorizationProvider = authorizationProvider
        self.retryStrategy = retryStrategy
        self.circuitBreakerStrategy = circuitBreakerStrategy
        self.maxConcurrentRequests = maxConcurrentRequests
        self.maxConcurrentRequestsPerHost = maxConcurrentRequestsPerHost
    }

    public var requestHeaders: HTTPClientHeaders?
    public var requestTimeout: Duration?
    public var authorizationProvider: AuthorizationProvider?
    public var retryStrategy: HTTPClientRetryStrategy?
    public var circuitBreakerStrategy: HTTPClientCircuitBreakerStrategy?
    public var maxConcurrentRequests: Int?
    public var maxConcurrentRequestsPerHost: Int?
}

/// Makes `maxAttempts` attempts in total, doubling the delay before each retry and adding 1 to 10
/// milliseconds of jitter.
public struct HTTPClientRetryStrategy: Sendable {
    public var maxAttempts: Int
    public var baseDelay: Duration

    public init(maxAttempts: Int, baseDelay: Duration) {
        self.maxAttempts = maxAttempts
        self.baseDelay = baseDelay
    }
}

extension HTTPClientRetryStrategy {
    /// `1 << n` reaches the sign bit at `n == Int.bitWidth - 1`, which is 31 where `Int` is 32 bits
    /// wide. 2^30 already exceeds any practical retry window.
    static let maximumBackoffDoublings = 30

    /// The delay to wait after request `requestNumber` failed, or `nil` once the attempts are exhausted.
    func retryDelay(forRequestNumber requestNumber: Int) -> Duration? {
        guard requestNumber < self.maxAttempts - 1 else {
            return nil
        }
        let exponential = 1 << min(requestNumber, Self.maximumBackoffDoublings)
        return self.baseDelay * exponential + .milliseconds(Int.random(in: 1 ... 10))
    }
}

/// Rejects requests to a host that has returned `maxErrors` errors, until `age` has elapsed since the last one.
public struct HTTPClientCircuitBreakerStrategy: Sendable {
    public var maxErrors: Int
    public var age: Duration

    public init(maxErrors: Int, age: Duration) {
        self.maxErrors = maxErrors
        self.age = age
    }
}

extension HTTPClientCircuitBreakerStrategy {
    func isOpen(errorCount: Int, lastError: Date, now: Date = Date()) -> Bool {
        errorCount >= self.maxErrors && now.timeIntervalSince(lastError) <= self.age.timeInterval
    }
}
