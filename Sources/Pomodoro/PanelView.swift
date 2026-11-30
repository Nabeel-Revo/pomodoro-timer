import SwiftUI

// shortcut: @State is a macro the Command Line Tools can't expand on macOS 26; drop this class once it can
final class PanelState: ObservableObject {
    @Published var showSettings: Bool
    init(showSettings: Bool) { self.showSettings = showSettings }
}

private let ember = Color(red: 0.95, green: 0.33, blue: 0.20)
private let glow = Color(red: 1.0, green: 0.62, blue: 0.30)

/// The panel that drops down from the menu-bar item: a timer card and a settings card in one fixed frame.
/// Everything is vector shapes animated only on state change, so it costs nothing while closed or idle.
struct PanelView: View {
    @EnvironmentObject private var timer: PomodoroTimer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var state: PanelState

    init(showSettings: Bool = false) { _state = StateObject(wrappedValue: PanelState(showSettings: showSettings)) }

    private var tint: Color { timer.phase == .work ? ember : .mint }
    private var spring: Animation? { reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85) }

    var body: some View {
        ZStack {
            if state.showSettings {
                SettingsCard(close: { withAnimation(spring) { state.showSettings = false } })
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                timerCard.transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .frame(width: 280, height: 360)
        .background {
            ZStack {
                Color.black.opacity(0.72)  // over the panel's own material, so it stays a native vibrant window
                RadialGradient(colors: [tint.opacity(0.30), .clear], center: .topLeading, startRadius: 0, endRadius: 260)
            }
            .animation(spring, value: timer.phase)
        }
        .clipped()
        .preferredColorScheme(.dark)
    }

    // MARK: Timer card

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

    private var time: String { String(format: "%02d:%02d", timer.remaining / 60, timer.remaining % 60) }

    private var status: String {
        if timer.running {
            return "Ends " + Date().addingTimeInterval(TimeInterval(timer.remaining)).formatted(date: .omitted, time: .shortened)
        }
        guard let pausedAt = timer.pausedAt else { return timer.settings.preset.name }
        let minutes = Int(Date().timeIntervalSince(pausedAt) / 60)
        return minutes > 0 ? "Paused \(minutes) min" : "Paused"
    }

    /// Position in the long-break cycle: one dot per finished session, all lit during the long break.
    private var cycleDots: Int {
        let done = timer.sessions(today: Date()) % PomodoroTimer.sessionsBeforeLongBreak
        return done == 0 && timer.phase == .longBreak ? PomodoroTimer.sessionsBeforeLongBreak : done
    }

    private var timerCard: some View {
        VStack(spacing: 14) {
            ring
            HStack(spacing: 14) {
                Button { withAnimation(spring) { timer.reset() } } label: { Image(systemName: "arrow.uturn.backward") }
                    .buttonStyle(RoundButton()).keyboardShortcut("r").help("Reset (⌘R)").accessibilityLabel("Reset")
                Button { withAnimation(spring) { timer.toggle() } } label: {
                    Text(timer.running ? "PAUSE" : "START").contentTransition(.opacity)
                }
                .buttonStyle(PillButton(tint: timer.running ? nil : tint)).keyboardShortcut("s")
                .help("⌘S, or ⌃⌥P from any app")
                Button { withAnimation(spring) { timer.skip() } } label: { Image(systemName: "forward.end") }
                    .buttonStyle(RoundButton()).keyboardShortcut("k").help("Skip (⌘K, or ⌃⌥K from any app)").accessibilityLabel("Skip")
            }
            Text("\(timer.sessions(today: Date())) / \(timer.settings.dailyGoal) today   ·   🔥 \(timer.streak()) day streak")
                .font(.caption).foregroundStyle(.secondary).monospacedDigit()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topTrailing) {
            Button { withAnimation(spring) { state.showSettings = true } } label: { Image(systemName: "gearshape") }
                .buttonStyle(RoundButton(size: 28)).keyboardShortcut(",").help("Settings (⌘,)").accessibilityLabel("Settings")
                .padding(10)
        }
        .background {  // keeps ⌘Q working on this card; the visible Quit button lives in Settings
            Button("Quit") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q").opacity(0).accessibilityHidden(true)
        }
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: 6)
            Circle()
                .trim(from: 0, to: max(progress, 0.0001))
                .stroke(
                    // gradient ends at the arc's tip, so the bright end travels with it
                    AngularGradient(colors: [tint, tint, timer.phase == .work ? glow : .white], center: .center, startAngle: .zero, endAngle: .degrees(360 * max(progress, 0.0001))),
                    style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: tint.opacity(timer.running ? 0.7 : 0), radius: 6)
                .opacity(progress > 0 ? 1 : 0)
                .animation(reduceMotion ? nil : .linear(duration: 1), value: progress)
            VStack(spacing: 8) {
                Image(systemName: timer.phase == .work ? "eye" : "cup.and.saucer")
                    .font(.system(size: 17)).foregroundStyle(.secondary)
                    .id(timer.phase).transition(.scale.combined(with: .opacity))
                Text(time)
                    .font(.system(size: 48, weight: .semibold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                    .animation(reduceMotion ? nil : .default, value: timer.remaining)
                HStack(spacing: 7) {
                    ForEach(0..<PomodoroTimer.sessionsBeforeLongBreak, id: \.self) { index in
                        Capsule().fill(index < cycleDots ? ember : Color.white.opacity(0.18)).frame(width: 4, height: 10)
                    }
                }
                .animation(spring, value: cycleDots)
                VStack(spacing: 2) {
                    Text(phaseName.uppercased()).font(.caption.weight(.medium)).tracking(1.5).foregroundStyle(tint)
                    Text(status).font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 216, height: 216)
        .animation(spring, value: timer.phase)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(phaseName) timer")
        .accessibilityValue("\(time) remaining, \(status), session \(cycleDots) of \(PomodoroTimer.sessionsBeforeLongBreak) before the long break")
    }
}

// MARK: - Settings card

private struct SettingsCard: View {
    @EnvironmentObject private var timer: PomodoroTimer
    let close: () -> Void

    /// Editing a length saves it as the "Custom" preset. That restarts the session, so rows lock while running.
    private func minutes(_ keyPath: WritableKeyPath<Preset, Int>) -> Binding<Int> {
        Binding(get: { timer.settings.preset[keyPath: keyPath] }, set: { value in
            var preset = timer.settings.preset
            preset[keyPath: keyPath] = value
            preset.name = "Custom"
            timer.addCustom(preset)
        })
    }

    var body: some View {
        VStack(spacing: 9) {
            HStack {
                Text("Settings").font(.title3.weight(.semibold))
                Spacer()
                Button(action: close) { Image(systemName: "xmark") }
                    .buttonStyle(RoundButton(size: 28)).keyboardShortcut(.cancelAction).accessibilityLabel("Close settings")
            }
            HStack {
                Text("Preset").accessibilityHidden(true)
                Spacer()
                Picker("Preset", selection: Binding(get: { timer.settings.preset }, set: { timer.select($0) })) {
                    ForEach(timer.allPresets, id: \.self) { Text($0.name).tag($0) }
                }
                .labelsHidden().fixedSize()
            }
            Group {
                stepper("Focus session", value: minutes(\.work), in: 1...180, unit: "min")
                stepper("Short break", value: minutes(\.shortBreak), in: 1...60, unit: "min")
                stepper("Long break", value: minutes(\.longBreak), in: 1...120, unit: "min")
            }
            .disabled(timer.running)
            .help(timer.running ? "Pause the timer to change lengths" : "Saved as the Custom preset")
            Divider()
            stepper("Daily goal", value: $timer.settings.dailyGoal, in: 1...8, unit: "sess.")
            toggle("Auto-start breaks", isOn: $timer.settings.autoStartBreaks)
            toggle("Auto-start work", isOn: $timer.settings.autoStartWork)
            Spacer(minLength: 0)
            Text("⌃⌥P start / pause  ·  ⌃⌥K skip  ·  from any app")
                .font(.caption2).opacity(0.4).frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Text("Best streak \(timer.bestStreak())  ·  week \(timer.sessions(thisWeek: Date()))")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q").controlSize(.small)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // Visible label on the left, native control on the right; the control keeps its own label for VoiceOver.
    private func stepper(_ title: String, value: Binding<Int>, in range: ClosedRange<Int>, unit: String) -> some View {
        HStack(spacing: 6) {
            Text(title).accessibilityHidden(true)
            Spacer()
            Text("\(value.wrappedValue)").font(.title3.weight(.semibold).monospacedDigit()).contentTransition(.numericText())
                .animation(.default, value: value.wrappedValue)
            Text(unit).font(.caption).foregroundStyle(.secondary).frame(width: 30, alignment: .leading)
            Stepper(title, value: value, in: range).labelsHidden()
        }
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title).accessibilityHidden(true)
            Spacer()
            Toggle(title, isOn: isOn).labelsHidden().toggleStyle(.switch).controlSize(.small).tint(ember)
        }
    }
}

// MARK: - Button styles

private struct RoundButton: ButtonStyle {
    var size: CGFloat = 40

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: size * 0.38, weight: .medium))
            .foregroundStyle(.primary.opacity(0.85))
            .frame(width: size, height: size)
            .background(Circle().fill(Color.white.opacity(configuration.isPressed ? 0.16 : 0.06)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1))
            .contentShape(Circle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private struct PillButton: ButtonStyle {
    var tint: Color?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold)).tracking(1.5)
            .frame(width: 108, height: 40)
            .background(Capsule().fill(tint ?? Color.white.opacity(0.16)))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
