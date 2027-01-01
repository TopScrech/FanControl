import Foundation

/// Decides when the saved license should be verified again
struct LicenseCheckSchedule {
    static let checkInterval: TimeInterval = 24 * 60 * 60
    static let initialRetryDelay: TimeInterval = 60
    static let maximumRetryDelay: TimeInterval = 30 * 60
    
    private var lastResponseDate: Date?
    private var consecutiveFailures = 0
    
    mutating func recordResponse(at date: Date) {
        lastResponseDate = date
        consecutiveFailures = 0
    }
    
    mutating func recordFailure() {
        consecutiveFailures += 1
    }
    
    func isCheckDue(at date: Date) -> Bool {
        guard consecutiveFailures == 0, let lastResponseDate else { return true }
        return abs(date.timeIntervalSince(lastResponseDate)) >= Self.checkInterval
    }
    
    func delayUntilNextCheck(from date: Date) -> TimeInterval {
        guard isCheckDue(at: date) else {
            guard let lastResponseDate else { return Self.initialRetryDelay }
            
            let remaining = Self.checkInterval - date.timeIntervalSince(lastResponseDate)
            return min(max(remaining, Self.initialRetryDelay), Self.checkInterval)
        }
        
        let exponent = min(max(consecutiveFailures - 1, 0), 5)
        return min(Self.initialRetryDelay * pow(2, Double(exponent)), Self.maximumRetryDelay)
    }
}
