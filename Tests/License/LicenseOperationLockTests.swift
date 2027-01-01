import Testing
@testable import FanControl

@MainActor
struct LicenseOperationLockTests {
    @Test func runsWaitersInOrderWithoutOverlap() async {
        let lock = LicenseOperationLock()
        var events: [String] = []
        await lock.acquire()
        
        let tasks = (1...3).map { index in
            Task { @MainActor in
                await lock.acquire()
                events.append("start \(index)")
                await Task.yield()
                events.append("end \(index)")
                lock.release()
            }
        }
        
        for _ in 0..<20 { await Task.yield() }
        #expect(events.isEmpty)
        
        lock.release()
        for task in tasks { await task.value }
        #expect(events == (1...3).flatMap { ["start \($0)", "end \($0)"] })
        
        await lock.acquire()
        lock.release()
    }
}
