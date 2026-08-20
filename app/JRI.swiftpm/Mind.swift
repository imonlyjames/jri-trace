//
//  Mind.swift
//  JRI Skin — the Garage row that renders the mind's presence (ORDER-20260819T1750-MIND, §7 DESIGNER)
//
//  PROVENANCE: written against APP/LIVE/JRI-B-08-19-11-20-00.swiftpm, receipt V20 — the current live
//  cut. Reconciled with what already shipped: V18 wired JRMind (presence detection); this file is the
//  Garage row Builder explicitly left to Designer ("Designer owns the Garage row that renders it").
//  DIFF before dropping — GarageScreen is a live surface.
//
//  BINDS TO THE REAL TYPE. Presence is JRMind.shared.presence, already shipped in JRMind.swift:
//      .present / .offInSettings / .notReady / .unsupportedDevice
//  There is NO new enum. (My earlier draft invented `MindState` — that was a redundant rename of a
//  type that already exists. Deleted.)
//
//  KIND, not STATE. The row states a fact per availability; it never nags. No amber (no decision is
//  owed), never green (green is earned/driver-set — presence is a capability, so it reads `data`
//  cream, exactly the weight the value cards use for a set number).
//
//  IN-PLACE EDIT REQUIRED (README §"in-place edits", cannot come from this file):
//    Garage.swift — GarageScreen gains `@ObservedObject private var mind = JRMind.shared`, and one
//    line in the ungrouped door-row VStack, after the `Permissions` row:
//        if mind.presence != .unsupportedDevice { mindRow(mind.presence) }
//    (`unsupportedDevice` hides the row forever — a row you can't act on shouldn't exist.)
//    Also: the Garage no longer uses section eyebrows (ON-PHONE DATA was removed, MONO/BARE) — the
//    row sits bare in the door list like every other row.
//

import SwiftUI

extension GarageScreen {
    /// The mind row — a plain door row, same metrics as `row(...)`, with a voice Lissajous glyph
    /// (ties it to the tube) and a KIND-varying readout. `unsupportedDevice` is never passed here.
    func mindRow(_ presence: JRMind.Presence) -> some View {
        let cfg: (trailing: String, good: Bool, dim: Bool) = {
            switch presence {
            case .present:          return ("On", true, false)             // data cream — a set capability
            case .offInSettings:    return ("Reflex only", false, false)   // unknown gray — a fact, not a warning
            case .notReady:         return ("Getting ready", false, true)  // gray + glyph dimmed; NO spinner (a spinner nags)
            case .unsupportedDevice: return ("", false, false)             // unreachable — row not rendered
            }
        }()
        return Button {
            // Wired: a plain one-time explainer, never a nag. Body copy is Anchor's §6 law;
            // MindInfoSheet ships a placeholder until that lands.
            app.showSheet(.mindInfo)
        } label: {
            HStack(spacing: 15) {
                MindGlyph(dim: cfg.dim).frame(width: 19, height: 19)
                Text("J.R.'s mind").font(DS.sans(16, .semibold))
                    .foregroundColor(DS.Color.data).frame(maxWidth: .infinity, alignment: .leading)
                if !cfg.trailing.isEmpty {
                    Text(cfg.trailing).font(DS.mono(11, .bold))
                        .foregroundColor(cfg.good ? DS.Color.data : DS.Color.label)
                }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                    .foregroundColor(DS.Color.label)
            }
            .padding(.vertical, 15).padding(.horizontal, 2).contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(DS.Color.hairline2).frame(height: 1) }
        }.buttonStyle(.plain)
    }
}

// MARK: - the glyph
//
// Ties the row to the tube: the same instrument, small. A static 3:2 Lissajous in `voice` — the very
// figure the thinking tube draws (Designer's call: "the gather"). Dimmed one step for .notReady.

struct MindGlyph: View {
    var dim: Bool = false
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let R = min(w, h) * 0.42
            var path = Path()
            let N = 120
            for i in 0...N {
                let t = Double(i) / Double(N) * .pi * 2
                let x = w / 2 + R * CGFloat(sin(3 * t))
                let y = h / 2 + R * CGFloat(sin(2 * t))
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(path, with: .color(DS.Color.voice.opacity(dim ? 0.5 : 1.0)),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
    }
}


// MARK: - the explainer sheet (placeholder body — copy is Anchor's §6 law)
//
// A one-time, plain explainer. NOT a nag and NOT a settings deep-link factory. The body text below is
// a PLACEHOLDER: what J.R.'s mind is, and — in .offInSettings — that Apple Intelligence is off in iOS
// Settings, stated once. Anchor's §6 replaces this string when the speech-law ticket lands.
struct MindInfoSheet: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        SheetShell("J.R.'s mind") {
            VStack(alignment: .leading, spacing: 14) {
                switch JRMind.shared.presence {
                case .present:
                    Text("J.R. can read your route and say what matters — on your phone, offline, private. She only speaks when there's something worth saying.")
                case .offInSettings:
                    Text("J.R. is running on reflexes only. To give her the full read, turn on Apple Intelligence in your iPhone Settings.")
                case .notReady:
                    Text("J.R.'s mind is still getting ready on this phone. She's on reflexes until it finishes — nothing you need to do.")
                case .unsupportedDevice:
                    Text("J.R. runs on reflexes on this phone.")
                }
            }
            .font(DS.sans(15)).foregroundColor(DS.Color.data).lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
        }
    }
}
