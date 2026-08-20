import Foundation

// LOGIC: THE FLIGHT RECORDER — 2026-08-13, James's tethered-testing mandate:
// "When this thing is connected via USB-C, you should already have something that's been looking at
// everything and writing everything you care about to a file you can just glance at."
//
// Every event worth knowing appends one JSON line to Documents/jri-flight.jsonl, pulled over the
// cable with devicectl. Builder diagnoses from the recording, never from guesses — the same
// discipline as the donor's CDAPIMeter journal, applied to the whole app.
//
// Cheap by design: one serial queue, append-only, a line per event, mirrored to NSLog so a live
// `log stream` shows the same truth. No batching, no buffering — a crash loses nothing already
// written, which is exactly when the recording matters most.
public enum JRFlightRecorder {

    private static let queue = DispatchQueue(label: "jri.flight", qos: .utility)
    private static let url: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("jri-flight.jsonl")
    }()
    private static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    /// One event. `kind` is dot-namespaced ("ui.tap.askjr", "voice.say", "wake.heard") so a grep is
    /// a query; `detail` is human-readable.
    public static func log(_ kind: String, _ detail: String = "") {
        let line: String
        if let data = try? JSONSerialization.data(withJSONObject: [
            "t": iso.string(from: Date()), "k": kind, "d": detail,
        ]), let s = String(data: data, encoding: .utf8) {
            line = s + "\n"
        } else {
            line = #"{"k":"journal.encode-failed"}"# + "\n"
        }
        NSLog("[FLIGHT] \(kind) \(detail)")
        queue.async {
            if let handle = try? FileHandle(forWritingTo: url) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: Data(line.utf8))
            } else {
                try? Data(line.utf8).write(to: url)
            }
        }
    }
}
