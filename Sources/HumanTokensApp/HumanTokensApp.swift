import SwiftUI
import AppKit

@main
struct HumanTokensApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = DashboardViewModel()

    var body: some Scene {
        MenuBarExtra("HumanTokens", systemImage: "brain.head.profile") {
            MenuBarContentView(viewModel: viewModel)
        }
        .menuBarExtraStyle(.menu)

        Window("HumanTokens Dashboard", id: "dashboard") {
            DashboardRootView(viewModel: viewModel)
        }
        .defaultSize(width: 448, height: 760)
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)

        Settings {
            VStack(alignment: .leading, spacing: 12) {
                Text("HumanTokens")
                    .font(.title3.weight(.semibold))
                Text("A monochrome dashboard for measuring human token burn locally on macOS.")
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(width: 360)
        }
    }
}

private struct MenuBarContentView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Today \(viewModel.snapshot.todayTokens.formatted(.number.grouping(.automatic))) tokens")
            Text("Live \(viewModel.snapshot.liveRate)/min")
            Divider()
            Button("Open Dashboard") {
                DispatchQueue.main.async {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "dashboard")
                }
            }
            SettingsLink {
                Text("Settings")
            }
            Divider()
            Button("Quit HumanTokens") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}
