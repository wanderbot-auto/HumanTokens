import Foundation
import XCTest
@testable import HumanTokensCore

final class SessionTimelineTests: XCTestCase {
    func testSessionClosesAfterNinetySecondsIdle() {
        var timeline = SessionTimeline(sessionTimeout: 90)
        let estimator = TokenEstimator()
        let app = AppDescriptor(name: "Xcode", bundleIdentifier: "com.apple.dt.Xcode")
        let start = Date(timeIntervalSince1970: 1_700_000_000)

        let first = timeline.process(
            input: .init(timestamp: start, idleSeconds: 0, app: app, keyPressCount: 8),
            estimator: estimator
        )
        let second = timeline.process(
            input: .init(timestamp: start.addingTimeInterval(1), idleSeconds: 2, app: app, keyPressCount: 5),
            estimator: estimator
        )
        let third = timeline.process(
            input: .init(timestamp: start.addingTimeInterval(92), idleSeconds: 95, app: app, keyPressCount: 0),
            estimator: estimator
        )

        XCTAssertNil(first)
        XCTAssertNil(second)
        XCTAssertNotNil(third)
        XCTAssertEqual(third?.totalKeyPresses, 13)
        XCTAssertEqual(third?.activeSeconds, 2)
    }

    func testLiveRateUsesTrailingMinuteOnly() {
        var timeline = SessionTimeline(sessionTimeout: 90)
        let estimator = TokenEstimator(keyPressWeight: 2, cognitionPerMinute: 30)
        let app = AppDescriptor(name: "Safari", bundleIdentifier: "com.apple.Safari")
        let start = Date(timeIntervalSince1970: 1_700_100_000)

        _ = timeline.process(
            input: .init(timestamp: start, idleSeconds: 0, app: app, keyPressCount: 10),
            estimator: estimator
        )
        _ = timeline.process(
            input: .init(timestamp: start.addingTimeInterval(1), idleSeconds: 2, app: app, keyPressCount: 10),
            estimator: estimator
        )
        _ = timeline.process(
            input: .init(timestamp: start.addingTimeInterval(2), idleSeconds: 1, app: app, keyPressCount: 10),
            estimator: estimator
        )

        let rate = timeline.liveRate(estimator: estimator, now: start.addingTimeInterval(2))

        XCTAssertEqual(rate, 63)
    }
}
