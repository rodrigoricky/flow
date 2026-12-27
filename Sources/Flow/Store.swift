import AppKit
import SwiftUI
import FlowCore

@MainActor @Observable final class Store {
    private(set) var state = Snapshot()
    @ObservationIgnored private var expiry: Task<Void, Never>?
    @ObservationIgnored var changed: (() -> Void)?
    private let key = "flow.state.v1"
    init() {
        if let data = UserDefaults.standard.data(forKey: key), let saved = try? JSONDecoder().decode(Snapshot.self, from: data) { state = saved }
        if let s = state.session, !state.tasks.contains(where: { $0.id == s.taskID && !$0.done }) { state.session = nil }
        reconcile()
    }
    var active: FlowTask? { state.tasks.first { $0.id == state.session?.taskID } }
    func commit() {
        if let data = try? JSONEncoder().encode(state) { UserDefaults.standard.set(data, forKey: key) }
        schedule(); changed?()
    }
    func reconcile() {
        let before = state.session?.phase
        state.session?.reconcile(at: Date())
        if before == .running && state.session?.phase == .expired && state.preferences.sound { NSSound.beep() }
        commit()
    }
    private func schedule() {
        expiry?.cancel(); expiry = nil
        guard let s = state.session, s.phase == .running else { return }
        let delay = s.remaining(at: Date())
        expiry = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            guard !Task.isCancelled else { return }; self?.reconcile()
        }
    }
    func add(_ title: String, _ seconds: Int) { state.tasks.append(FlowTask(title: title, seconds: seconds)); commit() }
    func update(_ task: FlowTask) { if let i = state.tasks.firstIndex(where: { $0.id == task.id }) { state.tasks[i] = task; commit() } }
    func check(_ id: UUID) { guard let i = state.tasks.firstIndex(where: { $0.id == id }) else { return }; state.tasks[i].done.toggle(); if state.tasks[i].done && state.session?.taskID == id { state.session = nil }; commit() }
    func delete(_ id: UUID) { state.tasks.removeAll { $0.id == id }; if state.session?.taskID == id { state.session = nil }; commit() }
    func move(_ id: UUID, to target: UUID) { guard id != target, let i = state.tasks.firstIndex(where: { $0.id == id }), let j = state.tasks.firstIndex(where: { $0.id == target }) else { return }; let item = state.tasks.remove(at: i); state.tasks.insert(item, at: j); commit() }
    func start(_ task: FlowTask) { guard !task.done else { return }; state.session = Session(task: task, now: Date()); commit() }
    func toggle() { state.session?.toggle(at: Date()); commit() }
    func extend(_ seconds: Int) { state.session?.extend(by: seconds, at: Date()); commit() }
    func stop() { state.session = nil; commit() }
    func preference<T>(_ path: WritableKeyPath<Preferences,T>, _ value: T) { state.preferences[keyPath: path] = value; commit() }
}
