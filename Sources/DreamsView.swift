//
//  DreamsView
//  Dreams
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import SwiftUI
import UIKit

public struct DreamsView: UIViewRepresentable {

    private let session: DreamsSession

    public init(session: DreamsSession) {
        self.session = session
    }

    public func makeUIView(context: Context) -> UIView {
        (session.webView as? UIView) ?? UIView()
    }

    public func updateUIView(_ uiView: UIView, context: Context) {}
}
