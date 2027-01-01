import Testing
@testable import FanControl

@MainActor
struct SavedLicenseCredentialsTests {
    private let saved = SavedLicenseCredentials(email: "buyer@example.com", licenseKey: "FAN-ABCDE-12345")
    
    @Test func ignoresFormatting() {
        #expect(saved.matches(SavedLicenseCredentials(email: " Buyer@Example.com", licenseKey: "fan abcde12345\n")))
    }
    
    @Test func detectsDifferentCredentials() {
        #expect(!saved.matches(SavedLicenseCredentials(email: "buyer@example.com", licenseKey: "FAN-ABCDE-12346")))
        #expect(!saved.matches(SavedLicenseCredentials(email: "other@example.com", licenseKey: "FAN-ABCDE-12345")))
    }
}
