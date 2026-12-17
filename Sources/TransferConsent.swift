//
//  TransferConsent
//  Dreams
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2021 Dreams AB.s
//

import Foundation

public struct TransferConsentError: Error {
    public init(requestId: String, reason: String) {
        self.requestId = requestId
        self.reason = reason
    }

    /// Kept for source compatibility. `consentId` is no longer sent in the error response, and `reason` is sent as "unknown".
    @available(*, deprecated, message: "consentId is no longer used. Use init(requestId:reason:) instead.")
    public init(requestId: String, consentId: String) {
        self.init(requestId: requestId, reason: "unknown")
    }

    let requestId: String
    let reason: String
}

public struct TransferConsentSuccess {
    public init(requestId: String) {
        self.requestId = requestId
    }

    /// Kept for source compatibility. `consentId` and `consentRef` are no longer sent in the success response.
    @available(*, deprecated, message: "consentId and consentRef are no longer used. Use init(requestId:) instead.")
    public init(requestId: String, consentId: String, consentRef: String) {
        self.init(requestId: requestId)
    }

    let requestId: String
}
