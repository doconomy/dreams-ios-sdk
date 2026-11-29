//
//  DreamsSessionTests
//  DreamsTests
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import XCTest
import WebKit
@testable import Dreams

final class DreamsSessionTests: XCTestCase {

    private final class EventBox: @unchecked Sendable {
        private let lock = NSLock()
        private var storage: [DreamsEvent] = []

        func append(_ event: DreamsEvent) {
            lock.lock()
            storage.append(event)
            lock.unlock()
        }

        var events: [DreamsEvent] {
            lock.lock()
            defer { lock.unlock() }
            return storage
        }
    }

    private func makeSession(canGoBack: Bool = false) -> (DreamsSession, WebViewSpy, DreamsNetworkInteractingSpy) {
        let webView = WebViewSpy(configuration: WKWebViewConfiguration())
        webView.canGoBack = canGoBack
        let interaction = DreamsNetworkInteractingSpy()
        let session = DreamsSession(webView: webView, interaction: interaction)
        return (session, webView, interaction)
    }

    private func collect(_ stream: AsyncStream<DreamsEvent>) -> [DreamsEvent] {
        let box = EventBox()
        let semaphore = DispatchSemaphore(value: 0)
        Task.detached {
            for await event in stream {
                box.append(event)
            }
            semaphore.signal()
        }
        semaphore.wait()
        return box.events
    }

    private func drainBuffered(_ stream: AsyncStream<DreamsEvent>, expecting count: Int) -> [DreamsEvent] {
        let box = EventBox()
        let semaphore = DispatchSemaphore(value: 0)
        Task.detached {
            var iterator = stream.makeAsyncIterator()
            for _ in 0..<count {
                guard let event = await iterator.next() else { break }
                box.append(event)
            }
            semaphore.signal()
        }
        semaphore.wait()
        return box.events
    }

    func test_back_whenCanGoBack_popsHistory_andEmitsNothing() {
        let (session, webView, _) = makeSession(canGoBack: true)
        let stream = session.events

        session.back()
        session.end()

        XCTAssertEqual(webView.goBackCallCount, 1)
        XCTAssertTrue(collect(stream).isEmpty)
    }

    func test_back_whenCannotGoBack_emitsExitRequested_andDoesNotPop() {
        let (session, webView, _) = makeSession(canGoBack: false)
        let stream = session.events

        session.back()
        session.end()

        XCTAssertEqual(collect(stream), [.exitRequested])
        XCTAssertEqual(webView.goBackCallCount, 0)
    }

    func test_navigationState_reflectsWebViewCanGoBack() {
        let (sessionCanGoBack, _, _) = makeSession(canGoBack: true)
        XCTAssertEqual(sessionCanGoBack.navigation, DreamsNavigationState(canGoBack: true))

        let (sessionRoot, _, _) = makeSession(canGoBack: false)
        XCTAssertEqual(sessionRoot.navigation, DreamsNavigationState(canGoBack: false))
    }

    func test_back_afterEnd_isNoOp() {
        let (session, webView, _) = makeSession(canGoBack: false)
        let stream = session.events

        session.end()
        session.back()

        XCTAssertTrue(collect(stream).isEmpty)
        XCTAssertEqual(webView.goBackCallCount, 0)
    }

    func test_exitRequested_bufferedBeforeSubscriberAttaches() {
        let (session, _, _) = makeSession(canGoBack: false)
        let stream = session.events

        session.back()
        session.back()
        session.end()

        XCTAssertEqual(collect(stream), [.exitRequested, .exitRequested])
    }

    func test_updateCredentials_unknownRequestId_isIgnored() {
        let (session, _, _) = makeSession(canGoBack: false)
        let stream = session.events

        session.updateCredentials(requestId: "unknown", credentials: DreamsCredentials(idToken: "token"))
        session.back()
        session.end()

        XCTAssertEqual(collect(stream), [.exitRequested])
    }

    func test_telemetryEvent_isEmitted() {
        let (session, _, interaction) = makeSession()
        let stream = session.events

        interaction.useDelegates.first?.handleDreamsTelemetryEvent(name: "tap", payload: ["screen": "home"])

        XCTAssertEqual(drainBuffered(stream, expecting: 1), [.telemetry(name: "tap", payload: ["screen": "home"])])
    }

    func test_accountProvisionInitiated_emitsEvent_andIntentAnswers() {
        let (session, _, interaction) = makeSession()
        let stream = session.events

        var answered = false
        interaction.useDelegates.first?.handleDreamsAccountProvisionInitiated { answered = true }

        let events = drainBuffered(stream, expecting: 1)
        guard case let .accountProvisionInitiated(requestId) = events.first else {
            return XCTFail("expected accountProvisionInitiated event")
        }

        session.accountProvisionInitiated(requestId: requestId)
        XCTAssertTrue(answered)
    }

    func test_transferConsentRequested_emitsEvent_andSucceededIntentAnswers() {
        let (session, _, interaction) = makeSession()
        let stream = session.events

        var result: Result<TransferConsentSuccess, TransferConsentError>?
        interaction.useDelegates.first?.handleDreamsTransferConsentRequested(requestId: "r1", consentId: "c1") { result = $0 }

        XCTAssertEqual(drainBuffered(stream, expecting: 1), [.transferConsentRequested(requestId: "r1", consentId: "c1")])

        session.transferConsentSucceeded(requestId: "r1", consentId: "c1", consentRef: "ref1")
        guard case let .success(success)? = result else {
            return XCTFail("expected transfer consent success")
        }
        XCTAssertEqual(success.consentRef, "ref1")
    }

    func test_transferConsentRequested_cancelledIntentAnswers() {
        let (session, _, interaction) = makeSession()
        _ = session.events

        var result: Result<TransferConsentSuccess, TransferConsentError>?
        interaction.useDelegates.first?.handleDreamsTransferConsentRequested(requestId: "r2", consentId: "c2") { result = $0 }

        session.transferConsentCancelled(requestId: "r2", consentId: "c2")
        guard case let .failure(error)? = result else {
            return XCTFail("expected transfer consent failure")
        }
        XCTAssertEqual(error.consentId, "c2")
    }

    func test_accountRequested_emitsEvent_andSucceededIntentAnswers() {
        let (session, _, interaction) = makeSession()
        let stream = session.events

        var result: Result<AccountRequestedSuccess, AccountRequestedError>?
        interaction.useDelegates.first?.handleDreamsAccountRequested(requestId: "r3", dream: ["id": "d1"]) { result = $0 }

        XCTAssertEqual(drainBuffered(stream, expecting: 1), [.accountRequested(requestId: "r3", dream: ["id": "d1"])])

        session.accountRequestedSucceeded(requestId: "r3")
        guard case let .success(success)? = result else {
            return XCTFail("expected account requested success")
        }
        XCTAssertEqual(success.requestId, "r3")
    }

    func test_accountRequested_failedIntentAnswers() {
        let (session, _, interaction) = makeSession()
        _ = session.events

        var result: Result<AccountRequestedSuccess, AccountRequestedError>?
        interaction.useDelegates.first?.handleDreamsAccountRequested(requestId: "r4", dream: ["id": "d2"]) { result = $0 }

        session.accountRequestedFailed(requestId: "r4", reason: "nope")
        guard case let .failure(error)? = result else {
            return XCTFail("expected account requested failure")
        }
        XCTAssertEqual(error.requestId, "r4")
        XCTAssertEqual(error.reason, "nope")
    }
}
