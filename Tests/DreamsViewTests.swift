//
//  DreamsViewTests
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

final class DreamsViewTests: XCTestCase {

    func test_viewController_usesSessionWebView() {
        let webView = WebViewProtocolMock()
        let session = DreamsSession(webView: webView, interaction: DreamsNetworkInteractingSpy())
        let subject = DreamsViewController(session: session)

        XCTAssertTrue(subject.view === webView)
    }
}
