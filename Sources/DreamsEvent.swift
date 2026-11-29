//
//  DreamsEvent
//  Dreams
//
//  This Source Code Form is subject to the terms of the Mozilla Public
//  License, v. 2.0. If a copy of the MPL was not distributed with this
//  file, You can obtain one at https://mozilla.org/MPL/2.0/.
//
//  Copyright © 2026 Dreams AB.
//

import Foundation

public enum DreamsEvent {
    case ready
    case exitRequested
    case credentialsExpired(requestId: String)
    case telemetry(name: String, payload: [String: Any])
    case accountProvisionInitiated(requestId: String)
    case transferConsentRequested(requestId: String, consentId: String)
    case accountRequested(requestId: String, dream: [String: Any])
}

extension DreamsEvent: Equatable {
    public static func == (lhs: DreamsEvent, rhs: DreamsEvent) -> Bool {
        switch (lhs, rhs) {
        case (.ready, .ready):
            return true
        case (.exitRequested, .exitRequested):
            return true
        case let (.credentialsExpired(lhsId), .credentialsExpired(rhsId)):
            return lhsId == rhsId
        case let (.telemetry(lhsName, lhsPayload), .telemetry(rhsName, rhsPayload)):
            return lhsName == rhsName && (lhsPayload as NSDictionary).isEqual(to: rhsPayload)
        case let (.accountProvisionInitiated(lhsId), .accountProvisionInitiated(rhsId)):
            return lhsId == rhsId
        case let (.transferConsentRequested(lhsId, lhsConsent), .transferConsentRequested(rhsId, rhsConsent)):
            return lhsId == rhsId && lhsConsent == rhsConsent
        case let (.accountRequested(lhsId, lhsDream), .accountRequested(rhsId, rhsDream)):
            return lhsId == rhsId && (lhsDream as NSDictionary).isEqual(to: rhsDream)
        default:
            return false
        }
    }
}
