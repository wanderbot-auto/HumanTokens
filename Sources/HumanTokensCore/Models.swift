import Foundation

public enum AppCategory: String, Codable, CaseIterable, Sendable {
    case coding
    case writing
    case research
    case communication
    case system
    case other

    public var displayName: String {
        switch self {
        case .coding:
            return "Build"
        case .writing:
            return "Compose"
        case .research:
            return "Observe"
        case .communication:
            return "Relay"
        case .system:
            return "Idle System"
        case .other:
            return "General"
        }
    }

    public var cognitionMultiplier: Double {
        switch self {
        case .coding:
            return 1.35
        case .writing:
            return 1.18
        case .research:
            return 1.0
        case .communication:
            return 0.82
        case .system:
            return 0.3
        case .other:
            return 0.9
        }
    }

    public static func resolve(bundleIdentifier: String?, appName: String) -> AppCategory {
        let bundle = (bundleIdentifier ?? "").lowercased()
        let name = appName.lowercased()
        let tokens = bundle + " " + name

        if tokens.contains("xcode") || tokens.contains("code") || tokens.contains("terminal") || tokens.contains("iterm") || tokens.contains("cursor") || tokens.contains("androidstudio") {
            return .coding
        }
        if tokens.contains("notion") || tokens.contains("pages") || tokens.contains("bear") || tokens.contains("ulysses") || tokens.contains("obsidian") || tokens.contains("word") {
            return .writing
        }
        if tokens.contains("safari") || tokens.contains("chrome") || tokens.contains("arc") || tokens.contains("firefox") || tokens.contains("preview") || tokens.contains("pdf") {
            return .research
        }
        if tokens.contains("slack") || tokens.contains("discord") || tokens.contains("wechat") || tokens.contains("teams") || tokens.contains("telegram") || tokens.contains("mail") || tokens.contains("messages") {
            return .communication
        }
        if tokens.contains("finder") || tokens.contains("system settings") || tokens.contains("loginwindow") {
            return .system
        }
        return .other
    }
}

public struct AppDescriptor: Codable, Hashable, Sendable {
    public var name: String
    public var bundleIdentifier: String?
    public var category: AppCategory

    public init(name: String, bundleIdentifier: String?) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.category = AppCategory.resolve(bundleIdentifier: bundleIdentifier, appName: name)
    }

    public static let unknown = AppDescriptor(name: "Away", bundleIdentifier: nil)
}

public struct ActivitySample: Identifiable, Codable, Sendable {
    public var id: UUID
    public var timestamp: Date
    public var app: AppDescriptor
    public var isActive: Bool
    public var keyPressCount: Int
    public var activeSeconds: TimeInterval

    public init(
        id: UUID = UUID(),
        timestamp: Date,
        app: AppDescriptor,
        isActive: Bool,
        keyPressCount: Int,
        activeSeconds: TimeInterval
    ) {
        self.id = id
        self.timestamp = timestamp
        self.app = app
        self.isActive = isActive
        self.keyPressCount = keyPressCount
        self.activeSeconds = activeSeconds
    }
}

public struct AppUsageRecord: Identifiable, Codable, Hashable, Sendable {
    public var id: String { (bundleIdentifier ?? name) + category.rawValue }
    public var name: String
    public var bundleIdentifier: String?
    public var category: AppCategory
    public var activeSeconds: TimeInterval
    public var keyPresses: Int
    public var tokenContribution: Int

    public init(
        name: String,
        bundleIdentifier: String?,
        category: AppCategory,
        activeSeconds: TimeInterval,
        keyPresses: Int,
        tokenContribution: Int
    ) {
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.category = category
        self.activeSeconds = activeSeconds
        self.keyPresses = keyPresses
        self.tokenContribution = tokenContribution
    }
}

public struct TokenEstimate: Codable, Hashable, Sendable {
    public var inputTokens: Int
    public var cognitionLoad: Int
    public var sessionTokens: Int
    public var liveRate: Int

    public init(inputTokens: Int, cognitionLoad: Int, sessionTokens: Int, liveRate: Int) {
        self.inputTokens = inputTokens
        self.cognitionLoad = cognitionLoad
        self.sessionTokens = sessionTokens
        self.liveRate = liveRate
    }

    public static let empty = TokenEstimate(inputTokens: 0, cognitionLoad: 0, sessionTokens: 0, liveRate: 0)
}

public struct SessionRecord: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var startDate: Date
    public var endDate: Date
    public var totalKeyPresses: Int
    public var activeSeconds: TimeInterval
    public var primaryApp: AppDescriptor
    public var estimate: TokenEstimate
    public var appUsage: [AppUsageRecord]

    public init(
        id: UUID = UUID(),
        startDate: Date,
        endDate: Date,
        totalKeyPresses: Int,
        activeSeconds: TimeInterval,
        primaryApp: AppDescriptor,
        estimate: TokenEstimate,
        appUsage: [AppUsageRecord]
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.totalKeyPresses = totalKeyPresses
        self.activeSeconds = activeSeconds
        self.primaryApp = primaryApp
        self.estimate = estimate
        self.appUsage = appUsage
    }

    public var duration: TimeInterval {
        endDate.timeIntervalSince(startDate)
    }
}

public struct DailyTokenSnapshot: Identifiable, Hashable, Sendable {
    public var id: Date { day }
    public var day: Date
    public var tokens: Int
    public var activeSeconds: TimeInterval

    public init(day: Date, tokens: Int, activeSeconds: TimeInterval) {
        self.day = day
        self.tokens = tokens
        self.activeSeconds = activeSeconds
    }
}

public struct DashboardSnapshot: Sendable {
    public var todayTokens: Int
    public var liveRate: Int
    public var todayActiveSeconds: TimeInterval
    public var totalKeyPresses: Int
    public var currentSession: SessionRecord?
    public var topApps: [AppUsageRecord]
    public var recentDays: [DailyTokenSnapshot]

    public init(
        todayTokens: Int,
        liveRate: Int,
        todayActiveSeconds: TimeInterval,
        totalKeyPresses: Int,
        currentSession: SessionRecord?,
        topApps: [AppUsageRecord],
        recentDays: [DailyTokenSnapshot]
    ) {
        self.todayTokens = todayTokens
        self.liveRate = liveRate
        self.todayActiveSeconds = todayActiveSeconds
        self.totalKeyPresses = totalKeyPresses
        self.currentSession = currentSession
        self.topApps = topApps
        self.recentDays = recentDays
    }

    public static let empty = DashboardSnapshot(
        todayTokens: 0,
        liveRate: 0,
        todayActiveSeconds: 0,
        totalKeyPresses: 0,
        currentSession: nil,
        topApps: [],
        recentDays: []
    )
}

public struct AnalyticsJournal: Codable, Sendable {
    public var sessions: [SessionRecord]

    public init(sessions: [SessionRecord] = []) {
        self.sessions = sessions
    }
}
