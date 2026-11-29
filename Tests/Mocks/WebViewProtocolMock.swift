//
//  WebViewProtocolMock
//  DreamsTests
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import UIKit
import WebKit
@testable import Dreams

final class WebViewProtocolMock: UIView, WebViewProtocol {

    var configuration = WKWebViewConfiguration()
    var navigationDelegate: WKNavigationDelegate?

    var canGoBack: Bool = false
    var goBackCallCount = 0
    var loadedRequests: [URLRequest] = []
    var evaluatedJavaScript: [String] = []

    func goBack() -> WKNavigation? {
        goBackCallCount += 1
        return nil
    }

    func add(_ scriptMessageHandler: WKScriptMessageHandler, name: String) {}

    func load(_ request: URLRequest) -> WKNavigation? {
        loadedRequests.append(request)
        return nil
    }

#if compiler(>=6)
    func evaluateJavaScript(_ javaScriptString: String, completionHandler: (@MainActor @Sendable (Any?, (any Error)?) -> Void)?) {
        evaluatedJavaScript.append(javaScriptString)
    }
#else
    func evaluateJavaScript(_ javaScriptString: String, completionHandler: ((Any?, Error?) -> Void)?) {
        evaluatedJavaScript.append(javaScriptString)
    }
#endif
}
