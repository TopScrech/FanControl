import Testing
@testable import FanControl

@MainActor
struct LicenseVerificationServiceTests {
    private func verify(statusCode: Int) async throws -> LicenseVerificationResponse {
        try await LicenseVerificationService(session: StubURLProtocol.session(statusCode: statusCode)).verify(
            email: "buyer@example.com",
            licenseKey: "FAN-TEST",
            deviceName: "Mac",
            deviceIdentifier: nil,
            os: "macOS"
        )
    }
    
    @Test func decodesRejection() async throws {
        let response = try await verify(statusCode: 404)
        #expect(!response.valid)
        #expect(response.reason == .notFound)
    }
    
    @Test(arguments: [500, 502, 503]) func serverErrorIsNotRejection(statusCode: Int) async {
        await #expect(throws: LicenseVerificationServiceError.self) {
            try await verify(statusCode: statusCode)
        }
    }
}
