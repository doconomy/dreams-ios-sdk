//
//  DreamsSDK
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

public enum DreamsSDK {

    public static func session(
        credentials: DreamsCredentials,
        location: String? = nil,
        locale: Locale? = nil,
        theme: String? = nil,
        timezone: String? = nil
    ) -> DreamsSession {
        guard let configuration = Dreams.shared.configuration else {
            fatalError("Call Dreams.configure() in your AppDelegate")
        }
        let interaction = DreamsNetworkInteractionBuilder.build(configuration: configuration)
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        webView.translatesAutoresizingMaskIntoConstraints = false
        let session = DreamsSession(webView: webView, interaction: interaction)
        session.start(
            credentials: credentials,
            location: location,
            locale: locale,
            theme: theme,
            timezone: timezone
        )
        return session
    }
}
