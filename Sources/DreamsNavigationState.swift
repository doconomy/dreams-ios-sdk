//
//  DreamsNavigationState
//  Dreams
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import Foundation

public struct DreamsNavigationState: Equatable {
    public let canGoBack: Bool

    public init(canGoBack: Bool) {
        self.canGoBack = canGoBack
    }
}
