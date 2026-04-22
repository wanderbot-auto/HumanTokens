@preconcurrency import AppKit
import Combine
import Foundation
import HumanTokensCore

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published private(set) var snapshot: DashboardSnapshot = .empty
    @Published private(set) var permissionSummary: String = "Full signal"

    let permissionService = PermissionService()

    private let monitor = ActivityMonitor()
    private let estimator = TokenEstimator()
    private let store = AnalyticsStore()

    private var journal = AnalyticsJournal()
    private var timeline = SessionTimeline()
    private var timerCancellable: AnyCancellable?
    private var terminateObserver: NSObjectProtocol?
    private var currentApp: AppDescriptor = .unknown
    private var pendingKeyPresses = 0
    private var loaded = false

    init() {
        monitor.onKeyPress = { [weak self] count in
            self?.pendingKeyPresses += count
        }

        monitor.onFrontmostAppChange = { [weak self] descriptor in
            self?.currentApp = descriptor
        }

        terminateObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.shutdown()
            }
        }

        Task {
            self.journal = await store.load()
            self.loaded = true
            self.permissionService.refreshStatus()
            self.currentApp = ActivityMonitor.frontmostApplication()
            self.monitor.start()
            self.startTimer()
            self.refreshSnapshot(now: Date())
        }
    }

    func requestInputMonitoring() {
        permissionService.requestInputMonitoring()
        permissionService.refreshStatus()
        refreshSnapshot(now: Date())
    }

    func openPrivacySettings() {
        permissionService.openSystemSettings()
    }

    func requestAccessibility() {
        permissionService.requestAccessibility()
        permissionService.refreshStatus()
        refreshSnapshot(now: Date())
    }

    private func startTimer() {
        timerCancellable = Timer.publish(every: 1, tolerance: 0.15, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                self?.tick(now: now)
            }
    }

    private func tick(now: Date) {
        guard loaded else {
            return
        }

        permissionService.refreshStatus()
        let keyPressCount = pendingKeyPresses
        pendingKeyPresses = 0
        let input = SessionTimeline.TickInput(
            timestamp: now,
            idleSeconds: monitor.idleSeconds(),
            app: currentApp,
            keyPressCount: keyPressCount
        )

        if let finalized = timeline.process(input: input, estimator: estimator) {
            journal.sessions.append(finalized)
            persistJournal()
        }

        refreshSnapshot(now: now)
    }

    private func refreshSnapshot(now: Date) {
        let liveRate = timeline.liveRate(estimator: estimator, now: now)
        let currentSession = timeline.currentSessionPreview(estimator: estimator)
        if var currentSession {
            currentSession.estimate.liveRate = liveRate
            self.snapshot = buildDashboardSnapshot(now: now, liveRate: liveRate, preview: currentSession)
        } else {
            self.snapshot = buildDashboardSnapshot(now: now, liveRate: liveRate, preview: nil)
        }

        permissionSummary = permissionService.isLimitedMode ? "Limited signal" : "Full signal"
    }

    private func buildDashboardSnapshot(now: Date, liveRate: Int, preview: SessionRecord?) -> DashboardSnapshot {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: now)
        let todayRecords = journal.sessions.filter { calendar.isDate($0.endDate, inSameDayAs: now) }
        let mergedRecords = preview.map { todayRecords + [$0] } ?? todayRecords
        let todayTokens = mergedRecords.reduce(0) { $0 + $1.estimate.sessionTokens }
        let todayActiveSeconds = mergedRecords.reduce(0) { $0 + $1.activeSeconds }
        let totalKeyPresses = mergedRecords.reduce(0) { $0 + $1.totalKeyPresses }

        var appTable: [String: AppUsageRecord] = [:]
        for record in mergedRecords {
            for usage in record.appUsage {
                let key = (usage.bundleIdentifier ?? usage.name) + usage.category.rawValue
                if var existing = appTable[key] {
                    existing.activeSeconds += usage.activeSeconds
                    existing.keyPresses += usage.keyPresses
                    existing.tokenContribution += usage.tokenContribution
                    appTable[key] = existing
                } else {
                    appTable[key] = usage
                }
            }
        }

        let topApps = appTable.values.sorted { lhs, rhs in
            if lhs.tokenContribution == rhs.tokenContribution {
                return lhs.activeSeconds > rhs.activeSeconds
            }
            return lhs.tokenContribution > rhs.tokenContribution
        }

        var recentDays: [DailyTokenSnapshot] = []
        for offset in (0..<7).reversed() {
            let day = calendar.date(byAdding: .day, value: -offset, to: dayStart) ?? dayStart
            let records = journal.sessions.filter { calendar.isDate($0.endDate, inSameDayAs: day) }
            var tokens = records.reduce(0) { $0 + $1.estimate.sessionTokens }
            var active = records.reduce(0) { $0 + $1.activeSeconds }
            if let preview, calendar.isDate(preview.endDate, inSameDayAs: day) {
                tokens += preview.estimate.sessionTokens
                active += preview.activeSeconds
            }
            recentDays.append(DailyTokenSnapshot(day: day, tokens: tokens, activeSeconds: active))
        }

        return DashboardSnapshot(
            todayTokens: todayTokens,
            liveRate: liveRate,
            todayActiveSeconds: todayActiveSeconds,
            totalKeyPresses: totalKeyPresses,
            currentSession: preview,
            topApps: Array(topApps.prefix(4)),
            recentDays: recentDays
        )
    }

    private func persistJournal() {
        let snapshot = journal
        Task {
            await store.save(snapshot)
        }
    }

    private func shutdown() {
        timerCancellable?.cancel()
        if let finalized = timeline.flush(at: Date().addingTimeInterval(120), estimator: estimator) {
            journal.sessions.append(finalized)
        }
        persistJournal()
        monitor.stop()
    }
}
