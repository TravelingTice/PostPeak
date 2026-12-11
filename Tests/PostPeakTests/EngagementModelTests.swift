import XCTest
@testable import PostPeak

final class EngagementModelTests: XCTestCase {
    private func et(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        EngagementModel.easternCalendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    func testTimezoneInvariance() {
        // Tue 2026-01-13 14:00 UTC = 09:00 EST
        let date = Date(timeIntervalSince1970: 1_768_312_800)
        let original = NSTimeZone.default
        defer { NSTimeZone.default = original }
        for id in ["Asia/Makassar", "Europe/Amsterdam", "America/Los_Angeles"] {
            NSTimeZone.default = TimeZone(identifier: id)!
            XCTAssertEqual(EngagementModel.score(.x, at: date), 100, id)
        }
    }

    func testDST() {
        XCTAssertEqual(EngagementModel.score(.x, at: et(2026, 1, 13, 9)), 100)
        XCTAssertEqual(EngagementModel.score(.x, at: et(2026, 7, 14, 9)), 100)
        XCTAssertEqual(et(2026, 7, 14, 9).timeIntervalSince1970.truncatingRemainder(dividingBy: 86400), 13 * 3600)
    }

    func testInterpolation() {
        XCTAssertEqual(EngagementModel.rawScore(.x, at: et(2026, 1, 13, 8, 30)), 91, accuracy: 0.001)
        let a = EngagementModel.rawScore(.x, at: et(2026, 1, 13, 8, 59))
        let b = EngagementModel.rawScore(.x, at: et(2026, 1, 13, 9, 0))
        XCTAssertLessThan(abs(a - b), 0.1)
    }

    func testTiers() {
        XCTAssertEqual(HeatTier(score: 39), .cold)
        XCTAssertEqual(HeatTier(score: 40), .warm)
        XCTAssertEqual(HeatTier(score: 69), .warm)
        XCTAssertEqual(HeatTier(score: 70), .hot)
    }

    func testNextHotAcrossWeekend() {
        // Fri 2026-01-16 18:00 ET → X first reaches 70 on Mon 08:30 ET
        XCTAssertEqual(EngagementModel.nextHot(.x, from: et(2026, 1, 16, 18)), et(2026, 1, 19, 8, 30))
    }

    func testHotWindowEnd() {
        // Tue X stays hot until 14:45 ET (78 → 68)
        XCTAssertEqual(EngagementModel.hotEnds(.x, from: et(2026, 1, 13, 9)), et(2026, 1, 13, 14, 45))
    }

    func testWeekWrapAround() {
        XCTAssertEqual(EngagementModel.rawScore(.x, at: et(2026, 1, 18, 23, 30)), 17.5, accuracy: 0.001)
        let points = EngagementModel.series(.reddit, from: et(2026, 1, 18, 12), to: et(2026, 1, 19, 12))
        XCTAssertEqual(points.count, 97)
        for (a, b) in zip(points, points.dropFirst()) {
            XCTAssertLessThan(abs(a.score - b.score), 15)
        }
    }

    func testCombinedIsMax() {
        let date = et(2026, 1, 13, 7)
        XCTAssertEqual(EngagementModel.score(.all, at: date), max(EngagementModel.score(.x, at: date), EngagementModel.score(.reddit, at: date)))
    }
}
