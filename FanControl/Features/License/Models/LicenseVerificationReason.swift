import SwiftUI

enum LicenseVerificationReason: String, Codable {
    case active, notFound = "not_found", inactive, deviceLimitReached = "device_limit_reached"
    
    var statusText: String {
        switch self {
        case .active: String(localized: "Active")
        case .notFound: String(localized: "Not found")
        case .inactive: String(localized: "Inactive")
        case .deviceLimitReached: String(localized: "Device limit reached")
        }
    }
    
    var localizedStatusText: LocalizedStringKey {
        switch self {
        case .active: "Active"
        case .notFound: "Not found"
        case .inactive: "Inactive"
        case .deviceLimitReached: "Device limit reached"
        }
    }
}
