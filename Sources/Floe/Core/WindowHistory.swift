import CoreGraphics
import Foundation

/// The window each app last had in front. The window server's list can't
/// tell that apart reliably: hidden windows some apps keep around (Safari)
/// look just like real windows on another desktop.
enum WindowHistory {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var lastWindow: [pid_t: CGWindowID] = [:]
    /// Apps by last use, most recent last.
    nonisolated(unsafe) private static var recentPIDs: [pid_t] = []

    static func note(pid: pid_t, windowID: CGWindowID) {
        lock.withLock {
            lastWindow[pid] = windowID
            recentPIDs.removeAll { $0 == pid }
            recentPIDs.append(pid)
        }
    }

    static func lastWindow(of pid: pid_t) -> CGWindowID? {
        lock.withLock { lastWindow[pid] }
    }

    /// `items` with the most recently used app first; ones never used keep
    /// their order at the end.
    static func mostRecentFirst<T>(_ items: [T], pid: (T) -> pid_t) -> [T] {
        let recent = lock.withLock { recentPIDs }
        return items.enumerated()
            .map { (rank: recent.firstIndex(of: pid($0.element)) ?? -1, offset: $0.offset, item: $0.element) }
            .sorted { ($1.rank, $0.offset) < ($0.rank, $1.offset) }
            .map(\.item)
    }
}
