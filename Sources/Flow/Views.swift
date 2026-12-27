import SwiftUI
import AppKit
import ServiceManagement
import FlowCore

private let colors = ["F18C98", "83B4FF", "BE9AF7", "78DCB0", "F6BC70"]
private func flowColor(_ hex: String) -> Color { let n = UInt32(hex, radix: 16) ?? 0xF18C98; return Color(red: Double((n >> 16) & 255)/255, green: Double((n >> 8) & 255)/255, blue: Double(n & 255)/255) }

struct TaskMenu: View {
    let store: Store
    let started: () -> Void
    @State private var name = ""
    @State private var duration = "25"
    @State private var editing: UUID?
    @State private var settings = false
    @State private var replacement: FlowTask?
    var body: some View {
        VStack(spacing: 8) {
            HStack { Text(settings ? "Settings" : "Tasks").font(.headline); if !settings { Text("\(store.state.tasks.filter(\.done).count)/\(store.state.tasks.count)").foregroundStyle(.secondary) }; Spacer(); Button { settings.toggle() } label: { Image(systemName: settings ? "chevron.left" : "gearshape") }.help("Settings") }
            if settings { PreferencesView(store: store) } else {
                ScrollView { VStack(spacing: 3) { ForEach(store.state.tasks) { task in
                    HStack(spacing: 7) {
                        Image(systemName: "line.3.horizontal").foregroundStyle(.tertiary).draggable(task.id.uuidString).help("Drag to reorder")
                        Button { store.check(task.id) } label: { Image(systemName: task.done ? "checkmark.circle.fill" : "circle").foregroundStyle(flowColor(task.color)) }.accessibilityLabel(task.done ? "Uncheck" : "Complete")
                        Text(task.title).lineLimit(1).strikethrough(task.done).foregroundStyle(task.done ? Color.secondary : Color.primary)
                        Spacer(minLength: 2)
                        Text(DurationInput.format(task.seconds)).monospacedDigit().foregroundStyle(.secondary)
                        if !task.done { Button { if store.state.session?.taskID == task.id && store.state.session?.phase != .expired { store.toggle(); started() } else if store.state.session != nil { replacement = task } else { store.start(task); started() } } label: { Image(systemName: store.state.session?.taskID == task.id && store.state.session?.phase == .running ? "pause.fill" : "play.fill") }.help("Start or pause") }
                        Button { withAnimation(.easeInOut(duration: 0.18)) { editing = editing == task.id ? nil : task.id } } label: { Image(systemName: "ellipsis") }.help("Edit task")
                    }.frame(minHeight: 28).dropDestination(for: String.self) { values, _ in guard let value = values.first, let id = UUID(uuidString: value) else { return false }; withAnimation(.spring(duration: 0.22)) { store.move(id, to: task.id) }; return true }
                    if editing == task.id { TaskEditor(task: task, store: store) { editing = nil }.id(task.id) }
                } } }.frame(maxHeight: 280)
                Divider()
                HStack { TextField("New task", text: $name); TextField("2.10", text: $duration).frame(width: 52).help("Minutes.seconds"); Button(action: add) { Image(systemName: "plus") }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || DurationInput.parse(duration) == nil) }.onSubmit(add)
                if let s = DurationInput.parse(duration) { Text("Duration: \(DurationInput.format(s))").font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .trailing) }
            }
        }.padding(12).frame(width: 310).font(.system(size: 12)).buttonStyle(.borderless)
        .alert("Replace active timer?", isPresented: Binding(get: { replacement != nil }, set: { if !$0 { replacement = nil } })) { Button("Replace") { if let task = replacement { store.start(task); started() }; replacement = nil }; Button("Cancel", role: .cancel) { replacement = nil } }
    }
    private func add() { let title = name.trimmingCharacters(in: .whitespacesAndNewlines); guard !title.isEmpty, let seconds = DurationInput.parse(duration) else { return }; store.add(title, seconds); name = "" }
}

private struct TaskEditor: View {
    @State var task: FlowTask
    let store: Store
    let close: () -> Void
    @State private var duration = ""
    var body: some View {
        VStack(spacing: 7) {
            HStack { TextField("Name", text: $task.title); TextField("Time", text: $duration).frame(width: 55) }
            HStack { ForEach(colors, id: \.self) { c in Button { task.color = c } label: { Circle().fill(flowColor(c)).frame(width: 15,height: 15).overlay { if task.color == c { Image(systemName: "checkmark").font(.system(size: 9)).foregroundStyle(.black) } } }.accessibilityLabel("Color \(c)") }; Spacer(); Button { store.delete(task.id); close() } label: { Image(systemName: "trash").foregroundStyle(.red) }; Button("Save") { if let s = DurationInput.parse(duration) { task.seconds = s; task.title = task.title.trimmingCharacters(in: .whitespacesAndNewlines); store.update(task); close() } }.disabled(DurationInput.parse(duration) == nil || task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) }
        }.padding(7).background(.quaternary, in: RoundedRectangle(cornerRadius: 8)).onAppear { duration = DurationInput.format(task.seconds, separator: ".") }
    }
}

// A real window-server backdrop, not a SwiftUI material over an opaque fill.
private struct HUDBackdrop: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.appearance = NSAppearance(named: .darkAqua)
        view.blendingMode = .behindWindow
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = 20
        view.layer?.masksToBounds = true
        return view
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct TimerHUD: View {
    let store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var custom = "0.30"
    var body: some View {
        if let session = store.state.session, let task = store.active {
            TimelineView(.periodic(from: .now, by: session.phase == .running ? 1 : 3600)) { context in
                let expired = session.phase == .expired
                let remaining = session.remaining(at: context.date)
                let progress = expired ? 1 : min(1, remaining / max(1, session.total))
                HStack(spacing: 8) {
                    Image(systemName: expired ? "exclamationmark.circle" : "timer")
                    Text(expired ? "Time done" : task.title).lineLimit(1).fontWeight(.medium)
                    Spacer(minLength: 0)
                    if expired { Button("OK") { store.stop() } } else { Text(DurationInput.format(Int(ceil(remaining)))).monospacedDigit(); Button { store.toggle() } label: { Image(systemName: session.phase == .paused ? "play.fill" : "pause.fill") }.help("Pause or resume") }
                    Menu { Button("+\(DurationInput.format(store.state.preferences.quick))") { store.extend(store.state.preferences.quick) }; Button("+30 seconds") { store.extend(30) }; Button("+5 minutes") { store.extend(300) }; Button("Custom extension…") { customExtension() }; Divider(); Button("Reset timer") { store.start(task) }; Button("Complete task") { store.check(task.id) }; Button("Stop timer") { store.stop() } } label: { Image(systemName: "ellipsis") }.menuIndicator(.hidden).fixedSize().help("Timer options")
                }.font(.system(size: 14, weight: .medium)).buttonStyle(.borderless)
                .foregroundStyle(Color.white)
                .environment(\.colorScheme, .dark)
                .padding(.horizontal, 15).frame(width: 292, height: 48)
                .background {
                    ZStack(alignment: .leading) {
                        HUDBackdrop()
                        Color.black.opacity(0.12)
                        GeometryReader { geo in
                            Capsule()
                                .fill(flowColor(expired ? "FF7753" : task.color).opacity(expired ? 0.38 : 0.28))
                                .frame(width: max(0, geo.size.width * progress))
                                .animation(reduceMotion ? nil : .linear(duration: 1), value: progress)
                        }.padding(3)
                    }.clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(LinearGradient(colors: [.white.opacity(0.48), .white.opacity(0.08), .white.opacity(0.24)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.65).allowsHitTesting(false) }
                .shadow(color: .black.opacity(0.25), radius: 5, x: 0, y: 3)
                .modifier(ShakeEffect(enabled: expired && store.state.preferences.shake && !reduceMotion))

            }.frame(width: 316,height: 68)
        }
    }
    private func customExtension() {
        let alert = NSAlert(); alert.messageText = "Extend timer"; alert.informativeText = "Minutes.seconds (e.g. 2.1 = 2:10)"; let field = NSTextField(string: custom); field.frame = NSRect(x: 0,y: 0,width: 200,height: 24); alert.accessoryView = field; alert.addButton(withTitle: "Add"); alert.addButton(withTitle: "Cancel"); alert.window.initialFirstResponder = field
        if alert.runModal() == .alertFirstButtonReturn, let s = DurationInput.parse(field.stringValue) { custom = field.stringValue; store.extend(s) }
    }
}

private struct PreferencesView: View {
    let store: Store
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var error = ""
    private func binding<T>(_ path: WritableKeyPath<Preferences,T>) -> Binding<T> { Binding(get: { store.state.preferences[keyPath: path] }, set: { store.preference(path, $0) }) }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Picker("Appearance", selection: binding(\.appearance)) { ForEach(["System","Light","Dark"], id: \.self) { Text($0) } }
            Picker("HUD position", selection: binding(\.right)) { Text("Center").tag(false); Text("Right").tag(true) }
            Picker("Quick extension", selection: binding(\.quick)) { Text("30 sec").tag(30); Text("1 min").tag(60); Text("5 min").tag(300) }
            Divider(); Toggle("Completion shake", isOn: binding(\.shake)); Toggle("Completion sound", isOn: binding(\.sound)); Toggle("Launch at login", isOn: $login).onChange(of: login) { _, value in do { if value { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }; error = "" } catch { self.error = error.localizedDescription } }
            if !error.isEmpty { Text(error).font(.caption).foregroundStyle(.red) }; Divider(); Button("Quit Flow") { NSApp.terminate(nil) }
        }.toggleStyle(.switch).controlSize(.small)
    }
}

private struct ShakeEffect: ViewModifier {
    let enabled: Bool
    func body(content: Content) -> some View {
        if enabled { content.keyframeAnimator(initialValue: CGFloat.zero, repeating: true) { view, offset in view.offset(x: offset) } keyframes: { _ in LinearKeyframe(-4, duration: 0.07); LinearKeyframe(4, duration: 0.09); LinearKeyframe(-3, duration: 0.09); LinearKeyframe(3, duration: 0.09); LinearKeyframe(0, duration: 0.16); LinearKeyframe(0, duration: 1.7) } } else { content }
    }
}
