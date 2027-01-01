import Foundation

/// Answers with the status code in the `X-Stub-Status` session header
final class StubURLProtocol: URLProtocol {
    static let body = Data(#"{"valid":false,"reason":"not_found","message":"Stub"}"#.utf8)
    
    static func session(statusCode: Int) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        configuration.httpAdditionalHeaders = ["X-Stub-Status": "\(statusCode)"]
        return URLSession(configuration: configuration)
    }
    
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    
    override func startLoading() {
        guard
            let url = request.url,
            let statusCode = request.value(forHTTPHeaderField: "X-Stub-Status").flatMap(Int.init),
            let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }
    
    override func stopLoading() {}
}
