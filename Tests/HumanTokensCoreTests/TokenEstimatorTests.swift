import XCTest
@testable import HumanTokensCore

final class TokenEstimatorTests: XCTestCase {
    func testCodingWorkProducesMoreCognitionThanCommunication() {
        let estimator = TokenEstimator(keyPressWeight: 2, cognitionPerMinute: 20)

        let coding = estimator.estimate(
            keyPresses: 100,
            activeSeconds: 300,
            primaryCategory: .coding
        )
        let communication = estimator.estimate(
            keyPresses: 100,
            activeSeconds: 300,
            primaryCategory: .communication
        )

        XCTAssertEqual(coding.inputTokens, 200)
        XCTAssertGreaterThan(coding.cognitionLoad, communication.cognitionLoad)
        XCTAssertGreaterThan(coding.sessionTokens, communication.sessionTokens)
    }

    func testUsageContributionAddsInputAndCognition() {
        let estimator = TokenEstimator(keyPressWeight: 1.5, cognitionPerMinute: 24)
        let usage = AppUsageRecord(
            name: "Xcode",
            bundleIdentifier: "com.apple.dt.Xcode",
            category: .coding,
            activeSeconds: 120,
            keyPresses: 40,
            tokenContribution: 0
        )

        let contribution = estimator.usageContribution(for: usage)

        XCTAssertEqual(contribution, 125)
    }
}
