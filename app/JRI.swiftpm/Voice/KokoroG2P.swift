//
//  KokoroG2P.swift
//  JRI · App · Voice
//
//  Kokoro wiring 6/6 — grapheme→phoneme→token, so J.R. speaks ARBITRARY text (real lines for
//  real reasons), not just the acoustic self-test. This is a DETERMINISTIC DICTIONARY lookup, not
//  a neural G2P:
//     text → words → misaki US-English lexicon (word → IPA chars) → Kokoro vocab (IPA char → id)
//  Verified against the shipped self-test: mapping its phonemes through this vocab reproduces its
//  exact input_ids. All Apache-2.0 assets (misaki lexicon + Kokoro config vocab).
//
//  OOV words (brand names like "Costco") are dropped (Kokoro's own behavior: input_ids =
//  filter(None, map(vocab.get, phonemes))). A basic digit→word pass handles "4 stops".
//

import Foundation

public final class KokoroG2P {

    private let lexicon: [String: [String]]     // lowercased word → [IPA character strings]
    private let vocab: [String: Int32]          // IPA character → token id
    private let whitespaceId: Int32
    private let bosEosId: Int32 = 0
    private static let durationBuckets = [32, 64, 128, 256, 320, 384, 512]

    /// Load from the assets dir (…/mattmireles/runtime holds the copies delivered with the models).
    public init?(runtimeDir: URL) {
        guard let lexData = try? Data(contentsOf: runtimeDir.appendingPathComponent("us_lexicon_cache.json")),
              let lexRoot = try? JSONDecoder().decode([String: [String: [String]]].self, from: lexData),
              let lower = lexRoot["lower"],
              let vocData = try? Data(contentsOf: runtimeDir.appendingPathComponent("kokoro_vocab.json")),
              let vmap = try? JSONDecoder().decode([String: Int32].self, from: vocData)
        else { return nil }
        self.lexicon = lower
        self.vocab = vmap
        self.whitespaceId = vmap[" "] ?? 16
    }

    /// Produce (input_ids, attention_mask) for `text`, padded to the smallest Kokoro duration
    /// bucket. Returns nil if nothing phonemizable survives (caller then stays silent / falls back).
    public func tokens(for text: String) -> (ids: [Int32], mask: [Int32])? {
        var phonemeIds: [Int32] = []
        let words = Self.wordsAndPunctuation(text)
        // Pre-resolve every word's IPA so context rules can look ahead to the NEXT sound.
        var ipaAt: [Int: [String]] = [:]
        for (i, token) in words.enumerated() {
            if case .word(let w) = token { ipaAt[i] = lexicon[w] ?? Self.graphemeFallback(w) }
        }
        var firstWord = true
        for (i, token) in words.enumerated() {
            switch token {
            case .word(let w):
                // Lexicon first (misaki, 178k words); OOV (brand names, "Costco", "Sysco") →
                // grapheme fallback so real stop names SPEAK, approximately, instead of going silent.
                var ipa = ipaAt[i] ?? []
                // misaki context rule (self-test parity): "the" reduces to "ðə" before a consonant
                // sound and "ði" before a vowel sound. The lexicon cache stores only the citation
                // form ("ði"), which made every "the" read as "thee" — device-proven Kokoro says ðə.
                if w == "the" {
                    var nextIpa: [String]? = nil
                    for j in (i + 1)..<words.count where nextIpa == nil {
                        if case .word = words[j] { nextIpa = ipaAt[j] }
                    }
                    ipa = Self.startsWithVowelSound(nextIpa) ? ["ð", "i"] : ["ð", "ə"]
                }
                guard !ipa.isEmpty else { continue }
                if !firstWord { phonemeIds.append(whitespaceId) }   // word separator
                for ch in ipa { if let id = vocab[ch] { phonemeIds.append(id) } }
                firstWord = false
            case .punct(let p):
                if let id = vocab[p] { phonemeIds.append(id) }      // ; : , . ! ? … etc.
            }
        }
        guard !phonemeIds.isEmpty else { return nil }

        // [BOS] + phonemes + [EOS], padded to a bucket; mask marks the real tokens.
        var core = [bosEosId] + phonemeIds + [bosEosId]
        let realLen = core.count
        let bucket = Self.durationBuckets.first { $0 >= realLen } ?? Self.durationBuckets.last!
        if core.count < bucket { core += Array(repeating: 0, count: bucket - core.count) }
        else if core.count > bucket { core = Array(core.prefix(bucket)) }   // truncate over-long
        let mask = (0..<core.count).map { $0 < realLen ? Int32(1) : Int32(0) }
        return (core, mask)
    }

    /// Does an IPA sequence begin with a vowel SOUND? (Stress marks ˈ/ˌ precede the vowel they
    /// stress, so they're skipped.) nil/empty — end of sentence — reads as consonant context (ðə).
    static func startsWithVowelSound(_ ipa: [String]?) -> Bool {
        let vowels: Set<String> = ["æ", "ɛ", "ɪ", "ɑ", "ʌ", "ɔ", "ʊ", "ə", "ɜ", "i", "u", "e", "o", "a",
                                   "A", "I", "O", "W", "Y", "ᵻ"]   // capitals = kokoro.js diphthongs
        guard let ipa else { return false }
        for ch in ipa where ch != "ˈ" && ch != "ˌ" { return vowels.contains(ch) }
        return false
    }

    // MARK: - OOV grapheme→phoneme fallback (approximate, but never silent)

    /// Rough letter-to-sound for words the lexicon doesn't have (brand/proper names). Not
    /// dictionary-accurate — the goal is an intelligible approximation ("Costco" → ~"kahstkoh")
    /// rather than a dropped word. Only maps to IPA chars the Kokoro vocab knows.
    static func graphemeFallback(_ word: String) -> [String] {
        let chars = Array(word)
        var out: [String] = []
        var i = 0
        func peek(_ k: Int) -> Character? { i + k < chars.count ? chars[i + k] : nil }
        while i < chars.count {
            let c = chars[i]
            let next = peek(1)
            switch c {
            // common digraphs first
            case "c" where next == "h": out.append("ʧ"); i += 2; continue
            case "s" where next == "h": out.append("ʃ"); i += 2; continue
            case "t" where next == "h": out.append("θ"); i += 2; continue
            case "p" where next == "h": out.append("f"); i += 2; continue
            case "c": out.append(next == "e" || next == "i" || next == "y" ? "s" : "k")
            case "g": out.append(next == "e" || next == "i" || next == "y" ? "ʤ" : "ɡ")
            case "q": out.append("k")
            case "x": out.append(contentsOf: ["k", "s"])
            case "y": out.append(i == 0 ? "j" : "i")
            case "a": out.append("æ")
            case "e":
                // silent final 'e'
                if i == chars.count - 1 && out.contains(where: { "æɛɪɑʌioueɔ".contains($0) }) { break }
                out.append("ɛ")
            case "i": out.append("ɪ")
            case "o": out.append("ɑ")
            case "u": out.append("ʌ")
            case "b","d","f","k","l","m","n","p","r","s","t","v","w","z":
                out.append(String(c))
            case "j": out.append("ʤ")
            case "h": out.append("h")
            case "'": break                 // apostrophe → nothing
            default: break                  // unknown → skip
            }
            i += 1
        }
        return out
    }

    // MARK: - Tokenization (words + sentence punctuation; digits → words)

    enum Piece { case word(String); case punct(String) }

    static func wordsAndPunctuation(_ text: String) -> [Piece] {
        var out: [Piece] = []
        var cur = ""
        func flush() {
            guard !cur.isEmpty else { return }
            for w in numberedExpand(cur) { out.append(.word(w)) }
            cur = ""
        }
        for ch in text.lowercased() {
            if ch.isLetter || ch == "'" || ch.isNumber {
                cur.append(ch)
            } else {
                flush()
                let p = String(ch)
                if [";", ":", ",", ".", "!", "?", "—", "…"].contains(p) { out.append(.punct(p)) }
                // other chars (spaces, quotes) just separate words
            }
        }
        flush()
        return out
    }

    /// "4" → "four", "12" → "twelve", "2026" → digit-by-digit fallback. Keeps small counts (the
    /// common case in spoken lines: "4 stops") natural; leaves pure letters untouched.
    static func numberedExpand(_ token: String) -> [String] {
        guard token.contains(where: \.isNumber) else { return [token] }
        guard token.allSatisfy(\.isNumber), let n = Int(token) else {
            // mixed alnum (e.g. "i80") → strip digits, keep the letters
            let letters = token.filter { $0.isLetter }
            return letters.isEmpty ? [] : [letters]
        }
        return Self.numberWords(n)
    }

    static let ones = ["zero","one","two","three","four","five","six","seven","eight","nine",
                       "ten","eleven","twelve","thirteen","fourteen","fifteen","sixteen",
                       "seventeen","eighteen","nineteen"]
    static let tens = ["","","twenty","thirty","forty","fifty","sixty","seventy","eighty","ninety"]

    static func numberWords(_ n: Int) -> [String] {
        if n < 20 { return [ones[n]] }
        if n < 100 { return n % 10 == 0 ? [tens[n/10]] : [tens[n/10], ones[n%10]] }
        if n < 1000 {
            var w = [ones[n/100], "hundred"]
            if n % 100 != 0 { w += numberWords(n % 100) }
            return w
        }
        // 1000+ → read digits (years, big numbers rarely spoken; keep it simple + honest)
        return String(n).compactMap { $0.wholeNumberValue }.map { ones[$0] }
    }
}
