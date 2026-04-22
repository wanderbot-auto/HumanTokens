import SwiftUI
import HumanTokensCore

struct DashboardRootView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @State private var pulse = false

    var body: some View {
        ZStack {
            dashboardBackground

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    heroCard
                    statGrid

                    if viewModel.permissionService.isLimitedMode {
                        limitedModeCard
                    }

                    appsCard
                    trendCard
                    footer
                }
                .padding(24)
            }
        }
        .frame(width: 448, height: 760)
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("HumanTokens")
                    .font(.system(size: 26, weight: .semibold, design: .serif))
                    .foregroundStyle(.white)
                Text("You are the model. The machine only keeps score.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.56))
            }

            Spacer()

            Text(viewModel.permissionSummary)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.08), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
                .foregroundStyle(.white.opacity(0.88))
        }
    }

    private var heroCard: some View {
        ShadedCard {
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        .frame(width: 132, height: 132)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.white.opacity(0.16), Color.white.opacity(0.02), .clear],
                                center: .center,
                                startRadius: 8,
                                endRadius: 70
                            )
                        )
                        .frame(width: pulse ? 138 : 118, height: pulse ? 138 : 118)
                        .blur(radius: 6)
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 12, height: 12)
                        .shadow(color: .white.opacity(0.25), radius: 16)
                }
                .frame(width: 150, height: 150)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Today Tokens")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.54))
                    Text(viewModel.snapshot.todayTokens.formatted(.number.grouping(.automatic)))
                        .font(.system(size: 42, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .foregroundStyle(.white)
                    Text(summaryLine)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                    Text("Local-only analytics. No text, image, or screen contents are stored.")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.42))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var statGrid: some View {
        HStack(spacing: 14) {
            metricCard(
                title: "Current Session",
                value: viewModel.snapshot.currentSession?.estimate.sessionTokens.formatted(.number.grouping(.automatic)) ?? "Idle",
                detail: currentSessionDetail
            )
            metricCard(
                title: "Live Token Rate",
                value: "\(viewModel.snapshot.liveRate)/min",
                detail: viewModel.snapshot.currentSession?.primaryApp.name ?? "Waiting for focus"
            )
        }
    }

    private func metricCard(title: String, value: String, detail: String) -> some View {
        ShadedCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.5))
                Text(value)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .contentTransition(.numericText())
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var limitedModeCard: some View {
        ShadedCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Limited Signal")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text("Keyboard input monitoring is off, so HumanTokens only estimates cognition from active time and foreground apps.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
                HStack(spacing: 10) {
                    Button("Enable Input Monitoring") {
                        viewModel.requestInputMonitoring()
                    }
                    .buttonStyle(MonochromeButtonStyle())

                    Button("Open Settings") {
                        viewModel.openPrivacySettings()
                    }
                    .buttonStyle(MonochromeOutlineButtonStyle())
                }
            }
        }
    }

    private var appsCard: some View {
        ShadedCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Top Apps Today")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                if viewModel.snapshot.topApps.isEmpty {
                    Text("Begin typing, switching apps, or reading on-screen. The stack will form its first usage profile automatically.")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                } else {
                    ForEach(viewModel.snapshot.topApps) { app in
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(app.category.displayName)
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                            Spacer()
                            Text("\(Int(app.activeSeconds / 60))m")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                            Text(app.tokenContribution.formatted(.number.grouping(.automatic)))
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    private var trendCard: some View {
        ShadedCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("7-Day Drift")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                SparklineView(values: viewModel.snapshot.recentDays.map(\.tokens))
                    .frame(height: 86)
                HStack {
                    ForEach(viewModel.snapshot.recentDays) { day in
                        VStack(spacing: 4) {
                            Text(day.day.formatted(.dateTime.weekday(.narrow)))
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.45))
                            Text(day.tokens.formatted(.number.notation(.compactName)))
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            Text("90s idle gap closes a session.")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.32))
            Spacer()
            if !viewModel.permissionService.accessibilityGranted {
                Button("Prompt Accessibility") {
                    viewModel.requestAccessibility()
                }
                .buttonStyle(MonochromeOutlineButtonStyle())
            }
        }
    }

    private var summaryLine: String {
        let minutes = Int(viewModel.snapshot.todayActiveSeconds / 60)
        return "\(minutes)m active • \(viewModel.snapshot.totalKeyPresses) key presses"
    }

    private var currentSessionDetail: String {
        guard let session = viewModel.snapshot.currentSession else {
            return "No active session yet"
        }
        let duration = Int(session.activeSeconds / 60)
        return "\(duration)m • \(session.primaryApp.name)"
    }

    private var dashboardBackground: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black, Color(white: 0.12), Color(white: 0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Canvas { context, size in
                for index in stride(from: 0, to: Int(size.width), by: 20) {
                    for row in stride(from: 0, to: Int(size.height), by: 20) {
                        let rect = CGRect(x: CGFloat(index), y: CGFloat(row), width: 1.2, height: 1.2)
                        context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.025)))
                    }
                }
            }
            .blur(radius: 0.4)
            RadialGradient(
                colors: [.white.opacity(0.06), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 320
            )
        }
        .ignoresSafeArea()
    }
}

private struct ShadedCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.ultraThinMaterial.opacity(0.75))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

private struct MonochromeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(.black)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.white.opacity(configuration.isPressed ? 0.8 : 0.95), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

private struct MonochromeOutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.82))
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color.white.opacity(configuration.isPressed ? 0.08 : 0.04), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.76), value: configuration.isPressed)
    }
}

private struct SparklineView: View {
    let values: [Int]

    var body: some View {
        GeometryReader { proxy in
            let normalized = normalizedValues
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.03))
                Path { path in
                    guard !normalized.isEmpty else { return }
                    for (index, value) in normalized.enumerated() {
                        let x = proxy.size.width * CGFloat(index) / CGFloat(max(normalized.count - 1, 1))
                        let y = proxy.size.height * (1 - value)
                        if index == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            }
        }
    }

    private var normalizedValues: [CGFloat] {
        guard let maxValue = values.max(), maxValue > 0 else {
            return Array(repeating: 0.1, count: max(values.count, 2))
        }
        return values.map { CGFloat($0) / CGFloat(maxValue) }
    }
}
