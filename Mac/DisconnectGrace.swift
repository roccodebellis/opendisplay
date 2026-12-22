import Foundation

/// How long a session outlives a lost connection before its virtual display
/// is removed. Removing it makes macOS move every window on it, so this only
/// counts time in which the user could have been waiting for the device.
///
/// Times are uptimes (`ProcessInfo.systemUptime`), which stand still while
/// the Mac sleeps. With wall-clock times a link lost on the way into sleep
/// was already hours overdue at wake, and the display was removed at once.
struct DisconnectGrace {
    private var since: TimeInterval?

    var isRunning: Bool { since != nil }

    /// The connection was lost, or a new transport gets a fresh allowance.
    mutating func start(at uptime: TimeInterval) { since = uptime }

    /// The connection is back.
    mutating func clear() { since = nil }

    /// Whether the allowance is used up. While the user is `away` (screen
    /// locked, display asleep) it starts over instead: nobody is looking at
    /// the display, and the network often goes down with the screen.
    mutating func expired(at uptime: TimeInterval, limit: TimeInterval, away: Bool) -> Bool {
        guard let since else { return false }
        if away {
            self.since = uptime
            return false
        }
        return uptime - since > limit
    }

    /// Seconds allowed per kind of link.
    ///
    /// A cable is there or it is not. WiFi gets more: one failed dial takes
    /// 6 s, so 10 s ended the session after a single retry. A receiver whose
    /// Bonjour service is gone too has most likely quit, so it gets the
    /// short limit again.
    static func limit(for link: Link, serviceWithdrawn: Bool) -> TimeInterval {
        switch link {
        case .usb: 10
        case .accessory: 20
        case .network: serviceWithdrawn ? 10 : 30
        }
    }

    enum Link { case usb, accessory, network }
}
