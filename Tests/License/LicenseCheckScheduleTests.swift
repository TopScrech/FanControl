import Foundation
import Testing
@testable import FanControl

struct LicenseCheckScheduleTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    
    @Test func checksDailyAfterResponse() {
        var schedule = LicenseCheckSchedule()
        #expect(schedule.isCheckDue(at: now))
        
        schedule.recordResponse(at: now)
        #expect(!schedule.isCheckDue(at: now.addingTimeInterval(60)))
        #expect(schedule.delayUntilNextCheck(from: now) == 24 * 60 * 60)
        #expect(schedule.isCheckDue(at: now.addingTimeInterval(24 * 60 * 60)))
    }
    
    @Test func backsOffAfterFailures() {
        var schedule = LicenseCheckSchedule()
        schedule.recordResponse(at: now)
        
        let delays = (0..<7).map { _ in
            schedule.recordFailure()
            return schedule.delayUntilNextCheck(from: now)
        }
        
        #expect(delays == [60, 120, 240, 480, 960, 1800, 1800])
        #expect(schedule.isCheckDue(at: now))
        
        schedule.recordResponse(at: now)
        #expect(!schedule.isCheckDue(at: now))
    }
    
    @Test func neverSchedulesWithoutDelay() {
        #expect(LicenseCheckSchedule().delayUntilNextCheck(from: now) == 60)
    }
}
