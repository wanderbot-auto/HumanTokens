@preconcurrency import AppKit
@preconcurrency import ApplicationServices
import Combine
import HumanTokensCore

@MainActor
final class ActivityMonitor {
    var onKeyPress: ((Int) -> Void)?
    var onFrontmostAppChange: ((AppDescriptor) -> Void)?

    private var keyMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private(set) var currentApp: AppDescriptor = .unknown

    func start() {
        currentApp = Self.frontmostApplication()
        onFrontmostAppChange?(currentApp)

        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.onKeyPress?(1)
            }
        }

        let workspace = NSWorkspace.shared.notificationCenter
        observers.append(
            workspace.addObserver(
                forName: NSWorkspace.didActivateApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                let runningApp = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication

                Task { @MainActor [weak self] in
                    guard let self else { return }
                    let descriptor: AppDescriptor
                    if let runningApp {
                        descriptor = AppDescriptor(name: runningApp.localizedName ?? "Unknown App", bundleIdentifier: runningApp.bundleIdentifier)
                    } else {
                        descriptor = Self.frontmostApplication()
                    }
                    self.currentApp = descriptor
                    self.onFrontmostAppChange?(descriptor)
                }
            }
        )
    }

    func stop() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }

        let workspace = NSWorkspace.shared.notificationCenter
        for observer in observers {
            workspace.removeObserver(observer)
        }
        observers.removeAll()
    }

    func idleSeconds() -> TimeInterval {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .null)
    }

    static func frontmostApplication() -> AppDescriptor {
        if let app = NSWorkspace.shared.frontmostApplication {
            return AppDescriptor(name: app.localizedName ?? "Unknown App", bundleIdentifier: app.bundleIdentifier)
        }
        return .unknown
    }

    deinit {
    }
}
