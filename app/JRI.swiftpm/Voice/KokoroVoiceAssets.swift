//
//  KokoroVoiceAssets.swift
//  JRI · App · Voice
//
//  Kokoro wiring 3/6 + 4/6 — asset resolution, the HnNSF linear weights, the voice ref_s loader,
//  and the acoustic self-test input. All Apache-2.0 assets delivered outside the binary
//  (Background Assets); this resolves where they live and parses them.
//
//  Asset directory resolution order:
//    1. DEBUG env `JRI_KOKORO_DIR` (point at the dev cache for sim/device validation)
//    2. Application Support/Kokoro (Background Assets destination — production)
//    3. app bundle "Kokoro" subdir (fallback)
//

import Foundation

public enum KokoroVoiceAssets {

    /// Where the models + voices + weights live.
    /// LOGIC: wired-app addition — the weights RIDE IN THE BUNDLE (`KokoroAssets`, declared as a
    /// package resource), so a phone with no access to the dev Mac's disk still has the real voice.
    /// The donor's resolution order is preserved around it: env override → App Support → bundle.
    public static func assetsDirectory() -> URL? {
        #if DEBUG
        if let dir = ProcessInfo.processInfo.environment["JRI_KOKORO_DIR"] {
            return URL(fileURLWithPath: dir, isDirectory: true)
        }
        #endif
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        if let d = appSupport?.appendingPathComponent("Kokoro", isDirectory: true),
           FileManager.default.fileExists(atPath: d.path) { return d }
        // SwiftPM puts .copy resources in a nested "<Package>_<Target>.bundle"; App Playgrounds do
        // not generate `Bundle.module`, so resolve it by hand and fall through to the app bundle root.
        if let root = Bundle.main.resourceURL {
            let candidates = [
                root.appendingPathComponent("KokoroAssets", isDirectory: true),
                root.appendingPathComponent("JRIWired_AppModule.bundle/KokoroAssets", isDirectory: true),
            ]
            for c in candidates where FileManager.default.fileExists(atPath: c.path) { return c }
        }
        return Bundle.main.url(forResource: "Kokoro", withExtension: nil)
    }

    // MARK: - HnNSF linear weights (from runtime/hnsf_weights.json)

    struct HnsfWeights: Decodable { let linear_weights: [Float]; let linear_bias: Float }

    public static func linearWeights(in dir: URL) -> (weights: [Float], bias: Float)? {
        let url = dir.appendingPathComponent("runtime/hnsf_weights.json")
        guard let data = try? Data(contentsOf: url),
              let w = try? JSONDecoder().decode(HnsfWeights.self, from: data),
              w.linear_weights.count == 9 else { return nil }
        return (w.linear_weights, w.linear_bias)
    }

    // MARK: - Voice ref_s (kokoro.js/voices/<name>.bin = 510 × 256 Float32, indexed by token count)

    /// Load the style vector for a voice at a given token length. Kokoro packs one 256-dim vector
    /// per token-length row (0…509); the row for the utterance's token count is the ref_s.
    public static func refS(voice: String, tokenCount: Int, in dir: URL) -> [Float]? {
        let url = dir.appendingPathComponent("kokoro.js/voices/\(voice).bin")
        guard let data = try? Data(contentsOf: url) else { return nil }
        let dim = 256
        let row = max(0, min(tokenCount, data.count / (4 * dim) - 1))
        let start = row * dim * 4
        guard start + dim * 4 <= data.count else { return nil }
        return data.withUnsafeBytes { raw -> [Float] in
            let base = raw.baseAddress!.advanced(by: start)
            return Array(UnsafeBufferPointer(start: base.assumingMemoryBound(to: Float.self), count: dim))
        }
    }

    // MARK: - Acoustic self-test (runtime/kokoro_selftest.json — known-good precomputed input)

    /// A precomputed, Misaki-tokenized utterance ("The quick brown fox…", af_heart). Renders on
    /// device INDEPENDENT of G2P — so the first device run proves the vocoder wiring is correct
    /// before arbitrary-text G2P (wiring 5/6) is trusted.
    public struct SelfTest: Decodable {
        public let text: String
        public let voice: String
        public let input_ids: [Int32]
        public let attention_mask: [Int32]
        public let ref_s: [Float]
        public let speed: Float
    }

    public static func selfTest(in dir: URL) -> SelfTest? {
        let url = dir.appendingPathComponent("runtime/kokoro_selftest.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SelfTest.self, from: data)
    }
}
