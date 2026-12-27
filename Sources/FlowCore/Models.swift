import Foundation

public enum DurationInput {
    public static func parse(_ text: String) -> Int? {
        let parts = text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ":", with: ".").split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), !parts[0].isEmpty, parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }), let minutes = Int(parts[0]), minutes <= 1440 else { return nil }
        let fraction = parts.count == 2 ? String(parts[1]) : ""
        guard fraction.count <= 2 else { return nil }
        let seconds = Int(fraction.padding(toLength: 2, withPad: "0", startingAt: 0)) ?? 0
        let total = minutes * 60 + seconds
        return seconds < 60 && (1...86400).contains(total) ? total : nil
    }
    public static func format(_ seconds: Int, separator: String = ":") -> String {
        let s = max(0, seconds)
        return "\(s / 60)\(separator)\(String(format: "%02d", s % 60))"
    }
}

public struct FlowTask: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var title: String
    public var seconds: Int
    public var color: String
    public var done = false
    public init(title: String, seconds: Int, color: String = "F18C98") { self.title = title; self.seconds = seconds; self.color = color }
}

public struct Session: Codable, Equatable {
    public enum Phase: String, Codable { case running, paused, expired }
    public let taskID: UUID
    public var total: Double
    public var frozen: Double
    public var deadline: Date?
    public var phase: Phase = .running
    public init(task: FlowTask, now: Date) { taskID = task.id; total = Double(task.seconds); frozen = total; deadline = now.addingTimeInterval(total) }
    public func remaining(at now: Date) -> Double { max(0, deadline.map { $0.timeIntervalSince(now) } ?? frozen) }
    public mutating func reconcile(at now: Date) { if phase == .running && remaining(at: now) == 0 { phase = .expired; frozen = 0; deadline = nil } }
    public mutating func toggle(at now: Date) {
        reconcile(at: now)
        switch phase { case .running: frozen = remaining(at: now); deadline = nil; phase = .paused
        case .paused: deadline = now.addingTimeInterval(frozen); phase = .running
        case .expired: break }
    }
    public mutating func extend(by seconds: Int, at now: Date) {
        guard seconds > 0, total + Double(seconds) <= 86400 else { return }
        reconcile(at: now)
        frozen = remaining(at: now) + Double(seconds); total += Double(seconds)
        if phase != .paused { phase = .running; deadline = now.addingTimeInterval(frozen) }
    }
}
public struct Preferences: Codable { public var shake = true; public var sound = false; public var right = false; public var quick = 60; public var appearance = "System"; public init() {} }
public struct Snapshot: Codable { public var tasks: [FlowTask] = []; public var session: Session?; public var preferences = Preferences(); public init() {} }
