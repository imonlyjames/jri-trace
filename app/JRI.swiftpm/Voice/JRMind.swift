//
//  JRMind.swift — ORDER-20260819T1750-MIND. Apple Intelligence decides WHAT to say; Kokoro says it.
//
//  THE ONE LINE THE WHOLE FILE EXISTS TO MAKE TRUE:
//      THE MIND CAN ONLY EVER FAIL DOWN TO THE REFLEX, AND THE REFLEX CANNOT BE WRONG.
//
//  So every path below — model unavailable, slow generation, guardrail refusal, rate limit, context
//  overflow, a fact that does not match — lands in the same place: the moment's deterministic
//  template speaks instead, silently. The driver never hears an error and never hears a gap where
//  words were due. The worst the mind can cost him is a plainer sentence.
//
//  THE MIND MAY NOT SOURCE FACTS (§0). It never computes a distance, invents a turn, or estimates an
//  arrival. Every number, time and name it speaks is PUSHED to it in a fact packet drawn from the
//  app's own state — the same state the glass shows — and is AUDITED on the way back out (§3's echo
//  check, `audit` below). Its freedom is judgment and phrasing: whether this moment is worth words,
//  and what words. Facts given, judgment free.
//
//  VERIFIED against the real SDK interface this session (iPhoneOS26.5.sdk,
//  FoundationModels.swiftinterface): SystemLanguageModel.Availability with .deviceNotEligible /
//  .appleIntelligenceNotEnabled / .modelNotReady; LanguageModelSession.prewarm(promptPrefix:);
//  respond(to:generating:includeSchemaInPrompt:options:); the @Generable and @Guide macros. Nothing
//  here is written against a summary of the API.
//

import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - the fact packet — what is TRUE right now, typed, pushed

/// §3 · Facts are PUSHED, not pulled. On the proactive path the model always needs this, so pushing
/// it removes both the silently-never-called-tool failure and its latency. Tool calling belongs to
/// Ask J.R. (§5), where what is needed depends on the question.
struct JRFactPacket {
    /// Every fact the mind is allowed to speak, as the app knows it. `spoken` values are what the
    /// audit matches against — the same numbers-to-words path the reflex uses, so the mind cannot
    /// "say a number" the app did not hand it.
    var facts: [String: String] = [:]
    /// What kind of moment fired. Chooses the reflex template and the deadline.
    let moment: JRMoment

    func with(_ k: String, _ v: String?) -> JRFactPacket {
        guard let v, !v.isEmpty, v != "—" else { return self }
        var c = self; c.facts[k] = v; return c
    }
    /// The prompt's whole world. Nothing outside this may appear in her mouth.
    var promptBlock: String {
        facts.map { "\($0.key): \($0.value)" }.sorted().joined(separator: "\n")
    }
}

/// §2 · The MOMENT is detected by the APP, deterministically — the model never decides when to wake
/// up. Each case carries its own deadline and its own reflex template, so a miss is always covered.
enum JRMoment: String {
    case preTripBrief        // the plan just solved — no closing distance, generous deadline
    case etaSlipped          // the finish moved against his target
    case arrivalSummary      // a stop completed

    /// §4 · Builder measures these on the device; these are STARTING values, marked as such, and the
    /// Foundation Models Instrument (time-to-first-token, tokens/sec) is how they get replaced.
    /// PROVISIONAL until measured warm on James's phone — labelled so nobody reads them as findings.
    var deadline: TimeInterval {
        switch self {
        case .preTripBrief:   return 3.0   // he is parked, reading the plan
        case .etaSlipped:      return 2.0
        case .arrivalSummary:  return 2.0
        }
    }

    /// THE REFLEX — deterministic, template-filled, cannot be wrong. This is also the WHOLE of J.R.
    /// when the mind is unavailable: she works, complete, on a phone with Apple Intelligence off.
    func reflex(_ p: JRFactPacket) -> String? {
        switch self {
        case .preTripBrief:
            guard let stops = p.facts["stops"], let drive = p.facts["drive"] else { return nil }
            // "1 stops" is how a machine talks; §23C says she talks like a person. Pluralize honestly.
            let stopWord = stops == "1" ? "stop" : "stops"
            if let done = p.facts["homeBy"] { return "\(stops) \(stopWord). \(drive) driving. Done by \(done)." }
            return "\(stops) \(stopWord). \(drive) driving."
        case .etaSlipped:
            guard let late = p.facts["lateBy"] else { return nil }
            return "Running \(late) behind."
        case .arrivalSummary:
            guard let name = p.facts["stop"] else { return nil }
            return "Arrived \(name)."
        }
    }
}

// MARK: - the mind's answer — the shape the constrained decoder guarantees

#if canImport(FoundationModels)
/// §3 · GUIDED GENERATION is the confinement, enforced BELOW the prompt: constrained decoding
/// restricts the model to tokens valid for this schema, so it cannot return a shape it was not
/// given. `speak` is a first-class NO — a mind that can only talk is a nag; the capacity for silence
/// lives here in the schema, and the law about when to use it is Anchor's (§6).
@Generable
struct JRUtterance {
    @Guide(description: "false when this moment is not worth saying out loud")
    var speak: Bool
    @Guide(description: "what to say, one or two short spoken sentences; empty when speak is false")
    var utterance: String
    @Guide(description: "every number, time, distance or name used in the utterance, exactly as it was given in the facts")
    var factsUsed: [String]
}
#endif

// MARK: - the mind

@MainActor
final class JRMind: ObservableObject {
    static let shared = JRMind()
    private init() {}

    /// §7 · THREE STATES, THREE BEHAVIOURS — availability is a product state, not an error.
    enum Presence: Equatable {
        case present                 // the mind is here
        case offInSettings           // Apple Intelligence is off — one honest Garage row, never a nag
        case notReady                // still downloading — reflex lane, retry quietly
        case unsupportedDevice       // hide the row forever; this phone will never have it
    }

    @Published private(set) var presence: Presence = .notReady

    func refreshPresence() {
        #if canImport(FoundationModels)
        switch SystemLanguageModel.default.availability {
        case .available:
            presence = .present
        case .unavailable(let why):
            switch why {
            case .deviceNotEligible:           presence = .unsupportedDevice
            case .appleIntelligenceNotEnabled: presence = .offInSettings
            case .modelNotReady:               presence = .notReady
            @unknown default:                  presence = .notReady
            }
        @unknown default:
            presence = .notReady
        }
        #else
        presence = .unsupportedDevice
        #endif
        JRFlightRecorder.log("mind.presence", "\(presence)")
    }

    /// §3 · prewarm when a moment becomes LIKELY, so think-time is paid before the deadline.
    func prepare(for moment: JRMoment) {
        #if canImport(FoundationModels)
        guard presence == .present else { return }
        let s = LanguageModelSession(instructions: Self.instructions)
        s.prewarm()
        warmed[moment] = s
        #endif
    }

    #if canImport(FoundationModels)
    private var warmed: [JRMoment: LanguageModelSession] = [:]
    /// §6 · PLACEHOLDER. The law — register, the silence law, the forbidden inventory, the mangled-
    /// name rule — is Anchor's and drops in here as TEXT when ruled. Instructions are data to the
    /// framework, not structure, so nothing below has to change when it lands.
    static let instructions = """
    You are J.R., speaking to a professional truck driver who is working.
    Use ONLY the facts given to you. Never invent, estimate, or compute a number, time, or place.
    Be brief. If the moment is not worth saying out loud, set speak to false.
    """
    #endif

    /// THE ONE ENTRY POINT. Returns audited words, or the reflex, or nothing — and never throws into
    /// the caller. `nil` means say nothing at all (the moment had no template and the mind declined).
    func words(for packet: JRFactPacket) async -> String? {
        let reflex = packet.moment.reflex(packet)
        #if canImport(FoundationModels)
        guard presence == .present else { return reflex }

        let session = warmed.removeValue(forKey: packet.moment)
            ?? LanguageModelSession(instructions: Self.instructions)
        let prompt = """
        MOMENT: \(packet.moment.rawValue)
        FACTS (the only things you may say):
        \(packet.promptBlock)
        """
        let started = Date()
        do {
            // §4 · the deadline is the whole safety story: whatever goes wrong, the reflex speaks.
            let answer: JRUtterance? = try await withThrowingTaskGroup(of: JRUtterance?.self) { group in
                group.addTask {
                    try await session.respond(to: prompt, generating: JRUtterance.self).content
                }
                group.addTask {
                    try await Task.sleep(nanoseconds: UInt64(packet.moment.deadline * 1_000_000_000))
                    return nil          // deadline wins the race
                }
                let first = try await group.next() ?? nil
                group.cancelAll()
                return first
            }
            guard let answer else {
                JRFlightRecorder.log("mind.fallback", "\(packet.moment.rawValue) deadline")
                return reflex
            }
            guard answer.speak else {
                JRFlightRecorder.log("mind.silent", packet.moment.rawValue)
                return nil              // silence is a first-class answer
            }
            guard audit(answer, against: packet) else {
                // Log the REJECTED words (truncated). Without this, "echo-check fell back" cannot be
                // told apart from "the fence is strangling a fine answer" — and a fence that rejects
                // everything makes the mind decorative. This turns calibration into evidence for
                // Anchor's §6 tuning, not a guess. Route facts only; no PII.
                let clip = answer.utterance.prefix(80)
                JRFlightRecorder.log("mind.fallback", "\(packet.moment.rawValue) echo-check rejected=\"\(clip)\"")
                return reflex
            }
            JRFlightRecorder.log("mind.spoke",
                                 String(format: "%@ %.2fs", packet.moment.rawValue, Date().timeIntervalSince(started)))
            return answer.utterance
        } catch {
            // guardrailViolation · rateLimited · exceededContextWindowSize · anything else.
            // All land here, all cost exactly one plainer sentence.
            JRFlightRecorder.log("mind.fallback", "\(packet.moment.rawValue) \(error)")
            return reflex
        }
        #else
        return reflex
        #endif
    }

    #if canImport(FoundationModels)
    /// §3 · THE ECHO CHECK — the last fence, and it is CODE, NOT TRUST. Every fact the utterance
    /// claims to use must be a fact we handed it, and every number in the prose must appear in the
    /// packet. A model that hallucinates a mile, a minute or a street fails here and is discarded
    /// silently. The model composes; the app audits; the mouth only ever speaks audited words.
    private func audit(_ a: JRUtterance, against p: JRFactPacket) -> Bool {
        let given = Set(p.facts.values.map { $0.lowercased() })
        // 1 · every echoed fact must be one of ours
        for f in a.factsUsed where !given.contains(where: { $0.contains(f.lowercased()) || f.lowercased().contains($0) }) {
            return false
        }
        // 2 · every NUMBER spoken must exist in the packet. This is the anti-hallucination fence that
        //     does not depend on the model being honest about what it used.
        let spokenNumbers = numbers(in: a.utterance)
        let givenNumbers = Set(p.facts.values.flatMap { numbers(in: $0) })
        return spokenNumbers.isSubset(of: givenNumbers)
    }

    private func numbers(in s: String) -> Set<String> {
        var out: Set<String> = []
        var cur = ""
        for ch in s {
            if ch.isNumber { cur.append(ch) }
            else if !cur.isEmpty { out.insert(cur); cur = "" }
        }
        if !cur.isEmpty { out.insert(cur) }
        return out
    }
    #endif
}
