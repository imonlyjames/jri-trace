//
//  KokoroVoiceEngine.swift
//  JRI · App · Voice
//
//  The JRVoiceEngine that renders through the vendored Kokoro CoreML pipeline. Slots into the SAME
//  seam as SystemVoiceEngine/NeuralVoiceEngine, so SpeechService/AudioArbiter are untouched — every
//  REAL trigger in the app (route-entry status, coverage gap, GPS lost/back, hazards, trust
//  advisories) already flows here. Availability-gated → system-voice fallback when assets absent.
//  Selected with `JRI_VOICE=kokoro`.
//
//  LATENCY — the clip cache. CPU synth is ~5-11s, which would make live triggers feel broken. So:
//    • speak(text): cache HIT → plays INSTANTLY; MISS → synth in background, play, then cache.
//    • warm(texts): pre-render the app's fixed lines at launch so the first time you hear them in
//      the real flow they're already waiting. Cache persists to disk, so it survives relaunch.
//  This is what makes J.R. feel like she's IN the app, not a button that lags.
//
//  Text → phonemes → ids is the deterministic G2P (KokoroG2P). `JRI_KOKORO_SELFTEST=1` forces the
//  acoustic self-test (vocoder isolation).
//

import Foundation
#if canImport(CoreML)
import CoreML
#endif
#if canImport(AVFoundation)
import AVFoundation
#endif

public final class KokoroVoiceEngine: JRVoiceEngine {

    public private(set) var isSpeaking = false

    #if canImport(CoreML)
    private let provider: JRKokoroModelProvider?
    private let dir: URL?
    private let linear: (weights: [Float], bias: Float)?
    private let g2p: KokoroG2P?
    private let voiceName = "af_heart"
    private let clipsDir: URL?
    private var memCache: [String: [Float]] = [:]     // text hash → PCM
    private let sampleRate = 24_000.0
    #endif
    private let queue = DispatchQueue(label: "jri.kokoro.synth", qos: .userInitiated)
    private let warmQueue = DispatchQueue(label: "jri.kokoro.warm", qos: .utility)
    private let synthLock = NSLock()          // one CoreML synth at a time; a live trigger grabs it
    private var generation = 0                 // rapid triggers: only the latest utterance plays
    #if canImport(AVFoundation)
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    #endif

    public convenience init() {
        self.init(assetsDirectory: KokoroVoiceAssets.assetsDirectory())
    }

    /// Injectable for tests: a temp dir (no models) still gets a working clip cache, so the
    /// hit/miss/persist behavior is testable on the host. Production resolves the real assets dir
    /// through the convenience init above.
    internal init(assetsDirectory: URL?) {
        #if canImport(CoreML)
        if let d = assetsDirectory {
            let p = JRKokoroModelProvider(modelsDirectory: d.appendingPathComponent("mattmireles/coreml"))
            self.dir = d
            self.provider = p.modelsPresent() ? p : nil
            self.linear = KokoroVoiceAssets.linearWeights(in: d.appendingPathComponent("mattmireles"))
            self.g2p = KokoroG2P(runtimeDir: d.appendingPathComponent("mattmireles/runtime"))
            // LOGIC: DEVICE FIX (2026-08-13) — the assets dir is the app BUNDLE on a phone, and a
            // bundle is read-only: every cache write failed silently, so every line paid the full
            // synthesis price on every launch. James felt it as minutes of latency. Clips now live in
            // Application Support, which exists to be written.
            let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? d
            let clips = support.appendingPathComponent("KokoroClips", isDirectory: true)
            try? FileManager.default.createDirectory(at: clips, withIntermediateDirectories: true)
            self.clipsDir = clips
        } else { self.dir = nil; self.provider = nil; self.linear = nil; self.g2p = nil; self.clipsDir = nil }
        #endif
    }

    public var available: Bool {
        #if canImport(CoreML)
        guard let dir, provider != nil, linear != nil else { return false }
        let m = dir.appendingPathComponent("mattmireles")
        return g2p != nil || KokoroVoiceAssets.selfTest(in: m) != nil
        #else
        return false
        #endif
    }

    // MARK: - Speak

    public func speak(_ text: String, prosody: ProsodySpec, preDelay: Double) {
        #if canImport(CoreML) && canImport(AVFoundation)
        let key = Self.hash(text)
        // Cache HIT → play instantly (the whole point of pre-warm).
        if let pcm = cachedPCM(key: key) {
            isSpeaking = true
            play(pcm, sampleRate: sampleRate)
            return
        }
        guard provider != nil, linear != nil else { return }
        isSpeaking = true
        generation += 1
        let gen = generation
        queue.async { [weak self] in
            guard let self else { return }
            // Grab the synth lock so a live trigger runs next, even if pre-warm is mid-batch.
            self.synthLock.lock(); defer { self.synthLock.unlock() }
            guard gen == self.generation else { return }            // superseded by a newer trigger
            guard let pcm = self.synthesize(text: text, speed: Float(prosody.rate)) else {
                DispatchQueue.main.async { if gen == self.generation { self.isSpeaking = false } }; return
            }
            self.storePCM(pcm, key: key)
            DispatchQueue.main.async {
                guard gen == self.generation else { return }        // a newer utterance won — drop this
                self.play(pcm, sampleRate: self.sampleRate)
            }
        }
        #endif
    }

    /// Pre-render + cache a set of fixed lines in the background (no playback). Called at launch so
    /// the app's real utterances are instant the first time they fire.
    public func warm(texts: [String]) {
        #if canImport(CoreML)
        guard provider != nil, linear != nil else { return }
        // Utility queue: pre-warm is background, and each item takes the synth lock individually so a
        // real drive trigger only ever waits for ONE in-flight synth, never the whole batch.
        warmQueue.async { [weak self] in
            guard let self else { return }
            var cached = 0
            for t in texts {
                let key = Self.hash(t)
                if self.cachedPCM(key: key) != nil { cached += 1; continue }
                self.synthLock.lock()
                if self.cachedPCM(key: key) == nil, let pcm = self.synthesize(text: t, speed: 0.5) {
                    self.storePCM(pcm, key: key)
                }
                self.synthLock.unlock()
                if self.cachedPCM(key: key) != nil { cached += 1 }
            }
            // Honest count — a synth that failed (missing voice file / model bucket) is NOT cached,
            // and saying so is how a dead voice gets noticed in the console instead of masked.
            NSLog("[KOKORO] warm: \(cached)/\(texts.count) lines cached")
        }
        #endif
    }

    public func stop() {
        generation += 1        // cancels any in-flight/pending synth from a prior trigger
        #if canImport(AVFoundation)
        player?.stop()
        #endif
        isSpeaking = false
    }

    // MARK: - Synthesis (background)

    #if canImport(CoreML)
    /// text → ids → CoreML pipeline → 24kHz PCM. Blocking; call on `queue`.
    /// Audition/render entry — synthesize `text` in an explicit `voice`, PCM out, NO playback/cache.
    /// Used only by the voice-picker render harness; production speak() uses the frozen jr_default voice.
    #if canImport(CoreML)
    public func renderPCM(text: String, voice: String, speed: Float = 0.5) -> [Float]? {
        synthesize(text: text, speed: speed, voice: voice)
    }
    #endif

    private func synthesize(text: String, speed: Float, voice: String? = nil) -> [Float]? {
        guard let dir, let provider, let linear else { return nil }
        let mattDir = dir.appendingPathComponent("mattmireles")
        let useVoice = voice ?? voiceName
        let ids: [Int32], mask: [Int32], refS: [Float]
        let forceSelfTest = ProcessInfo.processInfo.environment["JRI_KOKORO_SELFTEST"] == "1"
        if !forceSelfTest, let g2p, let tok = g2p.tokens(for: text) {
            let realTokens = tok.mask.reduce(0) { $0 + Int($1) }
            guard let rs = KokoroVoiceAssets.refS(voice: useVoice, tokenCount: realTokens, in: mattDir) else {
                // A missing voice .bin means NOTHING arbitrary can speak — say so instead of going silent
                // (2026-07-12: a lean asset push dropped af_heart.bin and the voice died unnoticed).
                NSLog("[KOKORO] synth FAILED: voice ref '\(useVoice)' missing/unreadable for \(realTokens) tokens")
                return nil
            }
            ids = tok.ids; mask = tok.mask; refS = rs
        } else if let st = KokoroVoiceAssets.selfTest(in: mattDir) {
            ids = st.input_ids; mask = st.attention_mask; refS = st.ref_s
        } else {
            NSLog("[KOKORO] synth FAILED: no G2P tokens and no self-test payload — cannot synthesize")
            return nil
        }

        let t0 = Date()
        var dump: TensorDumpWriter? = nil
        do {
            let r = try executeKokoroSynthesis(
                request: KokoroSynthesisRequest(inputIds: ids, attentionMask: mask, refS: refS,
                                                speed: max(0.7, min(speed * 2.0, 1.3))),
                modelProvider: provider, linearWeights: linear.weights, linearBias: linear.bias,
                tensorDump: &dump)
            NSLog("[KOKORO] synth '\(text.prefix(32))' → \(r.audio.count) samples in \(String(format: "%.1f", Date().timeIntervalSince(t0)))s")
            return r.audio
        } catch { NSLog("[KOKORO] synth ERROR: \(error)"); return nil }
    }

    // MARK: - Clip cache (memory + disk) — internal, not private, so tests can pin hit/miss/persist.

    internal func cachedPCM(key: String) -> [Float]? {
        if let m = memCache[key] { return m }
        guard let url = clipsDir?.appendingPathComponent("\(key).pcm"),
              let data = try? Data(contentsOf: url), !data.isEmpty else { return nil }
        let pcm = data.withUnsafeBytes { raw -> [Float] in
            Array(UnsafeBufferPointer(start: raw.baseAddress!.assumingMemoryBound(to: Float.self),
                                      count: data.count / MemoryLayout<Float>.size))
        }
        memCache[key] = pcm
        return pcm
    }

    internal func storePCM(_ pcm: [Float], key: String) {
        memCache[key] = pcm
        guard let url = clipsDir?.appendingPathComponent("\(key).pcm") else { return }
        pcm.withUnsafeBytes { try? Data($0).write(to: url, options: .atomic) }
    }

    /// Stable FNV-1a hash (process-independent — cache must survive relaunch).
    static func hash(_ s: String) -> String {
        var h: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return String(h, radix: 16)
    }
    #endif

    // MARK: - Playback (main thread)

    #if canImport(AVFoundation)
    private func play(_ samples: [Float], sampleRate: Double) {
        guard !samples.isEmpty,
              let fmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate,
                                     channels: 1, interleaved: false),
              let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(samples.count)),
              let ch = buf.floatChannelData else { isSpeaking = false; return }
        buf.frameLength = AVAudioFrameCount(samples.count)
        for i in samples.indices { ch[0][i] = samples[i] }
        // V1 · the session is configured by JRVoice.say() (see activatePlaybackSession) — .playback
        // + .voicePrompt + interruptSpokenAudio/duckOthers. This block previously claimed a donor-app
        // `SpeechService` had already done it; no such file exists here, so nothing was configuring
        // playback at all and a silenced phone heard nothing. Do not re-set the session here — but do
        // not read that as "it is handled somewhere else" either: it is handled in JRVoice, by name.
        let e = AVAudioEngine(); let p = AVAudioPlayerNode()
        e.attach(p); e.connect(p, to: e.mainMixerNode, format: fmt)
        do { try e.start() } catch { isSpeaking = false; return }
        engine = e; player = p
        p.scheduleBuffer(buf, at: nil, options: []) { [weak self] in
            DispatchQueue.main.async { self?.isSpeaking = false }
        }
        p.play()
    }
    #endif
}
