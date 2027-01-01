import Foundation

struct SavedLicenseCredentials {
    let email: String
    let licenseKey: String
    
    /// Ignores the same formatting differences as the server
    func matches(_ other: SavedLicenseCredentials) -> Bool {
        normalizedEmail == other.normalizedEmail && normalizedLicenseKey == other.normalizedLicenseKey
    }
    
    private var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
    
    private var normalizedLicenseKey: String {
        licenseKey.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }
}
