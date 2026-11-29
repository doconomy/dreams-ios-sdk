//
//  DreamsSession
//  Dreams
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import Foundation
import WebKit

public final class DreamsSession: ObservableObject {

    @Published public private(set) var navigation: DreamsNavigationState

    public var events: AsyncStream<DreamsEvent> { eventStream }

    var webView: WebViewProtocol { webViewInternal }

    private let webViewInternal: WebViewProtocol
    private let interaction: DreamsNetworkInteracting
    private let delegateAdapter: DreamsSessionDelegateAdapter

    private let eventStream: AsyncStream<DreamsEvent>
    private let eventContinuation: AsyncStream<DreamsEvent>.Continuation

    private var canGoBackObservation: NSKeyValueObservation?
    private var pendingCredentialCompletions: [String: (DreamsCredentials) -> Void] = [:]
    private var pendingProvisionCompletions: [String: () -> Void] = [:]
    private var pendingTransferCompletions: [String: (Result<TransferConsentSuccess, TransferConsentError>) -> Void] = [:]
    private var pendingAccountCompletions: [String: (Result<AccountRequestedSuccess, AccountRequestedError>) -> Void] = [:]
    private var ended = false

    init(webView: WebViewProtocol, interaction: DreamsNetworkInteracting) {
        self.webViewInternal = webView
        self.interaction = interaction
        self.navigation = DreamsNavigationState(canGoBack: webView.canGoBack)
        self.delegateAdapter = DreamsSessionDelegateAdapter()

        var capturedContinuation: AsyncStream<DreamsEvent>.Continuation!
        self.eventStream = AsyncStream(bufferingPolicy: .unbounded) { capturedContinuation = $0 }
        self.eventContinuation = capturedContinuation

        configureDelegateAdapter()
        interaction.use(delegate: delegateAdapter)
        observeHistory()
    }

    public func back() {
        guard !ended else { return }
        if navigation.canGoBack {
            _ = webViewInternal.goBack()
            syncNavigation()
        } else {
            emit(.exitRequested)
        }
    }

    public func navigate(to location: String) {
        guard !ended else { return }
        interaction.navigateTo(location: location)
    }

    public func end() {
        guard !ended else { return }
        ended = true
        canGoBackObservation = nil
        eventContinuation.finish()
    }

    public func updateCredentials(requestId: String, credentials: DreamsCredentials) {
        guard !ended else { return }
        guard let completion = pendingCredentialCompletions.removeValue(forKey: requestId) else { return }
        completion(credentials)
    }

    public func accountProvisionInitiated(requestId: String) {
        guard !ended else { return }
        guard let completion = pendingProvisionCompletions.removeValue(forKey: requestId) else { return }
        completion()
    }

    public func transferConsentSucceeded(requestId: String, consentId: String, consentRef: String) {
        guard !ended else { return }
        guard let completion = pendingTransferCompletions.removeValue(forKey: requestId) else { return }
        completion(.success(TransferConsentSuccess(requestId: requestId, consentId: consentId, consentRef: consentRef)))
    }

    public func transferConsentCancelled(requestId: String, consentId: String) {
        guard !ended else { return }
        guard let completion = pendingTransferCompletions.removeValue(forKey: requestId) else { return }
        completion(.failure(TransferConsentError(requestId: requestId, consentId: consentId)))
    }

    public func accountRequestedSucceeded(requestId: String) {
        guard !ended else { return }
        guard let completion = pendingAccountCompletions.removeValue(forKey: requestId) else { return }
        completion(.success(AccountRequestedSuccess(requestId: requestId)))
    }

    public func accountRequestedFailed(requestId: String, reason: String) {
        guard !ended else { return }
        guard let completion = pendingAccountCompletions.removeValue(forKey: requestId) else { return }
        completion(.failure(AccountRequestedError(requestId: requestId, reason: reason)))
    }

    func start(
        credentials: DreamsCredentials,
        location: String?,
        locale: Locale?,
        theme: String?,
        timezone: String?
    ) {
        interaction.use(webView: webViewInternal)
        interaction.didLoad()
        interaction.launch(
            credentials: credentials,
            location: location,
            locale: locale,
            theme: theme,
            timezone: timezone,
            headers: nil
        ) { [weak self] result in
            if case .success = result {
                self?.emit(.ready)
            }
        }
    }

    private func configureDelegateAdapter() {
        delegateAdapter.onExitRequested = { [weak self] in
            self?.emit(.exitRequested)
        }
        delegateAdapter.onCredentialsExpired = { [weak self] completion in
            guard let self = self else { return }
            let requestId = UUID().uuidString
            self.pendingCredentialCompletions[requestId] = completion
            self.emit(.credentialsExpired(requestId: requestId))
        }
        delegateAdapter.onTelemetry = { [weak self] name, payload in
            self?.emit(.telemetry(name: name, payload: payload))
        }
        delegateAdapter.onAccountProvisionInitiated = { [weak self] completion in
            guard let self = self else { return }
            let requestId = UUID().uuidString
            self.pendingProvisionCompletions[requestId] = completion
            self.emit(.accountProvisionInitiated(requestId: requestId))
        }
        delegateAdapter.onTransferConsentRequested = { [weak self] requestId, consentId, completion in
            guard let self = self else { return }
            self.pendingTransferCompletions[requestId] = completion
            self.emit(.transferConsentRequested(requestId: requestId, consentId: consentId))
        }
        delegateAdapter.onAccountRequested = { [weak self] requestId, dream, completion in
            guard let self = self else { return }
            self.pendingAccountCompletions[requestId] = completion
            self.emit(.accountRequested(requestId: requestId, dream: dream))
        }
    }

    private func observeHistory() {
        guard let webKitView = webViewInternal as? WKWebView else { return }
        canGoBackObservation = webKitView.observe(\.canGoBack, options: [.new]) { [weak self] _, _ in
            self?.syncNavigation()
        }
    }

    private func syncNavigation() {
        let state = DreamsNavigationState(canGoBack: webViewInternal.canGoBack)
        if state != navigation {
            navigation = state
        }
    }

    private func emit(_ event: DreamsEvent) {
        guard !ended else { return }
        eventContinuation.yield(event)
    }
}

final class DreamsSessionDelegateAdapter: DreamsDelegate {

    var onExitRequested: () -> Void = {}
    var onCredentialsExpired: (@escaping (DreamsCredentials) -> Void) -> Void = { _ in }
    var onTelemetry: (String, [String: Any]) -> Void = { _, _ in }
    var onAccountProvisionInitiated: (@escaping () -> Void) -> Void = { _ in }
    var onTransferConsentRequested: (String, String, @escaping (Result<TransferConsentSuccess, TransferConsentError>) -> Void) -> Void = { _, _, _ in }
    var onAccountRequested: (String, [String: Any], @escaping (Result<AccountRequestedSuccess, AccountRequestedError>) -> Void) -> Void = { _, _, _ in }

    func handleDreamsCredentialsExpired(completion: @escaping (DreamsCredentials) -> Void) {
        onCredentialsExpired(completion)
    }

    func handleExitRequest() {
        onExitRequested()
    }

    func handleDreamsTelemetryEvent(name: String, payload: [String: Any]) {
        onTelemetry(name, payload)
    }

    func handleDreamsAccountProvisionInitiated(completion: @escaping () -> Void) {
        onAccountProvisionInitiated(completion)
    }

    func handleDreamsTransferConsentRequested(
        requestId: String,
        consentId: String,
        completion: @escaping (Result<TransferConsentSuccess, TransferConsentError>) -> Void
    ) {
        onTransferConsentRequested(requestId, consentId, completion)
    }

    func handleDreamsAccountRequested(
        requestId: String,
        dream: [String: Any],
        completion: @escaping (Result<AccountRequestedSuccess, AccountRequestedError>) -> Void
    ) {
        onAccountRequested(requestId, dream, completion)
    }
}
