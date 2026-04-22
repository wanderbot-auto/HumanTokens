@preconcurrency import AppKit
@preconcurrency import ApplicationServices
import Combine

@MainActor
final class PermissionService: ObservableObject {
    @Published private(set) var inputMonitoringGranted = PermissionService.preflightInputMonitoring()
    @Published private(set) var accessibilityGranted = AXIsProcessTrusted()

    var isLimitedMode: Bool {
        !inputMonitoringGranted
    }

    func refreshStatus() {
        inputMonitoringGranted = PermissionService.preflightInputMonitoring()
        accessibilityGranted = AXIsProcessTrusted()
    }

    func requestInputMonitoring() {
        CGRequestListenEventAccess()
        refreshStatus()
    }

    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        refreshStatus()
    }

    func openSystemSettings() {
        let candidateURLs = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent",
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility",
            "x-apple.systempreferences:com.apple.Settings.PrivacySecurity"
        ]

        for candidate in candidateURLs {
            if let url = URL(string: candidate), NSWorkspace.shared.open(url) {
                return
            }
        }

        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/System Settings.app"))
    }

    private static func preflightInputMonitoring() -> Bool {
        CGPreflightListenEventAccess()
    }
}
