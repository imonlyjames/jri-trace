import Foundation
#if canImport(AVFoundation)
import AVFoundation
#endif

// LOGIC: the voice seam, carried from the donor verbatim (JRVoiceEngine.swift / SpeechService.swift).
// These two types are the ONLY things the vendored Kokoro engine needs from the app — the protocol it
// implements and the prosody shape it renders. Everything else in Voice/ is self-contained.

/// The pluggable word renderer. Payload selection lives in the app; this speaks text.
public protocol JRVoiceEngine: AnyObject {
    var available: Bool { get }
    var isSpeaking: Bool { get }
    func speak(_ text: String, prosody: ProsodySpec, preDelay: Double)
    func stop()
}

/// The prosody: per-tier speech shaping — the audible color. Values carried from the donor: the
/// provenance TIERS are audible (systemChecked confident, inferred slower/lower — the hedge is heard
/// mid-sentence), which is §11 carried into sound.
public struct ProsodySpec: Equatable, Sendable {
    public let rate: Float
    public let pitchMultiplier: Float
    public let preUtteranceDelay: Double

    public init(rate: Float, pitchMultiplier: Float, preUtteranceDelay: Double) {
        self.rate = rate
        self.pitchMultiplier = pitchMultiplier
        self.preUtteranceDelay = preUtteranceDelay
    }

    public static let systemChecked = ProsodySpec(rate: 0.50, pitchMultiplier: 1.0, preUtteranceDelay: 0.15)
    public static let inferred = ProsodySpec(rate: 0.44, pitchMultiplier: 0.90, preUtteranceDelay: 0.20)
    public static let driverAttested = ProsodySpec(rate: 0.44, pitchMultiplier: 0.94, preUtteranceDelay: 0.20)
}

/// The fallback system voice, carried from the donor: best installed voice, premium > enhanced >
/// default, re-evaluated on every access so a voice downloaded after launch is picked up.
/// BRAND cut (Cadence): now an NSObject + AVSpeechSynthesizerDelegate — before this, NOTHING observed
/// an utterance finishing, so `isSpeaking` stayed true forever after the first sentence (a real
/// pre-existing lie the mark's speaking state would have exposed: a centre line revolving all day).
public final class SystemVoiceEngine: NSObject, JRVoiceEngine {
    public var available: Bool { true }
    public private(set) var isSpeaking = false

    #if canImport(AVFoundation)
    private let synthesizer = AVSpeechSynthesizer()
    private static var bestVoice: AVSpeechSynthesisVoice? {
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        if #available(iOS 16.0, macOS 13.0, *),
           let premium = english.first(where: { $0.quality == .premium }) { return premium }
        if let enhanced = english.first(where: { $0.quality == .enhanced }) { return enhanced }
        return AVSpeechSynthesisVoice(language: "en-US")
    }
    #endif

    public override init() {
        super.init()
        #if canImport(AVFoundation)
        synthesizer.delegate = self
        #endif
    }

    public func speak(_ text: String, prosody: ProsodySpec, preDelay: Double) {
        #if canImport(AVFoundation)
        let u = AVSpeechUtterance(string: text)
        u.rate = prosody.rate
        u.pitchMultiplier = prosody.pitchMultiplier
        u.preUtteranceDelay = preDelay
        u.voice = Self.bestVoice
        isSpeaking = true
        synthesizer.speak(u)
        #endif
    }

    public func stop() {
        #if canImport(AVFoundation)
        synthesizer.stopSpeaking(at: .immediate)
        #endif
        isSpeaking = false
    }
}

#if canImport(AVFoundation)
extension SystemVoiceEngine: AVSpeechSynthesizerDelegate {
    public func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
    public func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        isSpeaking = false
    }
}
#endif

// MARK: - J.R.'s mouth for the wired app

/// The one place the wired app speaks from. Kokoro when its weights are present, the best system
/// voice otherwise — J.R. never goes silent and never pretends (a missing asset is a fallback, not a
/// fake). LOGIC: same selection order as the donor's SpeechService.
public final class JRVoice: ObservableObject {
    public static let shared = JRVoice()

    /// V1 (RULING-20260819T1720-VOIC) · THE AUDIO SESSION. Before this, the app configured NO session
    /// for playback — the only setCategory in the package was the wake word's `.playAndRecord` — so
    /// J.R. was MUTE on a phone with the ringer off, and fought the driver's podcast instead of
    /// ducking it. (A stale comment in KokoroVoiceEngine claimed a donor-app `SpeechService` had
    /// already configured this; there is no such file here, and that comment was actively telling the
    /// next reader not to add the missing thing.)
    ///
    /// Apple's published configuration for navigation voice prompts: category `.playback` (the one
    /// the Ring/Silent switch does NOT silence), mode `.voicePrompt`,
    /// options `.interruptSpokenAudioAndMixWithOthers` (PAUSE a podcast/audiobook — what a driver
    /// actually listens to for ten hours) and `.duckOthers` (lower music rather than stop it).
    ///
    /// RELATIONSHIP TO THE MIC, made deliberate rather than whichever-ran-last: the wake word owns
    /// `.playAndRecord`. Speaking re-asserts this playback configuration each time it starts, so a
    /// wake-word session that ran earlier cannot leave J.R. talking into the wrong category.
    private func activatePlaybackSession() {
        #if canImport(AVFoundation) && !os(macOS)
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .voicePrompt,
                                    options: [.interruptSpokenAudioAndMixWithOthers, .duckOthers])
            try session.setActive(true)
        } catch {
            // The voice still tries — a session failure must never be the reason the driver hears
            // nothing without it being visible.
            JRFlightRecorder.log("voice.session.fail", error.localizedDescription)
        }
        #endif
    }

    /// Hand the audio system back when J.R. stops, so ducked music comes back up promptly.
    private func releaseSession() {
        #if canImport(AVFoundation) && !os(macOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        #endif
    }

    private let engine: JRVoiceEngine
    /// Which renderer is live — surfaced so "which voice am I hearing" is answerable on sight.
    public let engineName: String

    private init() {
        let kokoro = KokoroVoiceEngine()
        if kokoro.available {
            engine = kokoro
            engineName = "kokoro"
        } else {
            engine = SystemVoiceEngine()
            engineName = "system"
        }
        JRFlightRecorder.log("voice.engine", engineName)
    }

    public var isSpeaking: Bool { engine.isSpeaking }

    /// BRAND (Cadence, kit 05): the LIVE speaking signal the mark's centre line binds to — its ONLY
    /// motion means "I am talking to you right now," so this must go true when the voice starts and
    /// false when the sentence ends, never lingering. Published; observed while true (the engines
    /// flip their own `isSpeaking` off — the system engine via its new delegate, Kokoro on drain).
    @Published public private(set) var speaking = false
    private var speakWatch: Task<Void, Never>?

    /// Speak one narration line. The LINE is the caller's responsibility and must already be
    /// doctrine-clean (the narration spec's laws are enforced upstream by the guards).
    public func say(_ text: String) {
        let spoken = JRSpeechText.spoken(text)
        JRFlightRecorder.log("voice.say", "[\(engineName)] \(text)")
        activatePlaybackSession()      // V1 · every utterance owns its session
        engine.stop()
        engine.speak(spoken, prosody: .systemChecked, preDelay: 0.05)
        speaking = true
        speakWatch?.cancel()
        speakWatch = Task { @MainActor [weak self] in
            while let self, self.engine.isSpeaking, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 150_000_000)
            }
            if !Task.isCancelled { self?.speaking = false; self?.releaseSession() }
        }
    }

    /// Pre-render the app's known lines at launch so the first real utterance is instant instead of
    /// paying model-compile + synthesis in front of the driver (James timed it in minutes).
    public func warm(_ lines: [String]) {
        guard let kokoro = engine as? KokoroVoiceEngine else { return }
        JRFlightRecorder.log("voice.warm.start", "\(lines.count) lines")
        kokoro.warm(texts: lines.map { JRSpeechText.spoken($0) })
    }

    public func stop() {
        if engine.isSpeaking { JRFlightRecorder.log("voice.stop", "interrupted") }
        engine.stop()
        speakWatch?.cancel()
        speaking = false
    }
}


// MARK: - What the mouth says vs what the screen shows

/// LOGIC: the screen shows NUMERALS (plain-language law: numbers as numerals); the MOUTH gets words,
/// because a grapheme-to-phoneme model reads "9:38" as a token soup — James: "she can't pronounce her
/// words right." One pass, mechanical, no cleverness: clock times and decimals become speakable words;
/// everything else passes through untouched.
public enum JRSpeechText {
    public static func spoken(_ text: String) -> String {
        var out = text
        // Ranges read as speech: "10:00a–9:00p" → "… to …"
        out = out.replacingOccurrences(of: "–", with: " to ").replacingOccurrences(of: "—", with: " to ")
        // Clock times with the app's compact meridiem: 9:32a → "nine thirty-two A M"
        if let re = try? NSRegularExpression(pattern: #"(\d{1,2}):(\d{2})([ap])(?![A-Za-z])"#) {
            let ns = out as NSString
            var result = ""; var last = 0
            for m in re.matches(in: out, range: NSRange(location: 0, length: ns.length)) {
                result += ns.substring(with: NSRange(location: last, length: m.range.location - last))
                let h = Int(ns.substring(with: m.range(at: 1))) ?? 0
                let mm = Int(ns.substring(with: m.range(at: 2))) ?? 0
                let ap = ns.substring(with: m.range(at: 3)) == "a" ? "A M" : "P M"
                result += clockWords(hour: h, minute: mm) + " " + ap
                last = m.range.location + m.range.length
            }
            result += ns.substring(from: last)
            out = result
        }
        // Bare clock times: 9:38 → "nine thirty-eight"
        if let re = try? NSRegularExpression(pattern: #"(\d{1,2}):(\d{2})"#) {
            let ns = out as NSString
            var result = ""
            var last = 0
            for m in re.matches(in: out, range: NSRange(location: 0, length: ns.length)) {
                result += ns.substring(with: NSRange(location: last, length: m.range.location - last))
                let h = Int(ns.substring(with: m.range(at: 1))) ?? 0
                let mm = Int(ns.substring(with: m.range(at: 2))) ?? 0
                result += clockWords(hour: h, minute: mm)
                last = m.range.location + m.range.length
            }
            result += ns.substring(from: last)
            out = result
        }
        // Decimals: 12.4 → "twelve point four"
        if let re = try? NSRegularExpression(pattern: #"(\d+)\.(\d+)"#) {
            let ns = out as NSString
            var result = ""
            var last = 0
            for m in re.matches(in: out, range: NSRange(location: 0, length: ns.length)) {
                result += ns.substring(with: NSRange(location: last, length: m.range.location - last))
                let whole = Int(ns.substring(with: m.range(at: 1))) ?? 0
                let frac = ns.substring(with: m.range(at: 2))
                result += numberWords(whole) + " point " + frac.map { digitWord($0) }.joined(separator: " ")
                last = m.range.location + m.range.length
            }
            result += ns.substring(from: last)
            out = result
        }
        return out
    }

    static func clockWords(hour: Int, minute: Int) -> String {
        let h = numberWords(hour)
        if minute == 0 { return h + " o'clock" }
        if minute < 10 { return h + " oh " + numberWords(minute) }
        return h + " " + numberWords(minute)
    }

    static func numberWords(_ n: Int) -> String {
        let ones = ["zero","one","two","three","four","five","six","seven","eight","nine","ten",
                    "eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen",
                    "eighteen","nineteen"]
        let tens = ["","","twenty","thirty","forty","fifty","sixty","seventy","eighty","ninety"]
        if n < 20 { return ones[n] }
        if n < 100 {
            let t = tens[n / 10]
            return n % 10 == 0 ? t : t + "-" + ones[n % 10]
        }
        return "\(n)"   // the app speaks no number this large today; pass through rather than garble
    }

    static func digitWord(_ c: Character) -> String {
        let ones = ["zero","one","two","three","four","five","six","seven","eight","nine"]
        if let d = c.wholeNumberValue, d >= 0, d <= 9 { return ones[d] }
        return String(c)
    }
}


/// The fixture narration script — ONE list, read by the drive screen and pre-warmed at launch, so a
/// line can never exist that wasn't rendered ahead of time. Doctrine-clean under the narration spec.
public enum JRScript {
    /// VOIC V3 CLOSED, via ORDER-MIND §7. This list USED to be four fixture sentences — "Next stop
    /// Harbor Freight #241. Arrive 9:32a. 12.4 mi out." — invented guidance of exactly the family
    /// BRIEF-PRES F1 removed from the screen. The app spent every launch pre-rendering fiction, and
    /// the cache built to make real lines instant was full of lines that must never be spoken.
    ///
    /// It is now the REFLEX WARM SET: the fixed PHRASE FRAGMENTS the deterministic templates are
    /// built from (JRMoment.reflex). Warming these buys what the cache was built to buy — the parts
    /// that never change are ready before the driver needs them — while every number, name and time
    /// arrives at speak-time from real state and is never pre-rendered as a claim about the road.
    /// Nothing in this list is a sentence a driver could act on; they are the connective tissue.
    public static let lines = [
        "stops.",
        "driving.",
        "Done by",
        "Running",
        "behind.",
        "Arrived",
    ]
}
