import Foundation

enum ISMCCommandError: LocalizedError {
    case executableNotFound,
         commandFailed(String),
         invalidOutput
    
    var errorDescription: String? {
        switch self {
        case .executableNotFound:
            String(localized: "iSMC executable not found")
            
        case .commandFailed(let message):
            if message.isEmpty {
                String(localized: "iSMC command failed")
            } else {
                String(localized: "iSMC command failed: \(message)")
            }
            
        case .invalidOutput:
            String(localized: "iSMC returned an unrecognized temperature table")
        }
    }
}
