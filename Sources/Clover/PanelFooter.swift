import AppKit
import SwiftUI

/// The bottom of the panel: when the readings were taken, refresh and settings.
struct PanelFooter: View {
    let model: AppModel
    @State private var hovered: Control?
    @State private var succeeded = false
    @Namespace private var highlight

    private enum Control { case refresh, settings }

    var body: some View {
        HStack(spacing: 2) {
            TimelineView(.everyMinute) { _ in
                ZStack { Text(status).id(status).transition(.blurReplace) }
                    .animation(.smooth(duration: 0.3), value: status)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            Spacer()
            control(.refresh, "刷新额度") {
                Button { model.refresh(force: true) } label: {
                    RefreshIcon(phase: model.isRefreshing ? .running : succeeded ? .done : .idle)
                }
            }
            control(.settings, "设置") {
                Menu {
                    Button("退出 Clover") { NSApp.terminate(nil) }
                } label: { Image(systemName: "gearshape") }
                    .menuStyle(.button)
                    .menuIndicator(.hidden)
                    .fixedSize()
            }
        }
        .buttonStyle(FooterButtonStyle())
        // The icons line up with the bars above, not the round areas around them.
        .padding(.leading, 14)
        .padding(.trailing, 7)
        .frame(height: 38)
        .onChange(of: model.isRefreshing) { _, isRefreshing in
            succeeded = !isRefreshing && !model.rows.contains(where: \.hasFailed)
        }
        .task(id: succeeded) {
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { succeeded = false }
        }
    }

    private var status: String {
        if model.isRefreshing { return "正在刷新…" }
        guard let date = model.lastUpdated else { return "尚无额度读数" }
        return "\(Elapsed.text(since: date))更新"
    }

    /// Both controls share one highlight, so it glides from one to the other.
    private func control(_ control: Control, _ label: String, @ViewBuilder content: () -> some View) -> some View {
        content()
            .foregroundStyle(.primary.opacity(hovered == control ? 0.9 : 0.55))
            .background {
                if hovered == control {
                    Circle().fill(.primary.opacity(0.08)).matchedGeometryEffect(id: "control", in: highlight)
                }
            }
            .onHover { inside in
                withAnimation(.smooth(duration: 0.2)) {
                    if inside { hovered = control } else if hovered == control { hovered = nil }
                }
            }
            .help(label)
            .accessibilityLabel(label)
    }
}

/// A round target larger than its icon, which gives when pressed and springs back.
private struct FooterButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let isPressed = configuration.isPressed
        configuration.label
            .scaleEffect(isPressed ? 0.84 : 1)
            .frame(width: 28, height: 28)
            .background(.primary.opacity(isPressed ? 0.07 : 0), in: .circle)
            .contentShape(.circle)
            .animation(isPressed ? .easeOut(duration: 0.08) : .spring(duration: 0.35, bounce: 0.45), value: isPressed)
    }
}

/// An arrow at rest, a ring while refreshing, then a tick that draws itself.
private struct RefreshIcon: View {
    enum Phase { case idle, running, done }

    let phase: Phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Image(systemName: "arrow.clockwise")
                .opacity(phase == .idle ? 1 : 0)
                .scaleEffect(phase == .idle ? 1 : 0.8)
            ring
                .opacity(phase == .running ? 1 : 0)
                .scaleEffect(phase == .done ? 1.15 : 1)
            Tick()
                .trim(from: 0, to: phase == .done ? 1 : 0)
                .stroke(style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .frame(width: 11, height: 8.5)
                .opacity(phase == .done ? 1 : 0)
        }
        .animation(.smooth(duration: 0.3), value: phase)
    }

    /// An arc circling a faint track; it closes as the refresh ends.
    private var ring: some View {
        TimelineView(.animation(paused: phase == .idle)) { context in
            let period = reduceMotion ? 3 : 0.95
            let turns = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
            ZStack {
                Circle().stroke(lineWidth: 1.3).opacity(0.22)
                Circle()
                    .trim(from: 0, to: phase == .done ? 1 : 0.28)
                    .stroke(style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                    .rotationEffect(.degrees(turns * 360))
            }
        }
        .frame(width: 12.5, height: 12.5)
    }

    private struct Tick: Shape {
        func path(in rect: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.55))
                path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            }
        }
    }
}
