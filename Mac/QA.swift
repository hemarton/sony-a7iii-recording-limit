import SwiftUI
import AppKit

@main struct QA {
    @MainActor static func main() async throws {
        _ = NSApplication.shared
        let f = Flow()
        func shot(_ name: String) throws {
            let view = Guide(f: f).frame(width: 884, height: 728)
            let host = NSHostingView(rootView: view)
            host.frame = NSRect(x: 0, y: 0, width: 884, height: 728)
            host.layoutSubtreeIfNeeded()
            let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
            host.cacheDisplay(in: host.bounds, to: bitmap)
            try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "output/\(name).png"))
        }
        try shot("start")
        for undo in [false, true] {
            f.reset(true, extended: undo)
            precondition(!f.canApply && f.practice)
            f.connect(.check)
            f.cable = true
            f.countdown(8)
            f.start()
            try await Task.sleep(nanoseconds: 900_000_000)
            precondition(f.stage == .review && f.next == (undo ? .undo : .extend))
            try shot(undo ? "undo" : "review")
            f.proceed()
            precondition(f.stage == .approve && f.cable && f.wait == 0)
            f.phrase = "YES"
            precondition(!f.canApply)
            f.phrase = f.mode.rawValue.uppercased()
            precondition(f.canApply)
            let original = f.report
            f.report?.memory = Snapshot(model: "ILCE-7M3", version: "37114_13.2026020901", limit: "00:29:50", region: "CX62201_CE7")
            precondition(!f.canApply)
            f.regionOK = true
            precondition(f.canApply)
            f.report = original
            try shot("confirm")
            f.start()
            try await Task.sleep(nanoseconds: 900_000_000)
            precondition(f.stage == .saved)
            f.connect(.verify)
            f.cable = true
            f.countdown(8)
            f.start()
            try await Task.sleep(nanoseconds: 900_000_000)
            precondition(f.stage == .done)
            print("Practice cycle OK", undo ? "Undo" : "Extend")
        }
        f.reset(true)
        f.stage = .busy
        f.mode = .extend
        f.finish(Report(ok: false, attempted: true, error: "Synthetic read-back error"))
        precondition(f.stage == .failed && !f.canApply && f.issue?.attempted == true)
        print("Unconfirmed write stops the workflow")
    }
}
