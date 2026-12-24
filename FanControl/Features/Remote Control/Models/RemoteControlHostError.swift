import Foundation

enum RemoteControlHostError: LocalizedError {
    case fanUnavailable, helperUnavailable, licenseRequired, timerAlreadyRunning, invalidTimer, timerInterrupted
    
    var errorDescription: String? {
        switch self {
        case .licenseRequired: String(localized: "Fan timers require an active license")
        case .timerAlreadyRunning: String(localized: "A fan timer is already running on this Mac")
        case .invalidTimer: String(localized: "Choose a valid fan speed and a duration between 1 minute and 23 hours 59 minutes")
        case .timerInterrupted: String(localized: "The timer could not be updated on the Mac")
        case .fanUnavailable: String(localized: "The selected fan is no longer available")
        case .helperUnavailable: String(localized: "The privileged helper is not available")
        }
    }
}
