import Foundation

enum RemoteCloudError: LocalizedError {
    case iCloudUnavailable
    case invalidRecord

    var errorDescription: String? {
        switch self {
        case .iCloudUnavailable:
            String(localized: "Sign in to iCloud to use remote control")
        case .invalidRecord:
            String(localized: "Remote control data could not be read")
        }
    }
}
