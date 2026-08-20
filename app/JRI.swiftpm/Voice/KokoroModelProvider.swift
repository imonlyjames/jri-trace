//
//  KokoroModelProvider.swift
//  JRI · App · Voice
//
//  Kokoro wiring 2/6 — the concrete `KokoroModelProvider` for JRI. Faithful to mattmireles'
//  BundleModelCache, but loads the `.mlpackage` weights from a configurable DIRECTORY (Background
//  Assets destination) rather than the app bundle — the ~180MB weights are delivered assets, never
//  bundled source. Each model is `MLModel(contentsOf: MLModel.compileModel(at:))`, ANE-first
//  (`.cpuAndNeuralEngine`) per the doc's §2.2 requirement. Lazily cached per bucket.
//
//  Model file names (mattmireles export): kokoro_duration_t{32,64,128,256,320,384,512}.mlpackage,
//  kokoro_f0ntrain_t{frames}.mlpackage, kokoro_decoder_pre_{sec}s.mlpackage,
//  kokoro_decoder_har_post_{sec}s.mlpackage.
//

import Foundation
#if canImport(CoreML)
import CoreML

public final class JRKokoroModelProvider: KokoroModelProvider {

    /// Duration-model bucket sizes present in the mattmireles export.
    static let durationSizes = [32, 64, 128, 256, 320, 384, 512]

    private let modelsDir: URL
    private let config: MLModelConfiguration
    private var compiledCache: [String: URL] = [:]     // package name → compiled .mlmodelc URL
    private var modelCache: [String: MLModel] = [:]
    private let choices: [DurationModelChoice]

    public init(modelsDirectory: URL) {
        self.modelsDir = modelsDirectory
        let c = MLModelConfiguration()
        // NOTE (2026-07-12 device bring-up): `.cpuAndNeuralEngine` HANGS these models on device
        // (synth starts, never returns — confirmed in device logs). `.cpuOnly` completes reliably
        // but slowly (~11s per line, device-measured). `.cpuAndGPU` measured 0.8–0.9s per line
        // steady-state on the iPhone 17 Pro (device logs 2026-07-12, 19:50) after a one-time
        // per-model GPU compile (~25–38s, absorbed by the launch warm batch) — so GPU is the
        // shipped default. Override with JRI_KOKORO_CU: "cpu" | "gpu" | "ane".
        let cu = ProcessInfo.processInfo.environment["JRI_KOKORO_CU"]
        c.computeUnits = cu == "ane" ? .cpuAndNeuralEngine : (cu == "cpu" ? .cpuOnly : .cpuAndGPU)
        self.config = c
        self.choices = Self.durationSizes.map { n in
            DurationModelChoice(
                cacheKey: "padded_t\(n)",
                tokenLength: n,
                packageURL: modelsDirectory.appendingPathComponent("kokoro_duration_t\(n).mlpackage"),
                requiresAttentionMask: true,
                allowsPadding: true)
        }
    }

    /// Are the essential model files present on disk? (availability gate — no models ⇒ the engine
    /// stays unavailable and JRI falls back to the system voice; nothing pretends.)
    public func modelsPresent() -> Bool {
        let fm = FileManager.default
        let essentials = ["kokoro_duration_t128.mlpackage",
                          "kokoro_f0ntrain_t120.mlpackage",
                          "kokoro_decoder_pre_3s.mlpackage",
                          "kokoro_decoder_har_post_3s.mlpackage"]
        return essentials.allSatisfy { fm.fileExists(atPath: modelsDir.appendingPathComponent($0).path) }
    }

    // MARK: KokoroModelProvider

    public func durationModelChoices() -> [DurationModelChoice] { choices }

    public func availableBucketSeconds() -> [Int] { [3, 7, 10, 15, 30] }

    public func durationModel(choice: DurationModelChoice) throws -> MLModel {
        try model(named: "kokoro_duration_t\(choice.tokenLength)", packageURL: choice.packageURL)
    }

    public func f0ntrainModel(tFrames: Int) throws -> MLModel {
        try model(named: "kokoro_f0ntrain_t\(tFrames)")
    }

    public func decoderPreModel(bucketSec: Int) throws -> MLModel {
        try model(named: "kokoro_decoder_pre_\(bucketSec)s")
    }

    public func generatorModel(bucketSec: Int) throws -> MLModel {
        try model(named: "kokoro_decoder_har_post_\(bucketSec)s")
    }

    // MARK: loading

    private func model(named name: String, packageURL: URL? = nil) throws -> MLModel {
        if let m = modelCache[name] { return m }
        let pkg = packageURL ?? modelsDir.appendingPathComponent("\(name).mlpackage")
        // Compile once (cached) — first compile is hundreds of ms per model; reuse thereafter.
        let compiled: URL
        if let c = compiledCache[name] { compiled = c }
        else { compiled = try MLModel.compileModel(at: pkg); compiledCache[name] = compiled }
        let m = try MLModel(contentsOf: compiled, configuration: config)
        modelCache[name] = m
        return m
    }
}
#endif
