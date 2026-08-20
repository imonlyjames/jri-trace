//
//  Garage.swift
//  JRI Skin — Garage (WiredGarageScreen) + its sub-screens (Saved routes, Saved places, Pay)
//
//  One door per row, hairline dividers, DONE to leave. Order is James-ruled: Add · Places · Routes ·
//  Backup · Calendar · Pay · Permissions · Vehicles. Pay states its own configured/not-set truth.
//

import SwiftUI

struct GarageScreen: View {
    // `app` is internal (not private) so the mind row extension in Mind.swift can present its sheet.
    @EnvironmentObject var app: AppModel
    // ORDER-MIND §7 · the row that tells the truth about whether the mind is present. Binds to the
    // shipped JRMind.shared.presence (V18); the row itself is Designer's (Mind.swift). KIND, not state.
    @ObservedObject private var mind = JRMind.shared
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header
                // GARAGE HYBRID (CORRECTIONS 2026-08-19 11:15, superseding GARAGE-C's list-less shape):
                // frequent values live ON the surface as in-place controls — the three value cards
                // below. The DOOR GROUPING (H1 vs H2, canvas turn 23) is HELD on James's click; until
                // it lands the remaining rows stay as the interim ungrouped doors. "More" is dead — no
                // junk drawer is built.
                valueCard("FUEL", value: app.fuelPrice.map { String(format: "$%.2f", $0) },
                          canStep: app.fuelPrice != nil,
                          minus: { stepFuel(-0.01) }, plus: { stepFuel(+0.01) },
                          openKeypad: { app.dayModal = .fuel },
                          spoken: "fuel price per gallon")
                valueCard("PAY", value: app.payConfigured ? String(format: "$%.2f", app.payRate) : nil,
                          canStep: true,
                          minus: { stepPay(-0.01) }, plus: { stepPay(+0.01) },
                          openKeypad: { app.pageReturn = .garage; app.go(.pay) },
                          spoken: "pay per mile")
                valueCard("LATE AFTER", value: "\(Thresholds.value(ruled: .runningLate)) min",
                          canStep: true,
                          minus: { stepLate(-5) }, plus: { stepLate(+5) },
                          openKeypad: { app.dayModal = .lateThreshold },
                          spoken: "late-after threshold")
                // DISPLAY (the Ops-mode toggle) REMOVED — ORDER-20260819T0810-MONO. One colour schema,
                // no mode, so no toggle on any surface.
                // "ON-PHONE DATA" eyebrow REMOVED (James, 2026-08-19): "they already know that." It
                // was a section header naming a fact the driver never doubted — the same ambient-text
                // failure as the footer, and it earned nothing for the space (BARE: no eyebrows-as-
                // sections in the Garage). The rows say what they are.
                VStack(spacing: 0) {
                    row("plus", "Add", accent: true) { app.showSheet(.add) }
                    // One index, not two — the Garage points at the Saved places page rather than
                    // keeping a second list that could disagree with it.
                    row("mappin.and.ellipse", "Places", trailing: "\(app.places.count + app.chips.count)") { app.pageReturn = .garage; app.go(.places) }
                    row("point.topleft.down.curvedto.point.bottomright.up", "Routes") { app.pageReturn = .garage; app.go(.routes) }
                    row("icloud.and.arrow.up", "Backup") { app.showSheet(.backup) }
                    row("calendar", "Calendar") { app.showSheet(.calSync) }
                    // PERSONAL DATA CLUSTER (placement doctrine): Block, Fuel and Pay are all things that
                    // are *you*, so they live here rather than on the front page.
                    row("calendar.badge.clock", "Block") { app.showSheet(.block) }
                    // Fuel + Pay rows RETIRED (HYBRID corrections + ONCE): those values live on the
                    // value cards above — one representation per fact, never a card here and a row there.
                    // -47 · Builder F4: entry owns the exit — Permissions returns HERE, not onward
                    // through vehicle setup.
                    row("hand.raised", "Permissions") { app.permissionsReturn = .garage; app.go(.permissions) }
                    // ORDER-MIND §7 SURFACE 1 · unsupportedDevice hides the row forever — a row you
                    // can't act on shouldn't exist. present/offInSettings/notReady each read honestly.
                    if mind.presence != .unsupportedDevice { mindRow(mind.presence) }
                    vehiclesRow
                    // A3 · TUNE'S FRONT DOOR (cut JRI-D-08-19-01-15-00). Tune was reachable ONLY by
                    // tripping the truck-check blocker — a room you could enter only by failing. The
                    // personal cluster is where it belongs (GRGE: arithmetic settings live in the
                    // Garage): the truck's identity above the truck's numbers. ONE WORD, no trailing
                    // value — Tune is a room, not a number, and a summary of a room would be invented.
                    // ONE ROOM, TWO DOORS: this row is "go when you want"; the blocker is "go because
                    // you must". Both open the SAME sheet — a blocker that does not open the thing that
                    // clears it is a dead end with a message on it.
                    row("slider.vertical.3", "Tune") { app.showSheet(.tune) }
                }

                // TICKET-…-SWIP · A1 + J5, DECIDED (Designer, PAINT-DECIDED.swift §3 / canvas
                // turn 12). SUPERSEDES the inline SET REMINDERS section: the number said the section
                // fits with exactly one reminder row and breaks on the second — and the second is
                // dwell, already ruled to exist. A row that opens a ROOM survives dwell landing and
                // every reminder type after it. J5 (the explanatory sentence) rides on this and is
                // settled without a compromise: it lives IN THE ROOM, beside the thresholds it
                // describes — BARE's "no sentences in the Garage" and REMIND's "that section needs a
                // line" both hold. The trailing value keeps the number he came to check visible
                // without opening anything. A ruled threshold is never null, so trailingGood is
                // unconditionally true.
                // Reminders row RETIRED with its value moving onto the LATE AFTER card (ONCE — the
                // threshold had two representations on one screen). FLAGGED, not hidden: the
                // RemindersScreen ROOM is temporarily door-less until the H1/H2 grouping click re-homes
                // it — the same orphan shape Tune once had, named here so it cannot be forgotten.

                // JAMES (2026-08-19): "kill the text at the bottom." Gone. It was ambient descriptive
                // text on a settings surface (ARCH-002 rule 2 — explanatory guidance belongs in
                // first-run onboarding, not sitting under a list forever), and it sat below the fold
                // where it taught nobody anything. The pricing promise, when it needs stating, states
                // itself at the moment money is asked for — not as a caption on the Garage.
                // COLOR SAMPLER · DEV row REMOVED (James, 2026-08-19). It was scaffolding with a door
                // on a driver's settings screen — and this build ships on his phone, so "dev" was a
                // label, not a fence. The ColorSampler view itself stays in source (still reachable
                // via .sampler for a deliberate build) but nothing in the product points at it.
            }
            .padding(.horizontal, 24).padding(.top, 8).padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Backdrop()).cdNight(app.nightWatch)
    }

    // opsModeToggle REMOVED — ORDER-20260819T0810-MONO. Day Ops is deleted; one colour schema, no mode,
    // so there is no toggle to render on any surface (product or dev).

    // MARK: - the value cards (GARAGE HYBRID · the shared pieces, buildable ahead of the H1/H2 click)
    //
    // TWO WAYS TO CHANGE A NUMBER (GARAGE-C, surviving into the hybrid): the steppers are for the
    // change he actually makes — a cent, five minutes; TAPPING THE VALUE opens the keypad — the app's
    // STANDING number-entry surface for that fact (the fuel modal, the pay room, the late-after modal).
    // Nothing new is invented. Glass-on-glass law: the card's glass darkens on the ground; the stepper
    // circles LIGHTEN on the card, so the number stays loudest. Value ink is `data` — HYBR: a readout
    // is not a light (GARAGE-C's truth-green predates that ruling and is superseded). Layout is a
    // Builder interim pending Designer's hybrid drawing; behaviour is the deliverable here.
    private func valueCard(_ eyebrow: String, value: String?, canStep: Bool,
                           minus: @escaping () -> Void, plus: @escaping () -> Void,
                           openKeypad: @escaping () -> Void, spoken: String) -> some View {
        let card = RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
        return HStack(spacing: 14) {
            Button(action: openKeypad) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(eyebrow).font(DS.mono(9, .heavy)).tracking(0.9).foregroundColor(DS.Color.label)
                    Text(value ?? "Not set")
                        .font(DS.sans(value == nil ? 20 : 30, .black).monospacedDigit()).tracking(-0.4)
                        .foregroundColor(value == nil ? DS.Color.unknown : DS.Color.data)
                        .contentTransition(.numericText())
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(spoken): \(value ?? "not set")")
            .accessibilityHint("Opens the keypad")
            stepper("minus", enabled: canStep, action: minus)
                .accessibilityLabel("Lower \(spoken)")
            stepper("plus", enabled: canStep, action: plus)
                .accessibilityLabel("Raise \(spoken)")
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background { GlassPane(.medium, shape: card).allowsHitTesting(false) }
        .padding(.top, 10)
    }

    /// One discrete 52pt stepper circle on its own LIGHTER glass (on glass, controls lighten). 52 > the
    /// 44pt floor, per GARAGE-C. Disabled (no value to step yet) = dim, inert.
    private func stepper(_ glyph: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            guard enabled else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(DS.Motion.settle) { action() }
        } label: {
            Image(systemName: glyph).font(.system(size: 18, weight: .bold))
                .foregroundColor(enabled ? DS.Color.data : DS.Color.unknownDim)
                .frame(width: 52, height: 52)
                // M-5 · a control cut INTO a card is a LIGHTER fill, never more black (stacked alpha
                // would composite to ~0.80 and the well would read as a hole).
                .background { GlassPane(shape: Circle(), tint: 0.14, cast: .white, interactive: true).allowsHitTesting(false) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .opacity(enabled ? 1 : 0.45)
    }

    // The step actions — each mutates the SAME model fact its keypad room does, so the two ways to
    // change a number can never disagree about what they change.
    private func stepFuel(_ d: Double) {
        guard let p = app.fuelPrice else { return }          // no invented starting number (§11)
        app.fuelPrice = max(0, (p + d))
    }
    private func stepPay(_ d: Double) {
        app.payRate = max(0, app.payRate + d)
        app.payConfigured = true                             // stepping IS configuring — a real act
    }
    private func stepLate(_ d: Int) {
        let v = max(5, Thresholds.value(ruled: .runningLate) + d)   // floor 5 min — zero would fire always
        Thresholds.set(.runningLate, v)
        app.objectWillChange.send()                          // Thresholds is static storage; nudge the view
    }

    private var header: some View {
        HStack(spacing: 10) {
            // …-7655 · the top-right DONE is RETIRED: the one finish action lives in the persistent
            // bottom slot now, same place as every other screen.
            Text("Garage").font(DS.sans(22, .black)).tracking(22 * -0.02).foregroundColor(DS.Color.data).frame(maxWidth: .infinity, alignment: .leading)
        }.padding(.top, 6).padding(.bottom, 4)
    }

    private func row(_ icon: String, _ label: String, accent: Bool = false, trailing: String? = nil, trailingGood: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 15) {
                Image(systemName: icon).font(.system(size: 19, weight: .semibold)).foregroundColor(accent ? DS.Color.data : DS.Color.unknown).frame(width: 19, height: 19)
                Text(label).font(DS.sans(16, .semibold)).foregroundColor(accent ? DS.Color.data : DS.Color.data).frame(maxWidth: .infinity, alignment: .leading)
                if let trailing { Text(trailing).font(DS.mono(11, .bold)).foregroundColor(trailingGood ? DS.Color.data : DS.Color.label) }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(DS.Color.label)
            }
            .padding(.vertical, 15).padding(.horizontal, 2).contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(DS.Color.hairline2).frame(height: 1) }
        }.buttonStyle(.plain)
    }

    private var vehiclesRow: some View {
        Button { app.showSheet(.vehicle) } label: {
            HStack(spacing: 15) {
                Image(systemName: "box.truck").font(.system(size: 19, weight: .semibold)).foregroundColor(DS.Color.unknown).frame(width: 19, height: 19)
                Text("Vehicles").font(DS.sans(16, .semibold)).foregroundColor(DS.Color.data).frame(maxWidth: .infinity, alignment: .leading)
                Text(app.vehicleName).font(DS.mono(10)).foregroundColor(DS.Color.unknown).lineLimit(1).truncationMode(.tail).frame(maxWidth: 130, alignment: .trailing)
            }.padding(.vertical, 15).padding(.horizontal, 2).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

// MARK: - a shared sub-screen header (title + Done back to garage)

private struct SubHeader: View {
    @EnvironmentObject private var app: AppModel
    let title: String
    var body: some View {
        HStack(spacing: 10) {
            // …-7787 · entry owns the exit: back goes to wherever the driver opened this page from,
            // never to the page's slot in the menu hierarchy.
            Button { app.go(app.pageReturn) } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundColor(DS.Color.data)
                    .frame(width: 40, height: 40).background(Circle().fill(DS.Color.fillSubtle))
            }.buttonStyle(.plain)
            Text(title).font(DS.sans(22, .black)).tracking(22 * -0.02).foregroundColor(DS.Color.data)
            Spacer()
        }.padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 6)
    }
}

// MARK: - Saved routes

struct SavedRoutesScreen: View {
    @EnvironmentObject private var app: AppModel
    // WIRE: list ← routes the driver kept at run end [RouteLedger]. The fixture list is gone: this
    //       screen used to display three routes nothing in the app could produce.
    var body: some View {
        VStack(spacing: 0) {
            SubHeader(title: "Saved routes")
            // The parked run — dismissed without an answer, still keepable. This is why a swipe on the
            // run-finished sheet is never destructive.
            if let last = app.lastRun {
                VStack(alignment: .leading, spacing: 10) {
                    Text("YOUR LAST RUN").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                    Text(last.name).font(DS.sans(16, .heavy)).foregroundColor(DS.Color.data)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(last.summary).font(DS.mono(10)).foregroundColor(DS.Color.unknown)
                    HStack(spacing: 10) {
                        JRIButton("Keep it", icon: "bookmark.fill", kind: .primary, state: .ready, size: .regular) {
                            app.keepLastRun()
                        }
                        JRIButton("Discard", kind: .secondary, size: .regular) { app.dropLastRun() }
                    }.padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).glass(DS.Radius.card)
                .padding(.horizontal, 20).padding(.top, 6)
            }
            if app.savedRoutes.isEmpty && app.lastRun == nil {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Nothing saved yet").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                    Text("Finish a run and you can keep it here to run again.")
                        .font(DS.sans(13)).foregroundColor(DS.Color.unknown)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).glass(DS.Radius.card)
                .padding(.horizontal, 20).padding(.top, 6)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(app.savedRoutes) { r in
                            HStack(spacing: 12) {
                                Circle().fill(DS.Color.fillSubtle).frame(width: 40, height: 40)
                                    .overlay(Image(systemName: "map.fill").font(.system(size: 16)).foregroundColor(DS.Color.unknown))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name).font(DS.sans(16, .heavy)).foregroundColor(DS.Color.data)
                                        .lineLimit(1)
                                    Text(r.summary).font(DS.mono(10)).foregroundColor(DS.Color.unknown)
                                }
                                Spacer()
                                Text("\(r.stopCount)").font(DS.mono(13, .bold)).foregroundColor(DS.Color.data)
                            }.padding(14).glass(DS.Radius.card)
                        }
                    }.padding(.horizontal, 20).padding(.top, 6)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Backdrop()).cdNight(app.nightWatch)
    }
}

// MARK: - Saved places

struct SavedPlacesScreen: View {
    @EnvironmentObject private var app: AppModel

    // WIRE: row tap → add that place to the route [local state]
    // WIRE: delete → remove from the driver's own places, behind a confirm [CDPlaceModel]
    // LOGIC: deleting a place never edits the route. A stop already added is the driver's work; removing
    //        the shortcut it came from must not quietly take the stop with it.
    var body: some View {
        VStack(spacing: 0) {
            SubHeader(title: "Saved places")
            if app.places.isEmpty && app.chips.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Nothing saved yet").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                    Text("Search for a stop and it saves itself here.")
                        .font(DS.sans(13)).foregroundColor(DS.Color.unknown)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16).glass(DS.Radius.card).padding(.horizontal, 20).padding(.top, 6)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        if !app.chips.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("QUICK-PICKS").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                                VStack(spacing: 0) {
                                    ForEach(app.chips) { c in
                                        row(icon: c.icon, title: c.name, sub: c.addr,
                                            add: { app.addChip(c, fromRouteScreen: false) },
                                            del: {
                                                app.askConfirm(title: "Remove \(c.name)?",
                                                               body: "The shortcut goes. Anything already on today's route stays where it is.",
                                                               label: "Remove", cancelLabel: "Keep it") { app.deleteChip(c.id) }
                                            })
                                        if c.id != app.chips.last?.id { Rectangle().fill(DS.Color.hairline2).frame(height: 1) }
                                    }
                                }
                                .glass(DS.Radius.card)
                            }
                        }
                        if !app.places.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("PLACES").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                                VStack(spacing: 0) {
                                    ForEach(app.places) { p in
                                        row(icon: "bookmark.fill", title: p.name, sub: p.addr,
                                            add: { app.addPlaceAsStop(p, fromRouteScreen: false) },
                                            del: {
                                                app.askConfirm(title: "Delete \(p.name)?",
                                                               body: "It comes off your saved places. Anything already on today's route stays where it is.",
                                                               label: "Delete", cancelLabel: "Keep it") { app.deletePlace(p.id) }
                                            })
                                        if p.id != app.places.last?.id { Rectangle().fill(DS.Color.hairline2).frame(height: 1) }
                                    }
                                }
                                .glass(DS.Radius.card)
                            }
                        }
                    }.padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 24)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Backdrop()).cdNight(app.nightWatch)
    }

    private func row(icon: String, title: String, sub: String,
                     add: @escaping () -> Void, del: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Button(action: add) {
                HStack(spacing: 12) {
                    Image(systemName: icon).font(.system(size: 14)).foregroundColor(DS.Color.unknown).frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(DS.sans(15, .bold)).foregroundColor(DS.Color.data).lineLimit(1)
                        Text(sub).font(DS.mono(10)).foregroundColor(DS.Color.unknown).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundColor(DS.Color.unknown)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button(action: del) {
                Image(systemName: "trash").font(.system(size: 13, weight: .semibold)).foregroundColor(DS.Color.critical)
                    .frame(width: 40, height: 40)
            }.buttonStyle(.plain).accessibilityLabel("Delete \(title)")
        }
        .padding(.horizontal, 13).padding(.vertical, 11)
    }
}

// MARK: - Pay (the driver's own earnings calculator)

struct PayScreen: View {
    @EnvironmentObject private var app: AppModel
    @State private var rate = "0.62"
    @State private var basis = "Per mile"
    private let bases = ["Per mile", "Per hour", "Per stop"]
    var body: some View {
        VStack(spacing: 0) {
            SubHeader(title: "Pay")
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Your numbers stay on this phone. JRI uses them only to estimate what a day earns — it never sends them anywhere.")
                        .font(DS.sans(13)).foregroundColor(DS.Color.unknown).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("HOW YOU'RE PAID").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                        HStack(spacing: 8) {
                            ForEach(bases, id: \.self) { b in
                                Button { withAnimation(DS.Motion.settle) { basis = b } } label: {
                                    Text(b).font(DS.sans(13, .heavy)).foregroundColor(basis == b ? DS.Color.data : DS.Color.unknown)
                                        .padding(.horizontal, 14).padding(.vertical, 10)
                                        .segmentGlass(Capsule(), selected: basis == b)
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("RATE").font(DS.mono(9, .bold)).tracking(9 * 0.16).foregroundColor(DS.Color.label)
                        HStack(spacing: 8) {
                            Text("$").font(DS.sans(20, .black)).foregroundColor(DS.Color.data)
                            TextField("0.00", text: $rate).font(DS.sans(20, .black)).foregroundColor(DS.Color.data).keyboardType(.decimalPad).textFieldStyle(.plain)
                        }.padding(14).glass(DS.Radius.card)
                    }
                    JRIButton("Save pay", icon: "checkmark", kind: .primary, state: .ready, size: .large) {
                        app.payRate = Double(rate) ?? app.payRate; app.payConfigured = true; app.go(.garage)
                    }
                }.padding(.horizontal, 20).padding(.top, 6)
            }
            .scrollBounceBehavior(.basedOnSize)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Backdrop()).cdNight(app.nightWatch)
    }
}


// MARK: - Reminders (A1 + J5, decided — PAINT-DECIDED.swift §3 / canvas turn 12)
//
// A page like Pay and Places: SubHeader, the one explanatory line, then the rows. It MAY scroll —
// that is the whole point of moving the growing list off a fixed Garage page.
struct RemindersScreen: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SubHeader(title: "Reminders")
            // THE ONE SURVIVING SENTENCE, and it survives here rather than in the Garage. It is not
            // describing a control he already understands — it is telling him a behaviour exists that
            // he cannot otherwise discover, and thresholds are the one thing in this app that act on
            // their own. COPY IS JAMES'S; this is a candidate in the ruled shape.
            Text("JRI speaks up when your day slips. Every reminder starts with a sensible number — move it if it doesn't fit how you run.")
                .font(DS.sans(12.5)).foregroundColor(DS.Color.unknown).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24).padding(.bottom, 14)
            VStack(spacing: 0) {
                reminderRow("Running late", "How far past target before JRI says so",
                            "\(Thresholds.value(ruled: .runningLate)) min") { app.dayModal = .lateThreshold }
                // TOO MUCH DWELL — ruled to exist, NOT SHIPPED. ThresholdKind.dwell.shippedDefault is
                // nil by construction, so there is no number to draw. James names it, then this is one
                // more row and nothing else in this room moves.
            }
            .padding(.horizontal, 24)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Backdrop()).cdNight(app.nightWatch)
    }

    /// A reminder says what it does under its own name — in the room, where there is height, and
    /// never on the Garage page.
    private func reminderRow(_ title: String, _ what: String, _ value: String,
                             _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 15) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(DS.sans(16, .semibold)).foregroundColor(DS.Color.data)
                    Text(what).font(DS.sans(12)).foregroundColor(DS.Color.unknown).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(value).font(DS.mono(12, .bold)).foregroundColor(DS.Color.data)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                    .foregroundColor(DS.Color.label)
            }
            .padding(.vertical, 14).padding(.horizontal, 2).contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(DS.Color.hairline2).frame(height: 1) }
        }.buttonStyle(.plain)
    }
}
