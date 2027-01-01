/// Runs license checks and resets one at a time, in the order they were requested
final class LicenseOperationLock {
    private var isLocked = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    
    func acquire() async {
        guard isLocked else {
            isLocked = true
            return
        }
        
        await withCheckedContinuation {
            waiters.append($0)
        }
    }
    
    func release() {
        guard !waiters.isEmpty else {
            isLocked = false
            return
        }
        
        // The lock stays held and passes directly to the next waiter
        waiters.removeFirst().resume()
    }
}
