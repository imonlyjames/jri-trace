//
//  DatumTray.swift
//  JRI Skin — THE DRIVER'S GAUGE CLUSTER (ticket TICKET-20260818T000000-dtry)
//
//  Designer cut JRI-D-08-18-21-30-00. Canvas turn 6 (geometry + material) and turn 7 (the leap:
//  redline · the settle · honesty of state · reduction under motion), kept by James's ruling.
//
//  WHAT THIS IS (SUPERSEDED TWICE — read this, not the history below):
//  It was ONE HOUSING — a gauge cluster in a single rectangle. That is DEAD. James ruled "there is not
//  to be a shell or window around anything — every element is alone" (2026-08-19), so each datum is now
//  its OWN glass with air around it: no band, no dividers, no container. RULING-20260819T1203-HUGS then
//  ruled the sizing: datums size to their CONTENT, not to each other and not to a grid — widths differ
//  by design, padding is minimum, and the row is a lens over the map, never a lid on it. Stability is
//  bought with hidden per-seat sizing ghosts (see `sized`), not with uniform widths.
//
//  THE SEAT ORDER is James's, ruled on canvas turn 18 (ORDER-SEAT), and it is NOT the order the history
//  below describes: STOPS · DRIVE · STOP TIME · FUEL · HOME BY, fixed, centred, progressive. A seat that
//  is not earned is ABSENT — no dash, no placeholder. A seat may MATURE (TARGET becomes HOME BY) but
//  never becomes a different KIND of fact.
//
//  A GAUGE, NOT A READOUT. A readout shows a number. A gauge shows the number AND whether you are in
//  the green. HOME BY carries the first real limit: the driver's own target. When the finish misses
//  it, the gauge says so — carried by THREE signals (a status rule at the base, the value's ink, and
//  a rise caret), never by colour alone, so it survives iOS Tinted glass and colourblind eyes.
//
//  THE THRESHOLD — RULING-20260818T2000-GRGE (Anchor, accepted by James). HOME BY lights amber at
//  FIFTEEN MINUTES LATE. Under fifteen it is DORMANT and says nothing: under fifteen a driver will not
//  change anything about his day, so a light there is information he cannot act on, and noise is how a
//  light stops meaning act. The number lives in the Garage ("Set reminders"), never on the front — the
//  front shows the CONSEQUENCE, never the control.
//
//  THE DECISION IS THE MODEL'S, NOT THIS VIEW'S. Builder's `Thresholds.swift` owns the storage and
//  `app.homeByLate` owns the comparison (`homeByDeltaMinutes >= Thresholds.value(.runningLate)`). This
//  file reads one Bool. That is deliberate: the gauge must not carry a second copy of the rule, or the
//  Garage and the front could disagree about when the app speaks.
//
//  THERE IS NO "IN THE GREEN" RULE, and that follows from the same ruling: a permanent green bar under
//  HOME BY would be a light that is always lit, which is a light that has stopped meaning act. The
//  gauge is DORMANT (plain data) or AMBER. Two states, no decoration.
//
//  MATERIAL — DARKER THAN A CARD, GROUNDED. Native glass, one tint step heavier than the card/console
//  recipe, so the tray is the deepest surface on screen: the one heavy, fixed thing between the moving
//  map above and the controls below. It deepens again when the plan lands (material axis: solid =
//  live). No hand-rolled gradient, no second dialect of the glass language (h6qc §7).
//
//  LAW OBSERVED — DECORATION IS NEVER IN THE TOUCH PATH: the pane and the status rules are drawn with
//  .allowsHitTesting(false), and content is never rendered INSIDE the material (it rides above it).
//

import SwiftUI

struct DatumTray: View {
    @EnvironmentObject private var app: AppModel

    /// Reduction under motion (Canvas 7d). Stopped, the driver can study all five; rolling, he can
    /// afford one read — so the instrument leads his eye by LUMINANCE ONLY. Nothing moves, nothing
    /// hides, the frame is stone. An alarming gauge is exempt: it never dims.
    var rolling: Bool = false

    // Per-datum glass (James, 2026-08-19, on the -32 sim caps: "less tint, more blue maybe, and
    // datums only as big as needed"). Tint drops 0.80 → 0.40 so the map genuinely reads through, and
    // the pigment carried in the glass leans blue — black blended toward the brand blue, derived from
    // the token, no new hex. Colour rides IN the glass (GLAS). His "maybe" means he judges it on
    // screen; both numbers are one-line moves.
    private var seatTint: Double { 0.40 }
    private var seatCast: Color { Color.black.mix(with: DS.Color.brandBlue, by: 0.30) }

    var body: some View {
        // GREENFIELD DATUMS (James, 2026-08-19): "there is not to be a shell or window around anything —
        // every element is alone." Each datum is its OWN piece of glass, floating over the map, 10pt of
        // air between, NO band, NO dividers, NO container behind the group. This is DATUM-HUD.md's "five
        // separate pieces of glass, not one band" built from scratch. The standalone group centres as a
        // whole (ORDER-SEAT); absent seats are simply gone — no dash, no placeholder.
        // GlassEffectContainer was TRIED here (for the liquid inter-element lensing) and REVERTED the
        // same hour: on the -32 sim it composited the datum faces INTO the glass — eyebrows and values
        // smeared to ghosts, the -76 failure mode exactly. Fourth strike for content-in-glass
        // mechanisms; do not re-add the container around faces that carry text. The liquid feel comes
        // from the interactive material on each pane instead.
        // THE ROW MAY NEVER LEAVE THE SCREEN (James, -34 sim cap: four seats earned pushed TARGET off
        // the edge). Two defences, in order: DRIVE STACKS its two values instead of widening (that is
        // DATUM-HUD.md's own drawn answer — see value()), and if a hugged row STILL cannot fit,
        // ViewThatFits drops to the tight variant (smaller paddings/type, same anatomy) rather than
        // clipping a seat. An instrument that renders off-screen is a gauge that does not exist.
        ViewThatFits(in: .horizontal) {
            datumRow(tight: false)
            datumRow(tight: true)
        }
        .frame(maxWidth: .infinity)   // centre the group of standalone glass datums
        // Each datum arrives at its own seat and the group re-centres; a settle, never a show.
        .animation(DS.Motion.settle, value: app.isPlanned)
        .animation(DS.Motion.settle, value: app.stopCount)
        .animation(DS.Motion.settle, value: rolling)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Trip gauges")
    }

    // MARK: - one datum, ALONE, as its own glass

    /// A single datum: eyebrow over value, on its OWN rounded glass — dark 0.80 over blur (the map still
    /// reads through, never opaque), a hairline edge so it reads as a pane not a flat chip, and a soft
    /// drop so it floats above the map. Nothing houses it; it stands alone. A datum that owns a driver
    /// fact is its own control (the null IS the control) — the whole glass is the tap target, ~60pt,
    /// over the 44pt floor.
    private func datumRow(tight: Bool) -> some View {
        HStack(spacing: tight ? 7 : 10) {
            ForEach(Array(slots.enumerated()), id: \.offset) { _, d in
                glassDatum(d, tight: tight)
            }
        }
        .fixedSize(horizontal: true, vertical: true)
    }

    @ViewBuilder private func glassDatum(_ d: Datum, tight: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let face = VStack(spacing: 3) {
            Text(d.eyebrow)
                .font(DS.mono(8.5, .heavy)).tracking(0.85)
                // R-1 (cut RSLV) · the eyebrow moves label → unknown: a SOLID token holds more of its
                // contrast through 40% tint over bright ground than an opacity step does.
                // R-2 · minimumScaleFactor comes OFF the instrument — shrink-to-fit hands the driver
                // who asked for BIGGER numbers smaller ones. A value that cannot fit is a layout
                // problem, answered by the tight variant then by wrapping, never by shrinking.
                .foregroundColor(DS.Color.unknown)
                .lineLimit(1)
            value(d, tight: tight)
        }
        // REVIEW 2026-08-19 · reduction under motion is LUMINANCE-ONLY ON THE INK — the frame is
        // stone. Dimming the whole datum (glass included) made the pane read more transparent, and
        // clear-is-dead is the other material axis: a dimmed seat said "disabled" when it meant
        // "not the one read." The opacity now rides the face alone; the glass never dims.
        .opacity(dimmed(d) ? 0.42 : 1)
        // RULING-HUGS · PADDING COMES DOWN HARD. The glass is a lens over the map, not a lid on it —
        // every point of chrome around a number is a point of map the driver paid for and did not get.
        // Subtract-until-it-breaks-then-put-one-thing-back: 13/11 → 8/6 (tight 6/5). No minimum width;
        // each glass hugs its own content (widths differ BY DESIGN — STOPS 3 is a small object, FUEL
        // $118 is a wider one). Discrete law unchanged: still five separate glasses with air between.
        .padding(.horizontal, tight ? 6 : 8)
        .padding(.vertical, tight ? 5 : 6)
        // REVIEW 2026-08-19 · FLOOR 44 UNCONDITIONALLY. HUGS licensed WIDTH variance by content —
        // never height. A tap-less seat (locked STOPS, HOME BY without a finish) that drops to its
        // padding height sits shorter than its neighbours, and five discrete objects at different
        // heights is not a rhythm, it is a ragged row. One height; only widths breathe.
        .frame(minHeight: 44)
        // Interactive Liquid Glass, and NOTHING hand-drawn over it: the earlier hairline stroke and
        // drop shadow were exactly the hand-layers-on-real-glass smudge h6qc §3 outlaws, and they were
        // why the panes read flat. The material's own edge and depth do the work now. The ONLY overlay
        // is the amber limit ring — a signal, not chrome — on the one datum that crossed its threshold.
        // REVIEW · interactive glass ONLY where a press exists: the light-responding material is a
        // promise of pressability, and a tap-less readout wearing it lies to the thumb.
        .background { GlassPane(shape: shape, tint: seatTint, cast: seatCast, interactive: d.action != nil).allowsHitTesting(false) }
        .overlay {
            if d.alert {
                shape.stroke(DS.Color.attention, lineWidth: 1.5).allowsHitTesting(false)
            }
        }

        if let act = d.action {
            Button(action: act) { face.contentShape(shape) }
                .buttonStyle(.plain)
                .accessibilityLabel("\(d.eyebrow), \(d.spoken)")
                .accessibilityHint("Opens \(d.eyebrow.lowercased())")
        } else {
            face.accessibilityLabel("\(d.eyebrow), \(d.spoken)")
        }
    }

    @ViewBuilder private func value(_ d: Datum, tight: Bool = false) -> some View {
        if let pv = d.pairValue {
            // A PAIRED datum STACKS its two values inside its seat rather than widening — DATUM-HUD.md's
            // own drawn answer ("DRIVE stacks its two values … rather than widening"), and the reason
            // "2 hr 14 min · 87 mi" can no longer shove a neighbouring seat off the screen edge.
            VStack(spacing: 1) {
                HStack(alignment: .lastTextBaseline, spacing: 3) {
                    if d.alert {
                        Image(systemName: "arrowtriangle.up.fill")
                            .font(.system(size: 8, weight: .black))
                            .foregroundColor(DS.Color.attention)
                    }
                    Text(d.value)
                        .font(DS.sans(tight ? 15 : 17, .black).monospacedDigit()).tracking(-0.4)
                        .foregroundColor(d.ink).contentTransition(.numericText())
                }
                HStack(alignment: .lastTextBaseline, spacing: 2) {
                    Text(pv)
                        .font(DS.sans(tight ? 12 : 13, .heavy).monospacedDigit()).tracking(-0.2)
                        .foregroundColor(d.ink.opacity(0.85)).contentTransition(.numericText())
                    if let pu = d.pairUnit {
                        Text(pu).font(DS.mono(9, .bold)).foregroundColor(DS.Color.unknown)
                    }
                }
            }
            .lineLimit(1)
        } else {
            HStack(alignment: .lastTextBaseline, spacing: 3) {
                // The caret rides only the alarm side. On track is quiet; late draws the eye.
                if d.alert {
                    Image(systemName: "arrowtriangle.up.fill")
                        .font(.system(size: 8, weight: .black))
                        .foregroundColor(DS.Color.attention)
                }
                // THE NEEDLE MUST NOT WOBBLE: monospacedDigit, so a climbing total never re-widths.
                Text(d.value)
                    .font(DS.sans(tight ? 18 : 21, .black).monospacedDigit()).tracking(-0.4)
                    .foregroundColor(d.ink).contentTransition(.numericText())
                if let u = d.unit {
                    Text(u).font(DS.mono(10, .bold)).foregroundColor(DS.Color.unknown)
                }
            }
            .lineLimit(1)
        }
    }

    /// Rolling dims everything that is not the one read — except an alarm, which is never dimmed.
    private func dimmed(_ d: Datum) -> Bool {
        guard rolling else { return false }
        if d.alert { return false }
        return !d.primary
    }

    // MARK: - the five slots
    //
    // HONESTY OF STATE (Canvas 7c, as ruled by the token law rather than by taste):
    //   · the driver's own facts read `truth`
//    ·  a TALLY of his own acts reads `truth` (STOPS — three stops is not arithmetic)
//    ·  a SUM, PRODUCT or CONVERSION of his facts reads `data` (STOP TIME total, FUEL, HOME BY)
    //   · our engine's numbers read `data` — including money (DS: "a real $ fact is engine output,
    //     not a trust colour. Never green, never amber.")
    //   · an UNSET DRIVER FACT prompts in `unknown`, never amber (…-d2a7, unchanged)
    //   · nobody's-yet / unwired reads `unknown`
    // Colour is not sprinkled on: the calm tray is near-monochrome, and a role only surfaces when a
    // datum departs from normal. That is what makes the one amber gauge impossible to miss at speed.

    // ORDER-20260819T0945-SEAT · ONE progressive HUD in James's ruled seat order (canvas turn 18):
    // STOPS · DRIVE · STOP TIME · FUEL · HOME BY, left to right, ALWAYS. A seat is ABSENT until earned —
    // no dash, no placeholder, no reserved slot — and the present seats centre as a group (see `body`).
    // Supersedes the old planning/planned split and the $/GAL seat (fuel price is set in Garage → Fuel;
    // the HUD carries the computed FUEL). The fifth seat is TARGET maturing into the HOME BY verdict:
    // TARGET (tappable, the entry point) until a finish time exists, then the HOME BY gauge — so the row
    // ends its left-to-right scan on the conclusion.
    //
    // WHY FIXED SEATS: a seat that always lives in the same place becomes muscle memory — the driver
    // reads a position, not the row. Absent seats simply are not there; a present seat never changes
    // position because of what else is or is not present.
    //
    // NOTE FOR DESIGNER: DATUM-HUD.md drew a DIFFERENT order (STOPS·STOP TIME·FUEL·TARGET/HOME BY·DRIVE)
    // and a five-separate-glasses material. James's ruling (newer, §9F) wins on ORDER; the material —
    // five discrete glasses, 66pt geometry, per-seat tints — stays yours and is NOT built here. This
    // reorders the existing one-tray instrument and makes it absent-until-earned + centred. Please
    // re-draw DATUM-HUD.md to this order.
    private var slots: [Datum] {
        var s: [Datum] = []
        if app.hasStops                 { s.append(stopsSlot) }        // STOPS — earned by a stop
        if app.routeMiles != nil        { s.append(driveSlot) }        // DRIVE — earned by a distance
        if app.hasStops && app.dwellSet { s.append(dwellSlot) }        // STOP TIME — earned by a set dwell
        if app.fuelLabel != "SET"       { s.append(fuelSlot) }         // FUEL — earned by a computed cost
        if app.hasStops                 { s.append(targetHomeSlot) }   // TARGET → HOME BY — the verdict
        return s
    }

    /// DRIVE — solved drive time + miles. Engine output → `data` once a distance exists.
    /// Ghosts match the REAL formatters (plainDuration "H hr M min", miles as a bare Int), sized to a
    /// legal driving day: 2-digit hours, 3-digit miles. "88 hr 88 min" measures exactly "14 hr 45 min".
    private var driveSlot: Datum {
        Datum(eyebrow: "DRIVE", value: app.driveLabel,
              pairValue: app.milesLabel, pairUnit: "mi",
              ink: app.routeMiles == nil ? DS.Color.unknown : DS.Color.data)
    }

    /// FUEL — the trip total. Present only once it can be computed (price + mpg); never "$0", never a
    /// guess (the fuel ruling). $/GAL is no longer a HUD seat — its entry lives in Garage → Fuel.
    /// JAMES (2026-08-19): "if a datum has a modal or option to modify, it's clickable" — the price
    /// behind this number is his to change, so the glass opens the fuel door.
    private var fuelSlot: Datum {
        Datum(eyebrow: "FUEL", value: app.fuelLabel, ink: DS.Color.data,
              action: { app.dayModal = .fuel })   // fuelLabel is "$" + Int (no separator); 4 digits = a long-haul day
    }

    /// THE FIFTH SEAT — TARGET maturing into HOME BY. Before a finish exists it shows TARGET, tappable,
    /// so the driver can set it (the entry point that "HOME BY is not an input" would otherwise strand);
    /// once a finish exists it becomes the HOME BY verdict gauge — output, no tap — which lights amber
    /// when late. One seat, input maturing into output, placed last per the ruling.
    private var targetHomeSlot: Datum {
        if app.finishAnchor.time != nil { return homeBySlot }
        // HYBR: a set target is a readout too — data ink, not truth-green (nothing lights but a limit).
        return Datum(eyebrow: app.targetSet ? app.targetMode.eyebrow : "TARGET",
                     value: app.targetLabel,
                     ink: app.targetSet ? DS.Color.data : DS.Color.unknown,
                     action: { app.dayModal = .target })   // same clock shape as HOME BY, which it matures into   // same clock shape as HOME BY, which it matures into
    }

    /// STOPS — the driver's own count. Locked once planned (no door), tappable while planning.
    /// HYBR (CORRECTIONS 11:15): datums are READOUTS — colour is a light saying act/advance, and a
    /// readout number is not a light. The old truth-green here was provenance-as-colour, rejected.
    /// Nothing on this row lights except a crossed limit (HOME BY's amber).
    private var stopsSlot: Datum {
        Datum(eyebrow: "STOPS",
              value: app.hasStops ? "\(app.stopCount)" : "—",
              ink: app.hasStops ? DS.Color.data : DS.Color.unknown,
              action: app.isPlanned ? nil : { app.addingStops = true })   // a count — two digits is any real day
    }

    /// STOP TIME — the total WE produce from his dwells. `dwellLabel` reports "SET" while any stop is
    /// unset: an unset driver fact, so it prompts in `unknown` and never sums a partial (§F).
    /// The total itself is our arithmetic, so it reads `data` — if it is wrong, we added wrong.
    /// (TICKET-20260818T2313-INKS: truth is a fact he ENTERED; data is a number WE PRODUCED.)
    private var dwellSlot: Datum {
        let unset = !app.hasStops || !app.dwellSet
        return Datum(eyebrow: "STOP TIME",
                     value: app.hasStops ? app.dwellLabel : "—",
                     ink: unset ? DS.Color.unknown : DS.Color.data,
                     action: app.hasStops ? { app.openDwell(nil) } : nil)
    }

    /// HOME BY — THE GAUGE. Engine output, measured against the driver's own target, and lit only past
    /// the threshold he keeps in the Garage.
    ///
    /// NO TAP. HOME BY is engine output, not a control, and TARGET already owns the door to the target
    /// time in slot four — two entry points to one act on one surface is what killed the hub's top
    /// field (h6tq §2). The rule has to apply to my own gauges or it is not a rule.
    private var homeBySlot: Datum {
        guard let t = app.finishAnchor.time else {
            return Datum(eyebrow: "HOME BY", value: "—", ink: DS.Color.unknown)
        }
        // The decision comes from the model — this view never re-derives the finish arithmetic and never
        // re-implements the threshold comparison. `app.homeByLate` is Builder's single source.
        // TAP RESTORED (JAMES, 2026-08-19: "if a datum has a modal or option to modify, it's
        // clickable"). The old no-tap ruling stood on TARGET owning the door elsewhere on this surface;
        // with the seat maturing, that door is gone — so the verdict now opens the target it is
        // measured against. Still one door to one act on this surface, not two.
        let late = app.homeByLate
        return Datum(eyebrow: "HOME BY", value: t,
                     ink: late ? DS.Color.attention : DS.Color.data,
                     alert: late,
                     primary: late,
                     action: { app.dayModal = .target })   // Designer's 11:07 + clockLabel's a/p suffix   // clockLabel h:mm + a/p ⇒ widest is "11:07p"
    }

    /// WEATHER — ticketed, UNWIRED. "Live weather" exists only as a Tune capability (HERE Destination
    /// Weather v3); no value reaches the model, so the gauge reports nobody's-yet rather than
    /// inventing a temperature. Flagged in the cut README — a permanently null gauge is a design
    /// problem, and which way it resolves (wire it, or give the slot to another fact) is Anchor's.
    /// WIRE: weather ← HERE Destination Weather v3, along-route, informational only.

    // MARK: - the datum

    struct Datum {
        let eyebrow: String
        let value: String
        var unit: String? = nil
        var pairValue: String? = nil
        var pairUnit: String? = nil
        var ink: Color = DS.Color.data
        /// The gauge is past its threshold and asking for a decision: amber rule + amber ink + caret,
        /// three signals, never colour alone. Dormant otherwise — there is no "all is well" light.
        var alert: Bool = false
        /// The one read under motion. Everything else recedes while rolling.
        var primary: Bool = false
        var action: (() -> Void)? = nil
        // R-4 (cut RSLV) · FROZEN SEAT WIDTHS RESCINDED — Builder's counter adopted: jitter is a
        // per-tick problem and no seat in this row ticks. Seats hug per RULING-HUGS. The sizing
        // strings and their helper are DELETED, not commented out. They return only for a seat where
        // a real reflow is OBSERVED, with the observation attached.

        /// What VoiceOver and J.R. say. One string, so the glance and the voice can never disagree.
        var spoken: String {
            var s = value == "—" ? "not set" : value
            if let u = unit { s += " \(u)" }
            if let pv = pairValue { s += ", \(pv) \(pairUnit ?? "")" }
            return s
        }
    }
}
