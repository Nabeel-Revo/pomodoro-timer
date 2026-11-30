import SwiftUI

/// The panel that drops down from the menu-bar item. Self-contained, so it can also be hosted in a window.
struct PanelView: View {
    @EnvironmentObject private var timer: PomodoroTimer

    private var tint: Color { timer.phase == .work ? .red : .green }

    private var phaseName: String {
        switch timer.phase {
        case .work: "Focus"
        case .shortBreak: "Short break"
        case .longBreak: "Long break"
        }
    }

    private var progress: Double {
        1 - Double(timer.remaining) / Double(timer.settings.preset.minutes(for: timer.phase) * 60)
    }

    private var time: String { String(format: "%d:%02d", timer.remaining / 60, timer.remaining % 60) }

    private var status: String {
        if timer.running {
            return "Ends at " + Date().addingTimeInterval(TimeInterval(timer.remaining)).formatted(date: .omitted, time: .shortened)
        }
        guard let pausedAt = timer.pausedAt else { return "Ready" }
        let minutes = Int(Date().timeIntervalSince(pausedAt) / 60)
        return minutes > 0 ? "Paused \(minutes) min" : "Paused"
    }

    var body: some View {
        VStack(spacing: 14) {
            ring
            controls
            Divider()
            presets
            Divider()
            stats
            Divider()
            HStack {
                Text("⌃⌥P start / pause  ·  ⌃⌥K skip").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q").controlSize(.small)
            }
        }
        .padding(16)
        .frame(width: 300)
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(tint.opacity(0.18), lineWidth: 10)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(tint, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.3), value: progress)
            VStack(spacing: 2) {
                Text(phaseName.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(tint)
                Text(time).font(.system(size: 46, weight: .semibold, design: .rounded).monospacedDigit())
                Text(status).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(width: 190, height: 190)
        .padding(.top, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(phaseName) timer")
        .accessibilityValue("\(time) remaining, \(status)")
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button { timer.reset() } label: { Image(systemName: "arrow.counterclockwise") }
                .keyboardShortcut("r").help("Reset (⌘R)").accessibilityLabel("Reset")
            Button { timer.toggle() } label: {
                Label(timer.running ? "Pause" : "Start", systemImage: timer.running ? "pause.fill" : "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(tint).keyboardShortcut("s").help("⌘S, or ⌃⌥P from any app")
            Button { timer.skip() } label: { Image(systemName: "forward.end.fill") }
                .keyboardShortcut("k").help("Skip (⌘K, or ⌃⌥K from any app)").accessibilityLabel("Skip")
        }
        .controlSize(.large)
    }

    private var presets: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Preset", selection: Binding(get: { timer.settings.preset }, set: { timer.select($0) })) {
                ForEach(timer.allPresets, id: \.self) { preset in
                    Text("\(preset.name)  ·  \(preset.work) / \(preset.shortBreak) / \(preset.longBreak) min").tag(preset)
                }
            }
            DisclosureGroup("New custom timer") { CustomTimerForm().padding(.top, 6) }
        }
    }

    private var stats: some View {
        let today = timer.sessions(today: Date()), goal = timer.settings.dailyGoal
        return VStack(spacing: 8) {
            HStack(spacing: 4) {
                Text("Today")
                ForEach(0..<goal, id: \.self) { index in
                    Capsule().fill(index < today ? Color.red : Color.secondary.opacity(0.25)).frame(height: 6)
                }
                Text("\(today) / \(goal)").monospacedDigit().foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Today")
            .accessibilityValue("\(today) of \(goal) sessions")
            HStack {
                Text("🔥 \(timer.streak()) day streak  ·  best \(timer.bestStreak())")
                Spacer()
                Text("Week \(timer.sessions(thisWeek: Date()))").foregroundStyle(.secondary)
            }
            row("Daily goal: \(goal) session\(goal == 1 ? "" : "s")") {
                Stepper("Daily goal", value: $timer.settings.dailyGoal, in: 1...8)
            }
            row("Auto-start breaks") { Toggle("Auto-start breaks", isOn: $timer.settings.autoStartBreaks) }
            row("Auto-start work") { Toggle("Auto-start work", isOn: $timer.settings.autoStartWork) }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
    }

    /// Visible label on the left, control on the right; the control keeps its own label for VoiceOver.
    private func row(_ title: String, @ViewBuilder control: () -> some View) -> some View {
        HStack {
            Text(title).accessibilityHidden(true)
            Spacer()
            control().labelsHidden()
        }
    }
}

final class Draft: ObservableObject {
    @Published var name = "Custom"
    @Published var work = 30
    @Published var shortBreak = 5
    @Published var longBreak = 15
}

struct CustomTimerForm: View {
    @EnvironmentObject private var timer: PomodoroTimer
    // shortcut: @State is a macro the Command Line Tools can't expand on macOS 26; drop this class once it can
    @StateObject private var draft = Draft()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("Name", text: $draft.name).textFieldStyle(.roundedBorder)
            Stepper("Work: \(draft.work) min", value: $draft.work, in: 1...180)
            Stepper("Break: \(draft.shortBreak) min", value: $draft.shortBreak, in: 1...60)
            Stepper("Long break: \(draft.longBreak) min", value: $draft.longBreak, in: 1...120)
            Button("Save & Use") {
                timer.addCustom(Preset(name: draft.name.trimmingCharacters(in: .whitespaces), work: draft.work, shortBreak: draft.shortBreak, longBreak: draft.longBreak))
            }
            .disabled(draft.name.trimmingCharacters(in: .whitespaces).isEmpty)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}
