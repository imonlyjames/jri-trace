import Foundation
#if canImport(Speech)
import Speech
import AVFoundation
#endif

// LOGIC: THE WAKE WORD — 2026-08-13, from James's first hardware walk of the voice:
// "You're gonna need a wake word. I can't keep reaching out and tapping it... is the tap to listen,
// or is the tap for it to start talking back to me?"
//
// He is right twice over. A driver's hands are on the wheel — reaching for a tap target is the
// interaction this app exists to eliminate. And the three-state tap walk made the finger carry state
// a voice interface should carry itself.
//
// So: while the drive screen is up, the mic listens ON-DEVICE for "Hey J.R." and J.R. answers with
// the current status line. The tap survives as the manual override — one tap talks, tap again stops.
// Two controls, zero ambiguity, and neither is required while driving.
//
// Honesty rules this obeys:
//  • ON-DEVICE ONLY (`requiresOnDeviceRecognition = true`) — the cab's audio never leaves the phone.
//    If on-device recognition is unavailable, the wake word is OFF and says so; it never silently
//    falls back to a server (§11: no capability theater, no hidden network).
//  • Foreground only — listening runs while the drive screen is visible, never in the background.
//  • A misfire costs one spoken status line, never an action (§12: the voice cannot mutate anything).
public final class JRWakeWord: NSObject, ObservableObject {

    /// True while the mic is genuinely armed and recognizing. The orb's "listening" state renders
    /// from THIS, so the screen never claims an ear it doesn't have.
    @Published public private(set) var armed = false
    /// Non-nil when the wake word cannot run (denied mic, no on-device model). The UI says why.
    @Published public private(set) var unavailableReason: String?

    private var onWake: () -> Void = {}
    private var firedForThisUtterance = false
    /// Generation token — every arm/disarm bumps it, and every async callback checks it. A stale
    /// timer must never fire against a live ear (the -30 solve-token pattern; proven necessary here
    /// by the flight recording of 2026-08-13: a re-arm scheduled before a screen exit survived it,
    /// double-armed the engine, and wedged it into a 2Hz fail-restart loop that ate the CPU).
    private var generation = 0
    /// Consecutive instant failures. Restarting forever is a space heater; after 5 the ear gives up
    /// and SAYS SO.
    private var rapidFailures = 0
    private var lastStartAt = Date.distantPast

    #if canImport(Speech)
    private let audioEngine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    #endif

    /// THE WAKE WORD IS "J-R-I" — James, 2026-08-13, on the first hardware walk: three spoken
    /// letters, the same cadence as "hey Alexa," and it is the brand. Three distinct phonemes beat
    /// bare "J.R.", which "junior" and half the world's initials could trip.
    /// The shapes the recognizer actually returns for "J R I":
    static func isWake(_ transcript: String) -> Bool {
        let folded = transcript.lowercased()
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "-", with: "")
        let squashed = folded.replacingOccurrences(of: " ", with: "")
        // ANYWHERE in the utterance, not only at the end — the flight recording proved suffix-only
        // goes deaf the moment the driver keeps talking past the word ("JRI. Nothing happens...").
        // One fire per session (firedForThisUtterance) keeps a match from repeating, and a misfire
        // costs one spoken status line, never an action.
        return squashed.contains("jri") || squashed.contains("jayareye") || squashed.contains("jayari")
    }

    public func arm(onWake: @escaping () -> Void) {
        self.onWake = onWake
        guard !armed else { return }        // idempotent: a second arm on a live ear is the wedge
        generation += 1
        // FIXED (Builder, 2026-08-17 — the second defect traced this session): rapidFailures never
        // reset here, so a bad run on a PRIOR screen visit (e.g. the sim's permanently-degenerate
        // input route) silently carried its failure count into every future visit — one arm,
        // immediate "gave up after 5 rapid failures," for the rest of the process's life. A fresh
        // arm() is a fresh attempt and earns a fresh budget.
        rapidFailures = 0
        let gen = generation
        #if canImport(Speech)
        SFSpeechRecognizer.requestAuthorization { [weak self] auth in
            DispatchQueue.main.async {
                guard let self, gen == self.generation else { return }
                guard auth == .authorized else {
                    self.unavailableReason = "Speech permission is off — wake word disabled. The tap still works."; JRFlightRecorder.log("wake.unavailable", "speech-permission-denied")
                    return
                }
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard gen == self.generation else { return }
                        guard granted else {
                            self.unavailableReason = "Mic permission is off — wake word disabled. The tap still works."; JRFlightRecorder.log("wake.unavailable", "mic-permission-denied")
                            return
                        }
                        self.startListening(gen: gen)
                    }
                }
            }
        }
        #else
        unavailableReason = "No speech recognition on this platform."
        #endif
    }

    public func disarm() {
        generation += 1                     // invalidates every pending callback and restart
        #if canImport(Speech)
        task?.cancel(); task = nil
        request?.endAudio(); request = nil
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        #endif
        if armed { JRFlightRecorder.log("wake.disarmed") }
        armed = false
    }

    #if canImport(Speech)
    private func startListening(gen: Int) {
        guard gen == generation else { return }
        guard let recognizer, recognizer.isAvailable else {
            unavailableReason = "Speech recognition is unavailable right now. The tap still works."; JRFlightRecorder.log("wake.unavailable", "recognizer-unavailable")
            return
        }
        guard recognizer.supportsOnDeviceRecognition else {
            // Never fall back to the server for cab audio — off, and honest about why.
            unavailableReason = "On-device recognition isn't available on this phone — wake word off. The tap still works."; JRFlightRecorder.log("wake.unavailable", "no-on-device-model")
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default,
                                    options: [.defaultToSpeaker, .allowBluetooth, .duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.requiresOnDeviceRecognition = true
            req.shouldReportPartialResults = true
            request = req

            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            // FIXED (Builder, 2026-08-17 — closes the crash traced this session, JRWakeWord.swift:139
            // in the original numbering): `installTap` with no usable input route returns a degenerate
            // format (0 Hz / 0 channels) and THROWS AN OBJECTIVE-C NSEXCEPTION for it — not a Swift
            // error, so the `do/catch` around this block never catches it and the process aborts.
            // Validated three crash reports this session: the fatal frame was always this exact call,
            // always with no `wake.armed` logged before it (proving the throw happens INSIDE
            // installTap, before the line that would log success). Guard the format first; an invalid
            // route now degrades to the same honest "unavailable" state every other failure path here
            // already uses, instead of crashing the app.
            guard format.sampleRate > 0, format.channelCount > 0 else {
                unavailableReason = "No usable microphone input right now — wake word off. The tap still works."
                JRFlightRecorder.log("wake.unavailable", "degenerate-input-format")
                return
            }
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.request?.append(buffer)
            }
            audioEngine.prepare()
            try audioEngine.start()
            firedForThisUtterance = false
            lastStartAt = Date()

            task = recognizer.recognitionTask(with: req) { [weak self] result, error in
                guard let self, gen == self.generation else { return }
                if let text = result?.bestTranscription.formattedString,
                   Self.isWake(text), !self.firedForThisUtterance {
                    self.firedForThisUtterance = true
                    self.rapidFailures = 0
                    JRFlightRecorder.log("wake.heard", text)
                    DispatchQueue.main.async {
                        self.disarm()      // free the mic before the mouth opens
                        self.onWake()
                    }
                    return
                }
                // Recognizer sessions end on their own (~1 min) or on error. Re-arm with BACKOFF —
                // and count instant deaths: a session that dies in under 2s is failing, not ending.
                if error != nil || (result?.isFinal ?? false) {
                    DispatchQueue.main.async {
                        guard gen == self.generation, self.armed else { return }
                        let lived = Date().timeIntervalSince(self.lastStartAt)
                        if lived < 2 { self.rapidFailures += 1 } else { self.rapidFailures = 0 }
                        self.disarm()
                        guard self.rapidFailures < 5 else {
                            self.unavailableReason = "The mic keeps failing — wake word is off. The tap still works."
                            JRFlightRecorder.log("wake.unavailable", "gave up after 5 rapid failures")
                            return
                        }
                        let newGen = self.generation + 1
                        self.generation = newGen
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                            guard newGen == self.generation else { return }
                            self.startListening(gen: newGen)
                        }
                    }
                }
            }
            armed = true
            unavailableReason = nil
            JRFlightRecorder.log("wake.armed", "on-device, en-US")
        } catch {
            unavailableReason = "Mic didn't start — wake word off. The tap still works."
            armed = false
            JRFlightRecorder.log("wake.unavailable", "audio-engine: \(error.localizedDescription)")
        }
    }
    #endif
}
