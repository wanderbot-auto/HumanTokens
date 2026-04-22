import Foundation

public struct SessionTimeline: Sendable {
    public struct ActiveSession: Sendable {
        public struct MutableUsage: Sendable {
            public var app: AppDescriptor
            public var activeSeconds: TimeInterval
            public var keyPresses: Int
        }

        public var id: UUID
        public var startDate: Date
        public var lastEngagedAt: Date
        public var totalKeyPresses: Int
        public var usage: [String: MutableUsage]

        public init(id: UUID = UUID(), startDate: Date, app: AppDescriptor) {
            self.id = id
            self.startDate = startDate
            self.lastEngagedAt = startDate
            self.totalKeyPresses = 0
            self.usage = [Self.usageKey(for: app): MutableUsage(app: app, activeSeconds: 0, keyPresses: 0)]
        }

        public static func usageKey(for app: AppDescriptor) -> String {
            (app.bundleIdentifier ?? app.name) + ":" + app.category.rawValue
        }
    }

    public struct TickInput: Sendable {
        public var timestamp: Date
        public var idleSeconds: TimeInterval
        public var app: AppDescriptor
        public var keyPressCount: Int

        public init(timestamp: Date, idleSeconds: TimeInterval, app: AppDescriptor, keyPressCount: Int) {
            self.timestamp = timestamp
            self.idleSeconds = idleSeconds
            self.app = app
            self.keyPressCount = keyPressCount
        }
    }

    public private(set) var activeSession: ActiveSession?
    public private(set) var recentSamples: [ActivitySample]
    public private(set) var lastTick: Date?
    public var sessionTimeout: TimeInterval

    public init(sessionTimeout: TimeInterval = 90) {
        self.activeSession = nil
        self.recentSamples = []
        self.lastTick = nil
        self.sessionTimeout = sessionTimeout
    }

    public mutating func process(input: TickInput, estimator: TokenEstimator) -> SessionRecord? {
        let isActive = input.idleSeconds < sessionTimeout || input.keyPressCount > 0
        let rawDelta = max(0, lastTick.map { input.timestamp.timeIntervalSince($0) } ?? 1)
        let delta = min(rawDelta, sessionTimeout)

        if isActive {
            if activeSession == nil {
                activeSession = ActiveSession(startDate: input.timestamp, app: input.app)
            }
            registerActivity(app: input.app, duration: delta, keyPressCount: input.keyPressCount, at: input.timestamp)
        } else if let session = activeSession,
                  input.timestamp.timeIntervalSince(session.lastEngagedAt) >= sessionTimeout {
            let finalized = finalizeActiveSession(estimator: estimator)
            trimSamples(relativeTo: input.timestamp)
            lastTick = input.timestamp
            return finalized
        }

        appendSample(
            ActivitySample(
                timestamp: input.timestamp,
                app: input.app,
                isActive: isActive,
                keyPressCount: input.keyPressCount,
                activeSeconds: isActive ? delta : 0
            ),
            relativeTo: input.timestamp
        )

        lastTick = input.timestamp
        return nil
    }

    public mutating func currentSessionPreview(estimator: TokenEstimator) -> SessionRecord? {
        guard let session = activeSession else {
            return nil
        }
        return buildRecord(from: session, endDate: session.lastEngagedAt, estimator: estimator)
    }

    public mutating func flush(at timestamp: Date, estimator: TokenEstimator) -> SessionRecord? {
        guard let session = activeSession else {
            return nil
        }
        if timestamp.timeIntervalSince(session.lastEngagedAt) >= sessionTimeout {
            return finalizeActiveSession(estimator: estimator)
        }
        return nil
    }

    public mutating func liveRate(estimator: TokenEstimator, now: Date) -> Int {
        trimSamples(relativeTo: now)
        return estimator.liveRate(from: recentSamples)
    }

    private mutating func registerActivity(app: AppDescriptor, duration: TimeInterval, keyPressCount: Int, at timestamp: Date) {
        guard var session = activeSession else {
            return
        }

        let key = ActiveSession.usageKey(for: app)
        var usage = session.usage[key] ?? ActiveSession.MutableUsage(app: app, activeSeconds: 0, keyPresses: 0)
        usage.activeSeconds += duration
        usage.keyPresses += keyPressCount
        session.usage[key] = usage
        session.totalKeyPresses += keyPressCount
        session.lastEngagedAt = timestamp
        activeSession = session
    }

    private mutating func finalizeActiveSession(estimator: TokenEstimator) -> SessionRecord? {
        guard let session = activeSession else {
            return nil
        }
        let record = buildRecord(from: session, endDate: session.lastEngagedAt, estimator: estimator)
        activeSession = nil
        return record
    }

    private func buildRecord(from session: ActiveSession, endDate: Date, estimator: TokenEstimator) -> SessionRecord {
        let usageRecords = session.usage.values
            .map { usage in
                AppUsageRecord(
                    name: usage.app.name,
                    bundleIdentifier: usage.app.bundleIdentifier,
                    category: usage.app.category,
                    activeSeconds: usage.activeSeconds,
                    keyPresses: usage.keyPresses,
                    tokenContribution: 0
                )
            }
            .sorted { lhs, rhs in
                if lhs.activeSeconds == rhs.activeSeconds {
                    return lhs.keyPresses > rhs.keyPresses
                }
                return lhs.activeSeconds > rhs.activeSeconds
            }

        let primaryApp = usageRecords.first.map { AppDescriptor(name: $0.name, bundleIdentifier: $0.bundleIdentifier) } ?? .unknown
        let estimate = estimator.estimate(
            keyPresses: session.totalKeyPresses,
            activeSeconds: usageRecords.reduce(0) { $0 + $1.activeSeconds },
            primaryCategory: primaryApp.category,
            appUsage: usageRecords,
            liveRate: 0
        )

        let enrichedUsage = usageRecords.map { usage in
            AppUsageRecord(
                name: usage.name,
                bundleIdentifier: usage.bundleIdentifier,
                category: usage.category,
                activeSeconds: usage.activeSeconds,
                keyPresses: usage.keyPresses,
                tokenContribution: estimator.usageContribution(for: usage)
            )
        }

        return SessionRecord(
            id: session.id,
            startDate: session.startDate,
            endDate: max(endDate, session.startDate),
            totalKeyPresses: session.totalKeyPresses,
            activeSeconds: enrichedUsage.reduce(0) { $0 + $1.activeSeconds },
            primaryApp: primaryApp,
            estimate: TokenEstimate(
                inputTokens: estimate.inputTokens,
                cognitionLoad: estimate.cognitionLoad,
                sessionTokens: estimate.sessionTokens,
                liveRate: 0
            ),
            appUsage: enrichedUsage
        )
    }

    private mutating func appendSample(_ sample: ActivitySample, relativeTo now: Date) {
        recentSamples.append(sample)
        trimSamples(relativeTo: now)
    }

    private mutating func trimSamples(relativeTo now: Date) {
        recentSamples.removeAll { now.timeIntervalSince($0.timestamp) > 60 }
    }
}
