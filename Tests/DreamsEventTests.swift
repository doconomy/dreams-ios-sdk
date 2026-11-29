//
//  DreamsEventTests
//  DreamsTests
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import XCTest
@testable import Dreams

final class DreamsEventTests: XCTestCase {

    func test_events_areEquatableByCase() {
        XCTAssertEqual(DreamsEvent.ready, .ready)
        XCTAssertEqual(DreamsEvent.exitRequested, .exitRequested)
        XCTAssertNotEqual(DreamsEvent.ready, .exitRequested)

        XCTAssertEqual(DreamsEvent.credentialsExpired(requestId: "a"), .credentialsExpired(requestId: "a"))
        XCTAssertNotEqual(DreamsEvent.credentialsExpired(requestId: "a"), .credentialsExpired(requestId: "b"))

        XCTAssertEqual(DreamsNavigationState(canGoBack: true), DreamsNavigationState(canGoBack: true))
        XCTAssertNotEqual(DreamsNavigationState(canGoBack: true), DreamsNavigationState(canGoBack: false))
    }

    func test_fullParityEvents_areEquatable() {
        XCTAssertEqual(
            DreamsEvent.telemetry(name: "tap", payload: ["a": 1]),
            .telemetry(name: "tap", payload: ["a": 1])
        )
        XCTAssertNotEqual(
            DreamsEvent.telemetry(name: "tap", payload: ["a": 1]),
            .telemetry(name: "tap", payload: ["a": 2])
        )
        XCTAssertNotEqual(
            DreamsEvent.telemetry(name: "tap", payload: ["a": 1]),
            .telemetry(name: "scroll", payload: ["a": 1])
        )

        XCTAssertEqual(
            DreamsEvent.accountProvisionInitiated(requestId: "r"),
            .accountProvisionInitiated(requestId: "r")
        )
        XCTAssertNotEqual(
            DreamsEvent.accountProvisionInitiated(requestId: "r"),
            .accountProvisionInitiated(requestId: "s")
        )

        XCTAssertEqual(
            DreamsEvent.transferConsentRequested(requestId: "r", consentId: "c"),
            .transferConsentRequested(requestId: "r", consentId: "c")
        )
        XCTAssertNotEqual(
            DreamsEvent.transferConsentRequested(requestId: "r", consentId: "c"),
            .transferConsentRequested(requestId: "r", consentId: "d")
        )

        XCTAssertEqual(
            DreamsEvent.accountRequested(requestId: "r", dream: ["id": "1"]),
            .accountRequested(requestId: "r", dream: ["id": "1"])
        )
        XCTAssertNotEqual(
            DreamsEvent.accountRequested(requestId: "r", dream: ["id": "1"]),
            .accountRequested(requestId: "r", dream: ["id": "2"])
        )

        XCTAssertNotEqual(DreamsEvent.ready, .telemetry(name: "tap", payload: [:]))
    }
}
