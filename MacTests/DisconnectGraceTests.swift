import XCTest

final class DisconnectGraceTests: XCTestCase {
    func testExpiresOnlyAfterTheLimit() {
        var grace = DisconnectGrace()
        XCTAssertFalse(grace.expired(at: 1000, limit: 10, away: false), "never lost")

        grace.start(at: 100)
        XCTAssertFalse(grace.expired(at: 110, limit: 10, away: false))
        XCTAssertTrue(grace.expired(at: 110.5, limit: 10, away: false))

        grace.clear()
        XCTAssertFalse(grace.isRunning)
        XCTAssertFalse(grace.expired(at: 1000, limit: 10, away: false))
    }

    func testAwayTimeDoesNotCountAndReturningStartsOver() {
        var grace = DisconnectGrace()
        grace.start(at: 100)

        // Locked for ten minutes with the link down.
        for uptime in stride(from: 102.0, through: 700, by: 2) {
            XCTAssertFalse(grace.expired(at: uptime, limit: 10, away: true))
        }
        XCTAssertFalse(grace.expired(at: 709, limit: 10, away: false))
        XCTAssertTrue(grace.expired(at: 711, limit: 10, away: false))
    }

    func testBeingAwayDoesNotStartAGraceOnAHealthyLink() {
        var grace = DisconnectGrace()
        XCTAssertFalse(grace.expired(at: 100, limit: 10, away: true))
        XCTAssertFalse(grace.isRunning)
    }

    func testWiFiOutlastsSeveralDialsUnlessTheServiceIsGone() {
        XCTAssertEqual(DisconnectGrace.limit(for: .usb, serviceWithdrawn: false), 10)
        XCTAssertEqual(DisconnectGrace.limit(for: .accessory, serviceWithdrawn: false), 20)
        XCTAssertEqual(DisconnectGrace.limit(for: .network, serviceWithdrawn: false), 30)
        XCTAssertEqual(DisconnectGrace.limit(for: .network, serviceWithdrawn: true), 10)
    }
}
