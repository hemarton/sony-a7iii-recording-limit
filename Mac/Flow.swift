import SwiftUI
import AppKit

struct Snapshot: Codable {
    let model, version, limit, region: String
}
struct Report: Codable {
    let ok, attempted: Bool
    var folder, error, identity, action, confirmed: String?
    var memory, stored: Snapshot?
    var count: Int?
    var otherSession: Bool?
    var released: Bool?
    static func sample(_ extended: Bool) -> Report {
        let data = Snapshot(model: "ILCE-7M3", version: "37114_13.2026020901",
                            limit: extended ? "13:01:00" : "00:29:50", region: "CX62201_AP2")
        return Report(ok: true, attempted: false, identity: "practice", action: extended ? "undo" : "extend",
                      memory: data, stored: data, count: 4)
    }
}

enum Stage { case prepare, connect, busy, review, approve, saved, done, failed }
enum Mode: String {
    case check, extend, undo, verify
    var writing: Bool { self == .extend || self == .undo }
    var target: String { self == .extend ? "13:01:00" : "00:29:50" }
}


enum Helper {
    static func call(_ mode: Mode, _ ticket: String) throws -> Report {
        let tool = Bundle.main.resourceURL!.appendingPathComponent("CameraSession/CameraSession")
        guard FileManager.default.isExecutableFile(atPath: tool.path) else { throw CocoaError(.fileNoSuchFile) }
        let signature = Process()
        signature.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        signature.arguments = ["--verify", "--deep", "--strict", Bundle.main.bundlePath]
        try signature.run()
        signature.waitUntilExit()
        guard signature.terminationStatus == 0 else {
            return Report(ok: false, attempted: false, error: "App integrity check failed. No USB access was attempted.")
        }
        // Run the helper through sudo from this login session. The camera's USB interface
        // cannot be opened from a process started by "do shell script ... with administrator
        // privileges" (IOCreatePlugInInterfaceForService: out of resources), while sudo works.
        let askpass = Bundle.main.resourceURL!.appendingPathComponent("askpass.sh")
        guard FileManager.default.isExecutableFile(atPath: askpass.path) else { throw CocoaError(.fileNoSuchFile) }
        let proc = Process(), out = Pipe()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        proc.currentDirectoryURL = URL(fileURLWithPath: "/")
        proc.environment = ["SUDO_ASKPASS": askpass.path, "PATH": "/usr/bin:/bin:/usr/sbin:/sbin"]
        proc.arguments = ["-k", "-A", "/usr/bin/env", "-i", "HOME=/var/root", "PATH=/usr/bin:/bin:/usr/sbin:/sbin",
                          tool.path, mode.rawValue, ticket, String(getuid())]
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = out
        proc.standardError = FileHandle.nullDevice
        try proc.run()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 && String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return Report(ok: false, attempted: false, error: "Authorization cancelled or password not accepted.")
        }
        return try JSONDecoder().decode(Report.self, from: data)
    }
}

final class Delegate: NSObject, NSApplicationDelegate {
    static var locked = false {
        didSet {
            for w in NSApp.windows {
                w.standardWindowButton(.closeButton)?.isEnabled = !locked
            }
        }
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        Self.locked ? .terminateCancel : .terminateNow
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { !Self.locked }
}

@MainActor final class Flow: ObservableObject {
    @Published var stage: Stage = .prepare
    @Published var mode: Mode = .check
    @Published var practice = false
    @Published var demoExtended = false
    @Published var checks = Array(repeating: false, count: 5)
    @Published var regionOK = false
    @Published var phrase = ""
    @Published var wait = 0
    @Published var cable = false
    @Published var report: Report?
    @Published var issue: Report?
    @Published var previous: Mode = .extend
    @Published var released: Bool?
    @Published var folder = UserDefaults.standard.string(forKey: "lastFolder") ?? ""
    @Published var blocked = UserDefaults.standard.bool(forKey: "unconfirmedWrite")
    private var timer: Timer?
    private var activity: NSObjectProtocol?
    // Regions where Extend has worked on a real camera: AP2 (original author), CEC (Europe, this fork).
    static let tested: Set<String> = ["CX62201_AP2", "CX62201_CEC"]
    var unusual: Bool { !Self.tested.contains(report?.memory?.region ?? "") }
    var next: Mode { report?.action == "undo" ? .undo : .extend }
    var canApply: Bool {
        guard mode.writing, stage == .approve, mode == next, report?.ok == true, report?.count != nil,
              report?.identity != nil, (!blocked || practice), (!unusual || regionOK) else { return false }
        return phrase == mode.rawValue.uppercased()
    }
    func reset(_ demo: Bool = false, extended: Bool = false) {
        guard stage != .busy else { return }
        timer?.invalidate()
        stage = .prepare; mode = .check; practice = demo; demoExtended = extended
        checks = Array(repeating: demo, count: 5)
        regionOK = false; phrase = ""; report = nil; issue = nil
    }
    func connect(_ op: Mode) {
        guard stage != .busy else { return }
        // Only the check after a write needs a restart: it proves the new limit survived power-off.
        mode = op; stage = .connect; cable = false; phrase = ""; regionOK = false
        timer?.invalidate(); wait = op == .verify ? -1 : 0
    }
    // From the report straight to approval. The write session repeats every check of the
    // read-only session before writing, so the camera can stay connected in between.
    func proceed() {
        guard stage == .review else { return }
        timer?.invalidate()
        mode = next; stage = .approve; cable = true; wait = 0; phrase = ""; regionOK = false
    }
    func countdown(_ seconds: Int) {
        wait = practice ? 0 : seconds
        timer?.invalidate()
        if wait > 0 {
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] t in
                MainActor.assumeIsolated {
                    guard let self, self.wait > 0 else { t.invalidate(); return }
                    self.wait -= 1
                    if self.wait == 0 { t.invalidate() }
                }
            }
        }
    }
    func start() {
        let op = mode
        guard checks.allSatisfy({$0}), cable, wait == 0,
              op.writing ? canApply : stage == .connect else { return }
        let ticket: String
        if op == .check { ticket = "-" }
        else {
            guard let identity = report?.identity else { return }
            ticket = identity + (op.writing ? "-\(report!.count!)" : "")
        }
        stage = .busy; issue = nil
        if practice {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                var response = Report.sample(self.demoExtended)
                if op.writing {
                    self.demoExtended = op == .extend
                    response.confirmed = op.target
                }
                self.finish(response)
            }
            return
        }
        guard ticket != "practice" && !ticket.hasPrefix("practice-") else { resetFailure(); return }
        Delegate.locked = true
        if op.writing { UserDefaults.standard.set(true, forKey: "unconfirmedWrite") }
        activity = ProcessInfo.processInfo.beginActivity(options: [.idleSystemSleepDisabled, .userInitiated],
                                                              reason: "A7 camera session")
        DispatchQueue.global(qos: .userInitiated).async {
            let response = try? Helper.call(op, ticket)
            DispatchQueue.main.async {
                if let activity = self.activity { ProcessInfo.processInfo.endActivity(activity) }
                self.activity = nil
                Delegate.locked = false
                if let response { self.finish(response) } else { self.resetFailure() }
            }
        }
    }
    func resetFailure() {
        finish(Report(ok: false, attempted: mode.writing, error: "The camera helper returned no valid result."))
    }
    func finish(_ result: Report) {
        released = practice ? true : result.released
        if let path = result.folder, path.hasPrefix("/Users/Shared/A7-Limit-") {
            folder = path
            UserDefaults.standard.set(path, forKey: "lastFolder")
        }
        if mode.writing && !practice {
            blocked = result.attempted && (!result.ok || result.confirmed != mode.target)
            UserDefaults.standard.set(blocked, forKey: "unconfirmedWrite")
        }
        guard result.ok else { issue = result; stage = .failed; return }
        switch mode {
        case .check:
            report = result; stage = .review
        case .verify:
            guard result.identity == report?.identity, result.memory?.limit == previous.target,
                  result.stored?.limit == previous.target else {
                if !practice {
                    blocked = true
                    UserDefaults.standard.set(true, forKey: "unconfirmedWrite")
                }
                issue = Report(ok: false, attempted: false, error: "The limit was not confirmed after restart. Do not retry.")
                stage = .failed
                return
            }
            report = result; stage = .done
        case .extend, .undo:
            guard result.confirmed == mode.target else {
                issue = Report(ok: false, attempted: true, error: "Unconfirmed result.")
                stage = .failed; return
            }
            previous = mode; stage = .saved
        }
    }
}
