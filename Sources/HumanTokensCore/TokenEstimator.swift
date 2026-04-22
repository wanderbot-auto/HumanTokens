import Foundation

public struct TokenEstimator: Sendable {
    public var keyPressWeight: Double
    public var cognitionPerMinute: Double

    public init(keyPressWeight: Double = 1.7, cognitionPerMinute: Double = 22) {
        self.keyPressWeight = keyPressWeight
        self.cognitionPerMinute = cognitionPerMinute
    }

    public func estimate(
        keyPresses: Int,
        activeSeconds: TimeInterval,
        primaryCategory: AppCategory,
        appUsage: [AppUsageRecord] = [],
        liveRate: Int = 0
    ) -> TokenEstimate {
        let inputTokens = Int((Double(max(keyPresses, 0)) * keyPressWeight).rounded())
        let cognitionLoad: Int

        if appUsage.isEmpty {
            cognitionLoad = cognitionTokens(activeSeconds: activeSeconds, category: primaryCategory)
        } else {
            cognitionLoad = appUsage.reduce(0) { partial, usage in
                partial + cognitionTokens(activeSeconds: usage.activeSeconds, category: usage.category)
            }
        }

        return TokenEstimate(
            inputTokens: inputTokens,
            cognitionLoad: cognitionLoad,
            sessionTokens: inputTokens + cognitionLoad,
            liveRate: max(0, liveRate)
        )
    }

    public func cognitionTokens(activeSeconds: TimeInterval, category: AppCategory) -> Int {
        let minutes = max(activeSeconds, 0) / 60
        let scaled = minutes * cognitionPerMinute * category.cognitionMultiplier
        return Int(scaled.rounded())
    }

    public func usageContribution(for usage: AppUsageRecord) -> Int {
        let input = Int((Double(usage.keyPresses) * keyPressWeight).rounded())
        return input + cognitionTokens(activeSeconds: usage.activeSeconds, category: usage.category)
    }

    public func liveRate(from samples: [ActivitySample]) -> Int {
        let total = samples.reduce(0) { partial, sample in
            let input = Int((Double(sample.keyPressCount) * keyPressWeight).rounded())
            let cognition = sample.isActive ? cognitionTokens(activeSeconds: sample.activeSeconds, category: sample.app.category) : 0
            return partial + input + cognition
        }
        return max(0, total)
    }
}
