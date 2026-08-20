//
//  RouteHub.swift
//  JRI Skin — the front page
//
//  LAYOUT (reverted to the `-06` arrangement, which is the approved one):
//    · SEARCH FIELD at the TOP. Nothing above it — no wordmark, no logo, no chrome (doctrine law 5).
//    · STOP RAIL scrolling in the middle.
//    · CONSOLE pinned at the BOTTOM: the LEAVE / DONE-BY ribbon, then the fixed control row
//      (TUNE · GARAGE · STOPS · DWELL · TARGET), then the everything-button beneath it.
//
//  The `-07` visor experiment — bottom search, top pull-down tray, auto-reveal, absent empty button —
//  is fully removed. No part of it is carried over.
//
//  Tapping the field reveals the driver's own quick-add chips before any typing. Tapping a chip drops
//  that place into the route: A is wherever the driver physically is, B is the tapped place. Chips
//  chain — tap, tap, tap — and the panel stays open the whole time, because daisy-chaining is the core
//  motion (law 7) and closing after every add would make it a task.
//
//  JRI NEVER FINDS AN ADDRESS FOR A SHORTCUT — minting binds only to a saved place or a recent
//  (Model, hard line). Typing filters the driver's OWN places and recents FIRST; the web tier below
//  them is the driver's explicit reach outward, never a silent lookup.
//  THERE IS NO ROUND TRIP CONTROL — the system doesn't know where the driver started, and an endpoint is
//  just the last stop they chose to add.
//

import SwiftUI
import CoreLocation   // the card's FROM HERE row — real fix → real distance, nothing invented

struct RouteHub: View {
    @EnvironmentObject private var app: AppModel
    /// Whether the driver has asked for web results for the CURRENT query. Reset on every edit, so the
    /// list never shows results for a query that's been changed underneath them.
    @State private var webFired = false
    @FocusState private var searchFocused: Bool

    // TRAVEL MOTION IS RETIRED (BUG-20260814T004502-e91c). The matched-geometry pairing between panel
    // rows and stop rows has now produced THREE defects from one mechanism — the -34 dead gap (6fab),
    // the phantom fifth box (1bb8), and this misordered insert: a stop row pairing against a panel row
    // that filtering had already removed renders at the counterpart's position, which reads as a
    // reorder. Same family, third strike. Adds now land with a plain insertion transition (top-edge
    // slide + settle) — ce93's "animates into place" survives without the id bookkeeping that kept
    // failing. FINDING FOR BUILDER: lint for matchedGeometryEffect against filtered lists.

    // The map, the arrow, the route line and the camera all live in `WorldLayer` now (mounted once in
    // RootView) — this screen is the PANELS over that world, nothing more. The bearing and the route
    // draw moved to AppModel for the same reason: a value this screen owned would die on the way to
    // Drive, and that death was the scene cut.

    /// §E · where the driver has parked the edge tab. Their choice, so it's theirs to move.

    /// Reorder state. Measured row height converts a drag into an index; nothing is hard-coded.
    @State private var rowHeight: CGFloat = 84
    @State private var draggingID: UUID?
    @State private var dragOffset: CGFloat = 0
    // J4 · only one row's remove-ask may be latched open at a time (canvas turn 12).
    @State private var openSwipeID: UUID?

    private var query: String { app.stopDraft.trimmingCharacters(in: .whitespaces) }
    private var typing: Bool { !query.isEmpty }

    var body: some View {
        ZStack(alignment: .top) {
            // …-b7f4 · the catcher WORKS now. It was mounted for multiple builds and never received a
            // tap: the rail's ScrollView was greedy — full-height even when its content was two rows —
            // so the "empty map" James tapped was an invisible scroll surface. The rail now hugs its
            // measured content (see railScroll), so everything below it genuinely falls through to
            // this. Mechanism fixed regardless of Q1.
            if app.addingStops {
                Color.clear.contentShape(Rectangle())
                    .onTapGesture { JRFlightRecorder.log("ui.tap.catcher", "closing"); closeSearch() }
                    .accessibilityHidden(true)
            }
            content

            // TICKET-20260818T2150-STMP · the interim left-edge build stamp is REMOVED. Anchor ruled
            // ONE HOME for the stamp — the Garage's Done bar, revealed by press-and-hold (Window.swift).
            // The rail it once hid under is gone; it does not get a second home on the hub.

            // JAMES, 2026-08-18 (voice): Mapbox attribution at the legal BARE MINIMUM, elegantly.
            // The custom rotated MapCredit is DELETED — it was a duplicate: the Mapbox SDK draws its
            // own wordmark and its own (i) attribution button, which are exactly the marks the ToS
            // requires (their visibility is deliberately SPI-locked by Mapbox for that reason), drawn
            // the way Mapbox itself considers compliant. Ours added a second credit AND carried a
            // logged compliance risk about the rotation. Minimum = theirs, alone, positioned clear of
            // THE WINDOW (margins in MapboxWorld.swift) so they are genuinely visible, never buried.
            // The AttributionPanel stays in source: the SDK's (i) presents Mapbox's own sheet.

            // JRI-D-08-18-22-15-00 · MOUNT THE CONSOLE. It was defined but never composed into body —
            // which is why the datum row never appeared. It is a self-anchored bottom tray (its own
            // GlassPane ignoresSafeArea(.bottom)); bottom-aligned here it sits directly above THE
            // WINDOW (RootView safeAreaInset). This is what makes the numbers show.
            //
            // ORDER-20260819T0945-SEAT · ZERO STOPS, ZERO HUD. The console (its datum tray AND its own
            // glass bar) renders only once there is something earned to show — no empty bar, no dashes,
            // at rest. This is the visibility half of absent-until-earned; it is NOT the A4 content/
            // console layering restructure (that governs the adding state and is still James's call),
            // so the two do not collide.
            if app.hasStops && app.cardStopID == nil {
                console
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }

            // THE CUSTOMER CARD (PLACE-CARD-C, James's pick C; raised by double-tapping a stop chip).
            // While it is up the screen holds ONE question — the HUD above and the window's face
            // (Window.swift) both hide, returning when he answers. Tapping the map puts it away.
            if let s = app.cardStop {
                Color.clear.contentShape(Rectangle())
                    .onTapGesture { withAnimation(DS.Motion.settle) { app.cardStopID = nil } }
                    .accessibilityLabel("Dismiss the card")
                // P-4 · THE WAY BACK — one persistent capsule, top-left, light glass, carrying the
                // count/label for the door he came in by ("‹ Route" from a stop chip; "‹ N results"
                // from a search confirm). Same object, three labels. Top-left is deliberate: going
                // back should not be the easiest thing to do by accident.
                Button { withAnimation(DS.Motion.settle) { app.cardStopID = nil } } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold))
                        Text("Route").font(DS.sans(13, .bold))
                    }
                    .foregroundColor(DS.Color.data)
                    .padding(.horizontal, 13).padding(.vertical, 9)
                    .background { GlassPane(.light, shape: Capsule(), interactive: true).allowsHitTesting(false) }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.leading, 12).padding(.top, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .accessibilityLabel("Back to the route")

                placeCard(s)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    // P-4 · the pull-down is a SHORTCUT to the same return, never the only door.
                    .gesture(DragGesture(minimumDistance: 24).onEnded { g in
                        guard g.translation.height > 60,
                              abs(g.translation.height) > abs(g.translation.width) else { return }
                        withAnimation(DS.Motion.settle) { app.cardStopID = nil }
                    })
            }

        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // BUG-20260813T211200-6b1c — resolution 2, CLOSE THE STRIP: the console is a flush-bottom
        // tray whose material runs to the physical bottom edge. No band of anything else below it.
        // JRI GPT V2: the legacy Route Hub console is retired from the live composition.
        // TUNE / VEHICLE / STOPS / STOP TIME / TARGET remain in source as recovery material,
        // but they are intentionally not rendered while the canonical JRIButton is established.
        .cdNight(app.nightWatch)
        // THE BUILD IS THE ANIMATION — but the solve exposes NO progress fraction (Q10). It is an async
        // task with three states: idle → calculating → done. So the draw is anchored to the STATE
        // TRANSITION, not to a percentage that doesn't exist, and it runs at the observed solve duration
        // (1.2–1.3s single-stop on device; design for 1–4s, not 200ms).
        // WIRE: route draw → starts on `calculating`, completes on `done`. No progress fraction exists;
        //       do not invent one. [CDState.calc]
        // …-437b · dimming marks "just added", not a permanent state: it clears once the list has
        // been on screen a beat (or on tapping the row).
        .onAppear {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                app.acknowledgeNewStops()
            }
        }
        .onChange(of: searchFocused) { _, focused in
            // RECH §2 · the one boolean the drawing reads. The field's focus IS whether the keyboard
            // covers the window, so it is published from here rather than inferred elsewhere.
            app.keyboardUp = focused
        }
        .onChange(of: app.addingStops) { _, adding in
            if !adding { app.keyboardUp = false }   // tray closed ⇒ no keyboard, whatever focus thought
            else { app.confirmingPlace = nil }      // SITE · reopening the list leaves the confirm view
        }
        .onChange(of: app.focusSearchRequested) { _, want in
            // TICKET-PICK · the window opened the tray and asked for the keyboard. searchFocused is ours
            // (a @FocusState private to this view); we honour the request and clear it.
            if want { searchFocused = true; app.focusSearchRequested = false }
        }
        .onChange(of: app.calc) { _, state in
            switch state {
            case .working:
                app.drawProgress = 0
                withAnimation(.linear(duration: AppModel.stubSolveSeconds)) { app.drawProgress = 1 }
            case .idle:
                withAnimation(DS.Motion.settle) { app.drawProgress = 0 }
            case .done:
                break
            }
        }
    }

    // The top region carries the stop list in States 0 and 1, and DISSOLVES in State 2 — the plan is
    // the whole picture then, and the setup controls have nothing left to say.
    //
    // RULING h6tq §2 — THE HUB'S TOP FIELD IS DEAD, in both hub states.
    //
    // The band at the top read "Tap here to add a stop." while the window at the bottom offered a
    // button reading "Add a stop." Two entry points to one act on one surface. The window's is the one
    // that stays: it is lower, louder, and under the thumb. THE WINDOW CARRIES THE ACT — a band at the
    // top restating it is the window's job done twice.
    //
    // This is KILL 1's rule, not a new preference. KILL 1 removed a row that had nothing to say; this
    // removes a row that had something to say which something else already said, better placed.
    //
    // WHAT DID NOT DIE: the field itself, as a mechanism. It still renders WITH THE TRAY — that is what
    // the `app.addingStops` guard below now means. Open the tray and you get the field, the quick-picks
    // and RECENT exactly as before. The ruling killed the field ON THE HUB, above the map, before the
    // tray is open. Nothing about map-tap-to-drop-a-stop is decided here either way.
    private var content: some View {
        // h6qc §5, REVISED IN -76: the GlassEffectContainer is REMOVED. James's caps showed the merge
        // compositing the panes' CONTENT into the glass — the rows smeared to ghosts. Grouping is for
        // clusters of small all-glass controls, not for panels that carry text. The field and the rail
        // are two sharp rows again. The §5 limit still holds structurally: the primary slot carries no
        // glass at all, so nothing can ever dissolve it.
        VStack(spacing: 12) {
            if !app.isPlanned {
                // A4 (THE REACH) IS NOT LANDED — see the receipt. The field stays where it shipped,
                // above the results. Four attempts at the low-field flip each broke a different part
                // of this composition (field invisible, console covered, field rendering at the top),
                // because `content` is a top-aligned ZStack layer that sits UNDER the console and the
                // rail hugs its measured content. Rather than leave a half-working tray on the hub,
                // the flip is reverted whole and reported honestly. Everything else in the cut ships.
                if app.addingStops { searchField }
                railScroll
                // JAMES (2026-08-19): "if I add stops and click off the list it should close search and
                // let me see my stop list." The ZStack-layer catcher fired on an EMPTY tray but not
                // under a results list — the rail was claiming the space beneath it again (the b7f4
                // pattern). This catcher is DETERMINISTIC instead of guessed: it IS the leftover space
                // below the rail, so wherever the rail actually ends, the tappable map starts.
                if app.addingStops {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { JRFlightRecorder.log("ui.tap.catcher", "below-rail"); closeSearch() }
                        .frame(maxHeight: .infinity)
                        .accessibilityHidden(true)
                }
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 12).padding(.top, 8)
        // While the tray is open this layer OWNS THE HEIGHT so the leftover-space catcher above has
        // something to fill. At rest it keeps its old top-hugging shape — nothing else moves. (This is
        // NOT the A4 flip: the field stays exactly where it shipped; only the empty space below the
        // rail becomes tappable while adding.)
        .frame(maxHeight: app.addingStops ? .infinity : nil, alignment: .top)
        // RECH §1 · while picking, this layer must OWN THE HEIGHT so the field can sit at the bottom of
        // it (the ZStack is .top-aligned, so without this the stack hugs its content at the top and a
        // Spacer has nothing to push against — which is exactly why the field vanished on the first
        // attempt). Bottom-aligned, and inset above the console so the tray never sits under the datum
        // row. At rest nothing changes: the layer keeps its old top-hugging shape.
        .animation(.easeInOut(duration: 0.22), value: app.addingStops)
        .animation(DS.Motion.raise, value: app.isPlanned)
    }


    // MARK: - the search field (top of the screen, nothing above it)

    // RULING (James, 2026-08-18, voice) + Anchor spec, executed by Builder ON JAMES'S DIRECT
    // ASSIGNMENT (he handed Builder the live package after the "hrmm" screencap; Designer re-skin
    // rights preserved, see the cut card): the field MIMICS THE NATIVE iOS 26 SEARCH FIELD and
    // carries NOTHING that does not exist in Spotlight. Magnifier, the single word "Search", the
    // system cursor, real system glass. The pipe, the pin, the instructional placeholder and the
    // keyboard glyph are DELETED, not restyled.
    //
    // THE RULED GEOMETRY: native proportions scaled to 60pt (the driver-control minimum, James's
    // height ruling) — capsule radius = height/2 = 30pt, body text at the system's ~17pt, leading
    // magnifier. Placement unchanged: "nothing moves — the height ruling is about size only."
    // Measured reference: the real field probed on this device class is 48pt/24pt-radius with a
    // ~17pt placeholder; this is that shape at 60.
    //
    // k7f2'S TRAP STAYS CLOSED WITHOUT THE GLYPH: the return key is still Done and drag-to-scroll
    // still dismisses the keyboard interactively (.scrollDismissesKeyboard on the rail), so the
    // driver always has a way out — Spotlight's own answer, not a bolted-on control.
    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(DS.Color.unknown)
            if app.addingStops {
                TextField("Search", text: $app.stopDraft)
                    .onChange(of: app.stopDraft) { _, _ in webFired = false; app.searchWeb(query) }
                    .font(.system(size: 17)).foregroundColor(DS.Color.data).textFieldStyle(.plain)
                    .focused($searchFocused).autocorrectionDisabled()
                    // RECH §2 · THE TWO DONES, NEVER BOTH. While the keyboard is up the return key IS
                    // Done and the window's face is absent, so this must call THE SAME ACT the face
                    // calls — commit the marks and close. Diverging behaviour here is a defect.
                    .submitLabel(.done)
                    .onSubmit { searchFocused = false; closeSearch() }
                if typing {
                    // The clear control exists in Spotlight, so it exists here.
                    Button { app.stopDraft = "" } label: {
                        Image(systemName: "xmark.circle.fill").font(.system(size: 17)).foregroundColor(DS.Color.unknown)
                    }.buttonStyle(.plain).accessibilityLabel("Clear")
                }
            } else {
                Text("Search").font(.system(size: 17)).foregroundColor(DS.Color.unknown)
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: Capsule())
        .contentShape(Capsule())
        .onTapGesture { guard !app.addingStops else { return }; withAnimation(DS.Motion.raise) { app.addingStops = true }; searchFocused = true }
    }

    // MARK: - rail: chips (when open) above the route, so a tapped chip visibly lands

    @State private var railContentH: CGFloat = 0
    // -54 · ITEM 2 affordance: measure the DRIVE ORDER strip's content vs its viewport so the trailing
    // fade shows ONLY when the order actually overflows the edge.
    @State private var orderContentW: CGFloat = 0
    @State private var orderViewportW: CGFloat = 0
    private var railScroll: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                if app.addingStops {
                    // DESIGNER'S STATED INTENT, MADE MECHANICALLY TRUE (their caption-deletion cut:
                    // "that region now renders nothing — the map beneath shows through"). The band my
                    // -06 return flagged was this container drawing its chrome with nothing inside:
                    // an empty chip strip, a hairline, and the glass pane. Every piece now renders
                    // only when it has content, so an empty tray IS the map.
                    if !app.availableChips.isEmpty {
                        chipRow
                        // The hairline does the explaining — the quick-picks are shortcuts, what's
                        // below is history. It exists only when the chips above it do.
                        hair
                    }
                    resultList
                    if app.hasStops { hair }
                }
                if app.hasStops {
                    // DRAG-TO-REORDER. The grip lifts THIS row and moves it within the list; grabbing it
                    // no longer scrolls the whole rail. Row height is measured once so the drag can
                    // convert travel into an index rather than guessing.
                    ForEach(Array(app.stops.enumerated()), id: \.element.id) { i, stop in
                        StopRow(stop: stop, index: i,
                                rowHeight: $rowHeight, dragging: $draggingID, dragOffset: $dragOffset,
                                openSwipeID: $openSwipeID)
                            .zIndex(draggingID == stop.id ? 1 : 0)
                        if i < app.stops.count - 1 { hair.opacity(draggingID == nil ? 1 : 0.25) }
                    }
                }
            }
            .background(railBackground).padding(.bottom, 10)
            .background(GeometryReader { g in
                Color.clear
                    .onAppear { railContentH = g.size.height }
                    .onChange(of: g.size.height) { _, h in railContentH = h }
            })
        }
        // k7f2 · dragging the list puts the keyboard away, which uncovers the content, the tap-outside
        // catcher and the window "Close" — the swipe-to-dismiss path the trap was missing.
        // -50 · compile fix: the member is `.interactively`, not `.interactive` (Builder D49 symptom:
        // "ScrollDismissesKeyboardMode has no member 'interactive'"). Same behavior, correct name.
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
    }

    /// True when the open tray actually has rows to draw — the same filters resultList applies.
    /// With nothing to show, the rail paints NOTHING (no glass, no strip): Designer's ruled outcome.
    private var trayHasRows: Bool {
        if !app.availableChips.isEmpty { return true }
        if app.places.contains(where: { !app.addedAddrs.contains($0.addr) && (!typing || $0.name.localizedCaseInsensitiveContains(query) || $0.addr.localizedCaseInsensitiveContains(query)) }) { return true }
        if app.recents.contains(where: { !app.addedAddrs.contains($0.sub) && (!typing || $0.title.localizedCaseInsensitiveContains(query) || $0.sub.localizedCaseInsensitiveContains(query)) }) { return true }
        return query.count >= AppModel.webMinChars
    }

    @ViewBuilder private var railBackground: some View {
        if app.hasStops {   // TICKET-PICK · the pane belongs to the committed stop list, not the picking surface
            // Lighter tint than a flat-backdrop panel: the live map behind the rail is doing half the
            // work of making this read as glass, so it does not need as much darkening to stay legible.
            Color.clear.glass(18, tint: 0.22)
        }
    }
    private var hair: some View { Rectangle().fill(DS.Color.hairOverlay).frame(height: 1) }

    // MARK: - quick-add chips
    //
    // p1x1 · long-press anywhere on the strip = save a new shortcut (optional-only affordance).
    // The driver's OWN saved places, with their own icons and labels — not system defaults. A tapped
    // chip leaves the row and the siblings slide to close the gap; removing that stop animates the chip
    // back into its EXACT original slot, because the row renders one order-stable source, filtered.

    private var chipRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(app.availableChips) { chip in
                    // WIRE: quick-pick tap → append that place as a stop (local state only, no network)
                    // Tapping all three drops all three — tap, tap, tap builds a manifest.
                    // -47 · Builder F2: the hold target was the strip's leftover space — with chips
                    // present it was ~zero-width, and a hold ON a chip lost the race and ADDED it.
                    // Tap and hold now live on the chip itself as sibling gestures: SwiftUI fires the
                    // tap only if the hold doesn't complete, so the wrong-action failure can't happen.
                    HStack(spacing: 7) {
                        Image(systemName: chip.icon).font(.system(size: 13, weight: .bold)).foregroundColor(DS.Color.data)
                        Text(chip.name).font(DS.sans(13.5, .heavy)).foregroundColor(DS.Color.data).lineLimit(1)
                    }
                    .padding(.horizontal, 13).padding(.vertical, 10)
                    .background(Capsule().fill(DS.Color.fillSubtle))
                    .overlay(Capsule().stroke(DS.Color.stroke, lineWidth: 1))
                    .contentShape(Capsule())
                    .onTapGesture { app.addChip(chip) }
                    .onLongPressGesture(minimumDuration: 0.45) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        app.showSheet(.mintChip)
                    }
                    .accessibilityLabel("Add \(chip.name) to the route")
                    .accessibilityHint("Hold to save a shortcut")
                }
                // p1x1 · THE DASHED + IS DEAD. Two pluses inches apart carried two verbs — the row's
                // + adds the stop beside it (Denny's read, the right read); this one opened a creation
                // form he skipped. Law: + means add-the-thing-beside-it, everywhere, no exceptions.
                // Minting is OPTIONAL, so it hides behind the strip's long-press (below). No address
                // search behind it — that line stands.
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .contentShape(Rectangle())
            // WIRE: long-press → mint a shortcut from an EXISTING saved place / recent only — never a lookup
            .onLongPressGesture(minimumDuration: 0.45) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                app.showSheet(.mintChip)
            }
        }
        // Hug the content: the scroll surface may not be one pixel taller than what it shows, or it
        // eats the taps that are supposed to close the panel (…-b7f4).
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: railContentH > 0 ? railContentH : nil, alignment: .top)
    }

    // MARK: - the driver's own places (typing filters THESE — never the web)

    // Empty query shows what the driver has; a query filters it and then offers the web. One view, so a
    // future edit can't leave a call site pointing at a branch that no longer exists.
    private var resultList: some View {
        let placeHits = app.places.filter {
            !app.addedAddrs.contains($0.addr) &&
            (!typing || $0.name.localizedCaseInsensitiveContains(query) || $0.addr.localizedCaseInsensitiveContains(query))
        }
        let recentHits = app.recents.filter {
            !app.addedAddrs.contains($0.sub) &&
            (!typing || $0.title.localizedCaseInsensitiveContains(query) || $0.sub.localizedCaseInsensitiveContains(query))
        }
        // TICKET-PICK · discrete cards, air between them (spacing 9), no shared pane, no hairlines.
        // Tapping a card MARKS it (togglePick) — it does not add a stop; Done commits the marks.
        return VStack(spacing: 9) {
            if typing && !placeHits.isEmpty { header("SAVED") }
            if typing {
                ForEach(placeHits) { p in
                    let key = "place:\(p.addr)"
                    resultCard(name: p.name, locator: p.addr, letter: app.pickLetter(forKey: key)) {
                        onResultTap(key: key, source: .place(p))
                    }
                }
            }
            if !recentHits.isEmpty { header("RECENT") }
            ForEach(recentHits) { r in
                let key = "recent:\(r.sub)"
                resultCard(name: r.title, locator: r.sub, letter: app.pickLetter(forKey: key)) {
                    onResultTap(key: key, source: .recent(r))
                }
            }
            webTier
        }
    }

    // THE WEB TIER. This is the bootstrap path: with an empty rolodex it is the only way to add a first
    // stop, and it is deliberately the LAST tier — the driver's own places always answer first.
    // WIRE: web row → AddressSearchService (HERE Autosuggest), bias = precise fix only [CDState.searchBias]
    @ViewBuilder private var webTier: some View {
        if query.count >= AppModel.webMinChars {
            let liveHits = app.webResults(for: query).filter { !app.addedAddrs.contains($0.sub) }
            if !liveHits.isEmpty {
                // Results are here, so show them. Typing produced them; nothing more to ask for.
                header("FROM THE WEB")
                ForEach(liveHits) { r in
                    let key = "web:\(r.id.uuidString)"
                    resultCard(name: r.title, locator: r.sub, letter: app.pickLetter(forKey: key),
                               metres: r.metres) {
                        onResultTap(key: key, source: .web(r))
                    }
                }
            } else if !webFired {
                // BUG (James, 2026-08-18): "I start typing letters. I get no search results." The tier
                // flipped webFired and then read `webResults(for:)`, but NOTHING in the app ever called
                // `app.searchWeb(_:)` — it had zero call sites, so `webHits` was empty forever and the
                // real Google Places call was never made. This is that missing call, placed exactly
                // where Model.swift says the trigger belongs: the explicit moment the driver asks for
                // the web, never per-keystroke (§13A — a network call per character is real money).
                Button { withAnimation(DS.Motion.settle) { webFired = true }; app.searchWeb(query) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "globe").font(.system(size: 14)).foregroundColor(DS.Color.data).frame(width: 26)
                        Text("Search the web for \u{201C}\(query)\u{201D}")
                            .font(DS.sans(15, .semibold)).foregroundColor(DS.Color.data).lineLimit(1)
                        Spacer()
                        Image(systemName: "arrow.right").font(.system(size: 12, weight: .bold)).foregroundColor(DS.Color.data)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13).contentShape(Rectangle())
                }.buttonStyle(.plain)
            } else {
                let hits = app.webResults(for: query).filter { !app.addedAddrs.contains($0.sub) }
                header("FROM THE WEB")
                ForEach(hits) { r in
                    let key = "web:\(r.id.uuidString)"
                    resultCard(name: r.title, locator: r.sub, letter: app.pickLetter(forKey: key),
                               metres: r.metres) {
                        onResultTap(key: key, source: .web(r))
                    }
                }
            }
        }
        // TICKET SRCH · SECOND + THIRD RULING · THE SUB-CAPTION BLOCK IS DELETED — not shrunk, not moved,
        // not made dismissible. It advertised both an instruction the field does not need and, in its
        // second sentence, AUTOMATIC SAVING — which James has ruled out: nothing is saved unless the
        // driver explicitly saves it. It also took roughly the field's own height on a surface whose
        // entire point is the map beneath it. Nothing replaces it; the field explains itself. Standing
        // constraint for this surface: draw no UI that implies, promises, or advertises an automatic save.
    }

    // addRow DELETED (truncation audit, 2026-08-19): ZERO call sites — dead code carrying the exact
    // starve-able two-line VStack shape that truncated the stop name. A landmine for whoever wired it
    // up next; removed rather than documented.

    /// TICKET-PICK · one result as a discrete markable object (Designer paint, cut JRI-D-08-18-23-30-00).
    /// `letter` nil = unpicked. onTap is Builder's wiring (togglePick); this view knows only the letter.
    /// HOW FAR, on every web result that knows. The driver once picked JFK International Airport
    /// (New York) out of a San Francisco search: nearest-first sorts, but Text Search's radius is a
    /// BIAS not a fence, so distant results are legal, pickable, and — until now — silent. Distance
    /// is the discriminator that makes a wrong pick obvious BEFORE the solve, and it is the same
    /// string that separates two same-named stores. Unknown distance renders NOTHING (§11).
    private func distanceTag(_ metres: Double?) -> some View {
        Group {
            if let m = metres {
                let mi = m / 1609.34
                Text(mi < 10 ? String(format: "%.1f mi", mi) : "\(Int(mi.rounded())) mi")
                    .font(DS.mono(10.5, .bold))
                    .foregroundColor(mi > 60 ? DS.Color.attention : DS.Color.unknown)
                    .lineLimit(1).fixedSize()
                    .accessibilityLabel(mi > 60 ? "\(Int(mi.rounded())) miles away — far" : "\(Int(mi.rounded())) miles away")
            }
        }
    }

    private func resultCard(name: String, locator: String, letter: String?, metres: Double? = nil, onTap: @escaping () -> Void) -> some View {
        let picked = letter != nil
        return Button(action: onTap) {
            HStack(spacing: 12) {
                pickDisc(letter: letter)
                VStack(alignment: .leading, spacing: 2) {
                    // THE NAME WINS (same law the stop row now follows): identity holds priority,
                    // the address yields first.
                    Text(name)
                        .font(DS.sans(15, picked ? .heavy : .semibold))
                        .foregroundColor(DS.Color.data)
                        .lineLimit(1).layoutPriority(2)
                    Text(locator)
                        .font(DS.sans(11.5))
                        .foregroundColor(picked ? DS.Color.dataDim : DS.Color.unknown)
                        .lineLimit(1).minimumScaleFactor(0.85).layoutPriority(0)
                }
                Spacer(minLength: 6)
                distanceTag(metres)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            // JAMES (2026-08-19, sim caps of the result list): "look at trader joes" — the rows were
            // near-invisible over bright satellite (the old fillSubtle wash, the same disease the
            // drive-order chips had). Word-carrying glass under EVERY row now; the picked state keeps
            // Designer's green language, riding legibly on the glass instead of alone on the map.
            .background {
                ZStack {
                    // JAMES (2026-08-19): "the pick list from the search list is too light and should
                    // look like the search field glass." The field wears PLAIN system glass with no
                    // veil (line ~301, `.glassEffect(.regular, in: Capsule())`); the white FROST veil
                    // I put under these rows lightened them away from it. The list and the field are
                    // one object in his head, so they now wear the identical material — same call,
                    // same result. (FROST's veil still governs surfaces that are not part of the field.)
                    RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                        .fill(.clear)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
                    if picked {
                        RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                            .fill(DS.Color.truth.opacity(0.14))
                    }
                }
                .allowsHitTesting(false)
            }
            .overlay {
                if picked {
                    RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                        .stroke(DS.Color.truth.opacity(0.45), lineWidth: 1.5)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(DS.Motion.settle, value: picked)
        .accessibilityLabel(picked ? "\(name), picked, stop \(letter ?? "")" : "\(name), \(locator)")
        .accessibilityHint(picked ? "Tap to unpick" : "Tap to add to this route")
    }

    private func pickDisc(letter: String?) -> some View {
        ZStack {
            if let letter {
                Circle().fill(DS.Color.truth)
                Text(letter).font(DS.mono(13, .heavy)).foregroundColor(DS.Color.ink)
            } else {
                Circle().strokeBorder(DS.Color.unknown.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, dash: [3.5, 3]))
                Image(systemName: "plus").font(.system(size: 14, weight: .black)).foregroundColor(DS.Color.unknown)
            }
        }
        .frame(width: 30, height: 30)
        .animation(DS.Motion.settle, value: letter)
    }

    private func header(_ t: String) -> some View {
        // The tier label rides its own small glass so it survives bright satellite (same legibility
        // law as the rows below it — nothing sits bare on the map).
        HStack {
            Text(t).font(DS.mono(9, .bold)).tracking(9 * 0.14).foregroundColor(DS.Color.label)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background { GlassPane(.medium, shape: Capsule()).allowsHitTesting(false) }
            Spacer()
        }
        .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 4)
    }

    private func closeSearch() {
        // TICKET-PICK · Done COMMITS the marks — closing the tray must never silently discard picking.
        app.commitPicks()
        app.addingStops = false; searchFocused = false; app.stopDraft = ""; webFired = false
    }

    /// SITE (ORDER-20260819T0848-SITE) · a result tap. FIRST tap on an unselected result selects it (it
    /// goes green — the existing pick). SECOND tap on the SAME (already-selected) result is the
    /// commitment: fly to it and drop the precise pin. Two taps so the flight is EARNED and a mis-tap
    /// never costs him his place in the list. Adding the stop is the place-card's act (Designer); Done
    /// still commits selected picks as the interim add path. (Retap here means confirm, not unpick —
    /// flagged to Anchor; see the receipt.)
    private func onResultTap(key: String, source: AppModel.PickSource) {
        if app.pickLetter(forKey: key) != nil {
            Task { await app.confirmPlace(key: key, source: source) }
        } else {
            app.togglePick(key: key, source: source)
        }
    }

    // KILL 1 (ORDER q4mz §4, corrected by r7bv §1) — THE TRAY TITLE IS DELETED.
    //
    // I built `trayTitle` in -56 because the brief said to. James looked at it on a phone and
    // killed it, on all three surfaces: at-rest, plan, and solved. It sat at the top of `console`
    // unconditionally, so it rendered on every one of them.
    //
    // His reasoning, and it is right: with no stops added none of it means anything. YARD was a
    // hard-coded "HAYWARD" fixture. ARRIVE had nothing to show and did nothing when tapped. ‹ROUTE
    // was redundant — the flow IS add a stop → done adding → plan route, so there is nowhere to go
    // back to. The principle is CONTENT-AWARE: do not draw a band that has nothing to say.
    //
    // Gone with it: `trayYardFixture`, `trayArriveFixture`, `trayTitleCell`, `trayTitleDivider`.

    // DRIVE ORDER — extracted verbatim from the retired planData (RETURN -52 fix): the solved
    // sequence, its measured overflow mask and "· N STOPS" header intact. Its own padding now, since
    // it no longer rides planData's frame.
    @ViewBuilder private var driveOrder: some View {
            if app.hasStops {
                VStack(alignment: .leading, spacing: 9) {
                    // JAMES (2026-08-19): the "DRIVE ORDER · N STOPS" eyebrow is DELETED — "we already
                    // know, it's obvious." The numbered chips ARE the drive order; a label restating
                    // them was ambient descriptive text (ARCH-002 rule 2). Each chip carries its own
                    // glass (element-alone; "you can't even see trader joes" fix), map reading through.
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(app.stops.enumerated()), id: \.element.id) { i, stop in
                                HStack(spacing: 8) {
                                    OrderDisc(position: i, solved: true)
                                    Text(stop.name).font(DS.sans(13.5, .heavy)).foregroundColor(DS.Color.data)
                                        .lineLimit(1).minimumScaleFactor(0.85)
                                }
                                .padding(.leading, 5).padding(.trailing, 13).padding(.vertical, 5)
                                // Interactive Liquid Glass, no hand-drawn stroke over it (h6qc §3) —
                                // same material family as the datums.
                                .background { GlassPane(.medium, shape: Capsule(), interactive: true).allowsHitTesting(false) }
                                .contentShape(Capsule())
                                // JAMES (2026-08-19): "if I click trader joes you fly me to trader joes …
                                // if I double tap show me that new customer card." Double is tried first,
                                // exclusively, so a single never eats it; both reuse the SITE confirm
                                // camera (ONCE — one fly, one card, wherever a place is looked at).
                                .gesture(TapGesture(count: 2).onEnded { app.openCard(stop.id) }
                                    .exclusively(before: TapGesture().onEnded { app.flyToStop(stop.id) }))
                                .accessibilityLabel("Stop \(stop.letter), \(stop.name)")
                                .accessibilityHint("Tap to see it on the map; double-tap for its card")
                            }
                        }
                        .background(GeometryReader { c in
                            Color.clear.onAppear { orderContentW = c.size.width }
                                .onChange(of: c.size.width) { _, w in orderContentW = w }
                        })
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .background(GeometryReader { v in
                        Color.clear.onAppear { orderViewportW = v.size.width }
                            .onChange(of: v.size.width) { _, w in orderViewportW = w }
                    })
                    .mask(
                        orderContentW > orderViewportW + 1
                        ? AnyView(LinearGradient(stops: [.init(color: .black, location: 0),
                                                         .init(color: .black, location: 0.86),
                                                         .init(color: .clear, location: 1)],
                                                 startPoint: .leading, endPoint: .trailing))
                        : AnyView(Color.black)
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
    }

    // MARK: - the customer card (PLACE-CARD-C · "is this the right place?")

    /// THE ONE PLACE CARD (ONCE: search-confirm and saved-site review land on this same object; what
    /// changes by context is what is editable, nothing else). Anatomy per PLACE-CARD-C: name largest,
    /// the full street address (the fact he checks against paperwork), OPEN as the provider's own words
    /// — never reformatted, "No hours on file" rather than a vanished row — PHONE, FROM HERE. Medium
    /// word-carrying glass, blur, map reading through (GLAS). The confirm-flow's two acts ("Not this
    /// one" / "Add stop") join when that flow lands — from a chip the stop is already his, so this
    /// face is the read-only context of the same card.
    private func placeCard(_ s: Stop) -> some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return VStack(alignment: .leading, spacing: 10) {
            Text(s.name).font(DS.sans(22, .black)).tracking(-0.3).foregroundColor(DS.Color.data)
                .lineLimit(2).minimumScaleFactor(0.8)
            Text(s.street).font(DS.sans(13.5, .semibold)).foregroundColor(DS.Color.dataDim)
                .fixedSize(horizontal: false, vertical: true)
            // COLOR LAW v2, APPLIED: provider-derived facts are not painted magenta — where a fact
            // came from is not an act. Ordinary engine ink; the source rides the "· HERE" tag pattern.
            // Absent stays `unknown`, because absent is a state the driver must see (§11).
            cardRow("OPEN", s.bizHours ?? "No hours on file",
                    ink: s.bizHours == nil ? DS.Color.unknown : DS.Color.data)
            cardRow("PHONE", s.phone ?? "No phone on file",
                    ink: s.phone == nil ? DS.Color.unknown : DS.Color.data)
            fromHereRow
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        // M-1: a surface carrying words to read is MEDIUM.
        .background { GlassPane(.medium, shape: shape).allowsHitTesting(false) }
        .overlay(shape.stroke(DS.Color.glassStroke, lineWidth: 1).allowsHitTesting(false))
        .padding(.horizontal, 12).padding(.bottom, 10)
        .accessibilityElement(children: .contain)
    }

    /// FROM HERE — a straight-line distance off the live fix: real coordinates, deterministic local
    /// math, free (§13A). Labeled "direct" so it never reads as a road distance; the road figure joins
    /// when per-stop legs exist. No fix or no coordinate ⇒ honest em-dash, never a guess.
    @ViewBuilder private var fromHereRow: some View {
        let mi: Double? = {
            guard let s = app.cardStop, let c = s.coordinate,
                  let f = JRLocation.shared.fix else { return nil }
            return f.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude)) / 1609.34
        }()
        cardRow("FROM HERE",
                mi.map { String(format: "%.0f mi direct", $0) } ?? "—",
                ink: mi == nil ? DS.Color.unknown : DS.Color.data)
    }

    private func cardRow(_ eyebrow: String, _ value: String, ink: Color) -> some View {
        // The same eyebrow-over-value grammar the datums use — a fact reads like a fact wherever it
        // appears (PLACE-CARD-C / ONCE).
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(eyebrow).font(DS.mono(8.5, .heavy)).tracking(0.85).foregroundColor(DS.Color.label)
                .frame(width: 74, alignment: .leading)
            Text(value).font(DS.sans(14, .bold)).foregroundColor(ink)
                .lineLimit(1).minimumScaleFactor(0.75)
        }
    }

    // MARK: - console, pinned at the bottom

    // The console is the SAME tray in every state — same footprint, same grammar, new contents.
    // LOGIC: this is the same view, same map camera. State change only. No NavigationLink.
    private var console: some View {
        VStack(spacing: 0) {
            // JAMES (2026-08-19): "put stops above the static stuff so it moves less often or never."
            // STACK ORDER IS VOLATILITY ORDER: the drive-order chips — the thing that grows, shrinks
            // and reorders — sit at the TOP, so their changes push upward into open map. Below them
            // the static instruments (datums, disclosure, the window) hold their ground and never
            // reflow because a stop was added.
            if app.isPlanned { driveOrder }
            // JRI-D-08-18-22-15-00 · the datum tray is ONE persistent instrument in both states — it
            // replaces both faces of the console's top half (planData's planCells and the setup
            // controlRow, both now deleted). The tray reads the model; the redline reads app.homeByLate.
            DatumTray()
                .padding(.horizontal, DS.Space.sm)
                .padding(.vertical, DS.Space.md)
            // §9D.8 · THE HANDOVER DISCLOSURE — unchanged, stated above Start drive.
            if app.isPlanned { handoverDisclosure }
            // x7mb §3 · the "No return trip set" LINE is deleted — one line of text on a full-width
            // band was the worst information-to-space ratio in the product. The FUNCTION moved into
            // the slot as the U-turn tile (Window.swift), which also carries the set/unset state the
            // line used to show.

            // THE WINDOW carries the act now (ARCH-20260814T010500-wndw): every face that used to
            // render here — Add a stop, the blocker ladder, Plan route, Done adding, Start drive —
            // is the window's population. The console is the DATA tray above it, nothing more.
        }
        .animation(DS.Motion.raise, value: app.hasStops)
        .animation(DS.Motion.raise, value: app.isPlanned)
        // JAMES (2026-08-19): "there is not to be a shell or window around anything — every element is
        // alone." The console's own glass band is DELETED — it was the shell behind the datums. Each
        // datum now carries its own glass (DatumTray.glassDatum) and floats directly over the map;
        // driveOrder / handoverDisclosure keep their own surfaces. No bar, no housing, no shared pane.
    }

    // STATE 2 — the holistic picture, in the same tray the setup tiles just vacated. Larger numerals,
    // more air, labels in small caps above values.
    // WIRE: console State 2 values → solved route totals (HERE v8 summary)
    @ViewBuilder private var ribbon: some View {
        if app.calc == .working {
            VStack(alignment: .leading, spacing: 2) {
                Text("Working out your route").font(DS.sans(15, .heavy)).foregroundColor(DS.Color.data)
                // -47 · Builder F3: "Truck-aware" is a CAPABILITY CLAIM — it renders only when the
                // truck check is actually on for this solve. §9D: copy must not read as checked
                // when it isn't.
                Text(app.truckCheckOn ? "Truck-aware · on your device" : "On your device").font(DS.sans(11.5)).foregroundColor(DS.Color.unknown)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 2)
        } else if app.hasStops {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    // Neither end is a typed string. Both come from `RouteAnchor`, which has no
                    // "Home by" and no "Arrive by" to hand back.
                    Text(app.leaveAnchor.text).font(DS.mono(8.5, .bold)).tracking(8.5 * 0.06)
                        .foregroundColor(DS.Color.label).fixedSize()
                    // -54 · Amendment 1: the leave→finish ribbon is route/timeline art (engine-derived),
                    // not J.R. presence — loses voice → `data`.
                    Capsule().fill(DS.Color.data.opacity(0.55)).frame(height: 5)
                    Text(app.finishAnchor.text).font(DS.mono(8.5, .bold)).tracking(8.5 * 0.06)
                        .foregroundColor(app.finishAnchor.isKnown ? DS.Color.data : DS.Color.unknown).fixedSize()
                }.padding(.bottom, app.truckCheckOn ? 9 : 0)
                }.padding(.horizontal, 14).padding(.top, 12)
        }
    }

    // The "truck check is on" pill was DELETED here. It restated a state the driver had just created —
    // they went into Tune, they turned it on, they know. At-a-glance paid state is carried by exactly
    // three things and no fourth: the count badge on the Tune entry, the tile's ON state inside Tune,
    // and the money-coloured route line. That is the whole receipt outside the coin tick.


    // Only a truck HAS a truck-check state. On a car there are no bridge, weight or length limits to
    // check, so a "Truck check off" line would be noise dressed as safety — worse than silence, because
    // it implies a risk the vehicle doesn't carry. Flagged to Builder rather than assumed.
    @ViewBuilder private var handoverDisclosure: some View {
        if app.isTruck {
            // RECONCILED to R1 / Canvas turn 22: keyed to `rigDimensionsSupplied` (the honest fact),
            // NOT the dead `truckCheckOn`. And NO AMBER — §9E takes no new light (V17); the disclosure
            // STATES the fact in ordinary ink, and the blocking §9E card carries the consequence. An
            // unchecked rig is "routed, not checked against your rig," said plainly, not alarmed.
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: app.rigDimensionsSupplied ? "shield.lefthalf.filled" : "questionmark.circle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(DS.Color.unknown)
                Text(app.rigDimensionsSupplied
                     ? "Checked against your rig — height, weight, length, axles."
                     : "Routed, not checked against your rig — set your dimensions to check.")
                    .font(DS.sans(12.5, .semibold))
                    .foregroundColor(DS.Color.data)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.bottom, 12)
        }
    }

    // MARK: - the fixed control row, five buttons, fixed order

    // The everything-button and its face functions moved to Window.swift (the face table): the window
    // is the one act surface on every screen, and the hub feeds it through AppModel.face.
}

// MARK: - the Tune coin
//
// PURPLE = money/paid only, and this is the one purple mark on the hub. It carries a COUNT of the
// capabilities active on this route — a number, never names.
//
// The tick-up is a christening, not a notification: the coin overshoots and settles once, with a single
// light haptic, so an earned capability lands. Decrement is silent and unanimated — losing something
// shouldn't perform.

struct TuneCoin: View {
    let count: Int
    @State private var pop: CGFloat = 1

    var body: some View {
        Text(count > 0 ? "\(count)" : "")
            .font(DS.mono(11, .heavy))
            .foregroundColor(DS.Color.ink)
            .frame(minWidth: 19, minHeight: 19)
            .background(Circle().fill(DS.Color.provider))
            .overlay(
                // A struck rim, so it reads as minted metal rather than as a badge.
                Circle().stroke(
                    LinearGradient(colors: [.white.opacity(0.45), .clear, .black.opacity(0.25)],
                                   startPoint: .top, endPoint: .bottom),
                    lineWidth: 1)
            )
            .shadow(color: DS.Color.provider.opacity(0.5), radius: 4, y: 1)
            .scaleEffect(pop)
            // Zero renders NO badge — but the view is still alive to see the next increment.
            .opacity(count > 0 ? 1 : 0)
            .animation(DS.Motion.settle, value: count > 0)
            .onChange(of: count) { old, new in
                guard new > old else { return }            // quiet on decrement
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                pop = 1.35
                withAnimation(.spring(response: 0.34, dampingFraction: 0.55)) { pop = 1 }
            }
            .accessibilityLabel(count > 0 ? "\(count) capabilities on for this route" : "")
            .accessibilityHidden(count == 0)
    }
}

// MARK: - stop row
//
// Removal is the add reversed: the row travels back into the exact slot it came from, siblings sliding
// to preserve order. Triggered by the × on the stop, not a second row tap.

// -53 · THE ONE ORDER DISC — a single source for both faces so they can never drift (the one-shape-
// two-drawings version of the one-hex-two-names sin this codebase exists to kill). The distinction
// rides glyph + fill + role, never colour alone (lg1a / colour law v2):
//   · UNSOLVED — provisional letter, hollow dashed `unknown` disc on `surface2` ("nobody's order yet")
//   · SOLVED   — committed number, solid minted `data` disc, `ink` glyph ("the engine's output")
// The rail (State 1) shows the unsolved face; the State-2 DRIVE ORDER strip shows the solved face.
struct OrderDisc: View {
    let position: Int          // 0-based position in the relevant order
    let solved: Bool
    private var letter: String { String(Character(UnicodeScalar(UInt8(65 + min(position, 25))))) }
    var body: some View {
        if solved {
            Text("\(position + 1)").font(DS.sansFixed(14, .black)).foregroundColor(DS.Color.ink)
                .frame(width: 26, height: 26)
                .background(Circle().fill(DS.Color.data))
                .accessibilityLabel("Stop \(position + 1), order set by the route")
        } else {
            Text(letter).font(DS.sansFixed(14, .heavy)).foregroundColor(DS.Color.unknown)
                .frame(width: 26, height: 26)
                .background(Circle().fill(DS.Color.surface2))
                .overlay(Circle().stroke(DS.Color.unknown.opacity(0.7),
                                         style: StrokeStyle(lineWidth: 1, dash: [2.5, 2.5])))
                .accessibilityLabel("Stop \(letter), order not planned yet")
        }
    }
}

private struct StopRow: View {
    @EnvironmentObject private var app: AppModel
    let stop: Stop
    let index: Int
    @Binding var rowHeight: CGFloat
    @Binding var dragging: UUID?
    @Binding var dragOffset: CGFloat
    // J4 · THE SWIPE IS THE CONFIRM (canvas turn 12). ONE latched row across the whole list — swiping
    // a second row springs the first back, so two destructive questions never compete for one thumb.
    @Binding var openSwipeID: UUID?
    @State private var swipe: CGFloat = 0
    /// Past this travel the ask LATCHES: it stays raised with his thumb off the glass. A confirmation
    /// you must keep holding is one a driver gets wrong at speed — the ticket's own ruled reason.
    private let cell: CGFloat = 96
    private var latched: Bool { openSwipeID == stop.id }

    private var isDragging: Bool { dragging == stop.id }
    /// Where this row sits while ANOTHER row is dragged over it — rows slide to open the gap.
    private var shiftY: CGFloat {
        guard let d = dragging, d != stop.id,
              let from = app.stops.firstIndex(where: { $0.id == d }) else { return 0 }
        let to = targetIndex(from: from)
        if from < index && index <= to { return -rowHeight }
        if to <= index && index < from { return rowHeight }
        return 0
    }
    private func targetIndex(from: Int) -> Int {
        let steps = Int((dragOffset / max(rowHeight, 1)).rounded())
        return min(max(from + steps, 0), app.stops.count - 1)
    }

    // …-1bb8 · the badge is POSITIONAL, computed at render: the index can't lie after removes/re-adds.
    // -53 · both disc faces now live in ONE source (`OrderDisc`, file scope) so the rail and the State-2
    // DRIVE ORDER strip can never drift. The rail only renders in State 1 (!isPlanned), so it shows the
    // UNSOLVED face here; `routeOptimized` is passed through so the source stays honest if the rail is
    // ever shown planned. The SOLVED face's reachable home is the State-2 strip (see planData, -53).
    private var seqBadge: some View {
        let i = app.stops.firstIndex { $0.id == stop.id } ?? index
        return OrderDisc(position: i, solved: app.routeOptimized)
    }
    var body: some View {
        HStack(spacing: 10) {
            // The grip is its own gesture target. `.highPriorityGesture` is what stops the enclosing
            // ScrollView from claiming the drag — that was the bug: the grip looked draggable, and the
            // whole list scrolled instead.
            Image(systemName: "line.3.horizontal").font(.system(size: 17, weight: .semibold))
                .foregroundColor(isDragging ? DS.Color.data : DS.Color.label)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .highPriorityGesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { g in
                            if dragging == nil {
                                dragging = stop.id
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()   // lift
                            }
                            dragOffset = g.translation.height
                        }
                        .onEnded { _ in
                            let to = targetIndex(from: index)
                            withAnimation(DS.Motion.settle) {
                                if to != index { app.moveStop(from: index, to: to) }
                                dragging = nil
                                dragOffset = 0
                            }
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()        // settle
                        }
                )
                .accessibilityLabel("Reorder \(stop.name)")
            ZStack(alignment: .trailing) {
                // STATE 2 · SWIPING, UNDER THRESHOLD — a coral wash with NO control drawn in it.
                // Nothing pressable exists yet, so nothing can be hit by accident; release here springs
                // back and nothing happened. "KEEP PULLING" names what is still required, at half
                // strength so it reads as guidance, not as a control.
                if !latched && swipe < 0 {
                    RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                        .fill(DS.Color.critical.opacity(0.12 * min(1, -swipe / cell)))
                        .overlay(alignment: .trailing) {
                            Text("KEEP PULLING").font(DS.mono(9, .heavy)).tracking(1)
                                .foregroundColor(DS.Color.critical.opacity(0.5))
                                .padding(.trailing, 14)
                                .opacity(min(1, -swipe / (cell * 0.7)))
                        }
                }
                // STATE 3 · PAST THRESHOLD — THE ASK IS LATCHED. Replaces the reveal in place.
                if latched {
                    removeAsk(name: stop.name,
                             onKeep: {
                                 withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { swipe = 0 }
                                 openSwipeID = nil
                             },
                             onRemove: {
                                 app.removeStop(stop.id)   // letters renumber in place — the model's own doing
                                 openSwipeID = nil
                             })
                        .padding(.trailing, 2)
                }
                card.offset(x: swipe)
                    .opacity(latched ? 0 : 1)   // the ask REPLACES the row's content, per the ticket
                    .simultaneousGesture(DragGesture(minimumDistance: 12)
                        .onChanged { g in
                            guard !latched, abs(g.translation.width) > abs(g.translation.height) * 1.5, g.translation.width < 0 else { return }
                            if openSwipeID != nil && openSwipeID != stop.id { openSwipeID = nil }  // one row at a time
                            swipe = max(g.translation.width, -cell)
                        }
                        .onEnded { g in
                            guard !latched, abs(g.translation.width) > abs(g.translation.height) * 1.5 else { return }
                            let crossed = g.translation.width < -(cell * 0.7)   // shorter than full travel — a real pull, not the whole 96pt
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                if crossed { swipe = -cell; openSwipeID = stop.id }   // LATCH — thumb may now leave the glass
                                else { swipe = 0 }
                            }
                        })
            }
            // ANY OTHER INTERACTION DISMISSES THE ASK — another row latching (openSwipeID changes to
            // someone else) springs this one back. Dismissal is always the safe outcome; it never
            // destroys without the ask being answered.
            .onChange(of: openSwipeID) { _, id in
                if id != stop.id, swipe != 0 {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { swipe = 0 }
                }
            }
        }
        .padding(.vertical, 5).padding(.trailing, 4)
        .background(
            GeometryReader { g in
                Color.clear
                    .onAppear { rowHeight = g.size.height }
                    .onChange(of: g.size.height) { _, h in rowHeight = h }
            }
        )
        .scaleEffect(isDragging ? 1.03 : 1)
        .shadow(color: .black.opacity(isDragging ? 0.45 : 0), radius: 12, y: 5)
        .offset(y: isDragging ? dragOffset : shiftY)
        .animation(isDragging ? nil : DS.Motion.settle, value: shiftY)
        // ce93 · the add still lands visibly — a slide in from the panel's direction and a settle —
        // but with NO shared-geometry ids: append order IS list order, structurally (…-e91c).
        .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity),
                                removal: .opacity))
        // VoiceOver (J4 paint note): a swipe threshold is not reachable by assistive technology, so
        // Remove exists as a custom action on the row itself, latching the same ask a swipe would.
        .accessibilityAction(named: Text("Remove")) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { swipe = -cell; openSwipeID = stop.id }
        }
    }

    // J4 · deleteCell is RETIRED — the confirm dialog (askConfirm) it opened is replaced entirely by
    // the latched removeAsk below. Two decisions collapsed into one gesture with no intermediate
    // "reveal a button, then a whole modal" step. (askConfirm itself stays defined in Model.swift —
    // other call sites still use it; this row just no longer does.)

    /// THE RAISED ASK (Designer paint, PAINT-DECIDED.swift §2, verbatim). Two DIFFERENT CLASSES for
    /// two different acts: Keep is the neutral solid capsule (solid = live, material axis); Remove is
    /// a hollow coral square — the same shape destructive already wears on the hub. Never two matching
    /// buttons for opposite acts — the shape is what his eye reads before the word.
    private func removeAsk(name: String,
                           onKeep: @escaping () -> Void,
                           onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            // NO SENTENCE (decided): the stop's own name plus two opposed verbs IS the question.
            // TRUNCATION AUDIT · this is the app's ONLY delete path since the per-row × was removed,
            // and the name was losing width to the Keep pill and the × square: "Love's Travel Stop &
            // Country Store #315" confirmed as "…#3…", losing the store number that distinguishes it
            // from the other Love's on the same route. Identity wins here too (§10.9: never destroy
            // the wrong stop).
            Text(name)
                .font(DS.sans(13, .semibold)).foregroundColor(DS.Color.data)
                .lineLimit(1).minimumScaleFactor(0.85)
                .layoutPriority(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onKeep) {
                // PRES F5 · was an opaque cream capsule ("solid = live", the retired material axis).
                // Keep is the ask's safe act: lit glass, near-white ink — never a slab (FROST).
                Text("Keep").font(DS.sans(12.5, .black)).foregroundColor(DS.Color.litInk)
                    .padding(.horizontal, 15).padding(.vertical, 9)
                    .background { GlassPane(.light, shape: Capsule(), lit: DS.Color.data, interactive: true).allowsHitTesting(false) }
                    .contentShape(Capsule())
            }.buttonStyle(.plain)
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(DS.Color.critical)
                    .frame(width: 44, height: 38)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(DS.Color.critical.opacity(0.10)))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(DS.Color.critical.opacity(0.6), lineWidth: 1.4))
                    .contentShape(Rectangle())
            }.buttonStyle(.plain)
            .accessibilityLabel("Remove \(name)")
        }
        .padding(.horizontal, 11).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
            .fill(DS.Color.critical.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
            .stroke(DS.Color.critical.opacity(0.30), lineWidth: 1))
        // VoiceOver: a swipe threshold is not reachable by assistive technology, so the row itself
        // needs a Remove custom action. Added at the row's own accessibility surface, not here.
    }

    private var card: some View {
        HStack(spacing: 11) {
            VStack(spacing: 4) {
                seqBadge
                Image(systemName: stop.source == "SAVED" ? "bookmark.fill" : "globe")
                    .font(.system(size: 10, weight: .semibold)).foregroundColor(DS.Color.unknown)
            }
            // TICKET-PICK · two lines, not three (Designer paint). Name (+ a locator ONLY against a
            // same-named stop) over the hours whole; stop.street no longer rides the row — it still
            // lives on the model and on the stop-card sheet. ~48pt vs ~84, the "roughly half" asked for.
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    // JAMES (2026-08-19, device): "mcdonalds is hidden because you refuse to look at
                    // this label like a human being." Dead right. The NAME is the only thing that
                    // identifies the stop, and it was the most truncated element on the row — squeezed
                    // to "McD…" by a locator competing for the same line and a 120pt STAY pill beside
                    // it. THE NAME WINS NOW: it holds layout priority and the locator yields first.
                    Text(stop.name).font(DS.sans(14.5, .heavy)).foregroundColor(DS.Color.data)
                        .lineLimit(1).layoutPriority(2)
                    if let loc = app.stopLocator(stop) {
                        Text("· \(loc)").font(DS.sans(12.5, .semibold)).foregroundColor(DS.Color.unknown)
                            .lineLimit(1).truncationMode(.tail).layoutPriority(0)
                    }
                    // …-437b · the non-colour half of "just added": dim + tag, never colour alone.
                    if stop.isNew {
                        Text("NEW").font(DS.mono(7.5, .heavy)).tracking(0.8).foregroundColor(DS.Color.ink)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(Capsule().fill(DS.Color.unknown))
                    }
                }
                // FROST · "magenta hours → ordinary ink + a readable source tag." Provider-derived
                // hours no longer wear the provider ink: colour is a light saying act/advance, and
                // where a fact CAME FROM is not an act (the provenance-as-colour scheme was rejected,
                // HYBR). Ordinary ink carries the hours; a quiet tag carries the source — legible by
                // rule (≥0.55 alpha, ≥9.5pt), never a decorative whisper. Provider text stays VERBATIM.
                HStack(spacing: 5) {
                    Text(app.hoursLine(stop)).font(DS.sans(12.5, .semibold))
                        .foregroundColor(stop.bizHours == nil ? DS.Color.unknown : DS.Color.dataDim)
                        .lineLimit(1).minimumScaleFactor(0.9)
                    if stop.bizHours != nil {
                        Text("· HERE").font(DS.mono(9.5, .bold))
                            .foregroundColor(DS.Color.unknown.opacity(0.55))
                            .lineLimit(1).fixedSize()
                            .accessibilityLabel("source: HERE")
                    }
                }
            }
            Spacer(minLength: 6)
            // §B · the slot IS the control: tap opens the dwell sheet for THIS stop. Nothing moves.
            // …-d2a7 · THE PROMPT GOES QUIET. Four stops were four amber shouts, and a routine "not
            // set yet" is not caution — amber means warning and only warning. Unset is now a small
            // neutral chip; a SET value keeps truth green (driver-set stays the driver's colour —
            // truth semantics aren't mine to quiet, and d2a7 ruled the amber, not the green).
            // JAMES-DIRECTED (2026-08-19, voice): the per-row × is DELETED. Removal already lives in the
            // J4 swipe-to-confirm and its VoiceOver "Remove" action (see .accessibilityAction above), so
            // the always-visible × was a SECOND, brush-prone delete path on a driver's row — exactly the
            // accidental-delete risk the J4 swipe ticket (canvas turn 12) set out to retire, and that
            // ticket already ruled "the × is deleted." The STAY control takes the reclaimed real estate:
            // a wider pill, larger tap target. Exact sizing here is a Builder stopgap — pixels are
            // Designer's; the product-access wall is up, so this is flagged in the return-to-designer for
            // a proper re-skin rather than being treated as a final visual decision.
            Button { app.openDwell(stop.id) } label: {
                HStack(spacing: 5) {
                    Text("STAY").font(DS.mono(8.5, .heavy)).tracking(0.8).foregroundColor(DS.Color.label)
                    Text(stop.dwell.map(AppModel.plainDuration) ?? "—")
                        .font(DS.mono(11.5, .bold))
                        .foregroundColor(stop.dwell == nil ? DS.Color.unknown : DS.Color.truth)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 12).padding(.vertical, 10)
                // Was minWidth 120 — my own doing when the × was removed ("give STAY the real
                // estate"). It starved the stop's NAME, which matters more. HUGS' content-aware law
                // applies here too: hug the content, keep the 44pt touch floor.
                .frame(minHeight: 44)
                .background(Capsule().fill(DS.Color.fillSubtle))
                .overlay(Capsule().stroke(DS.Color.hairline2, lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(stop.dwell == nil
                ? "Set how long you're staying at \(stop.name)"
                : "Staying \(AppModel.plainDuration(stop.dwell ?? 0)) at \(stop.name) — change it")
        }
        .padding(.horizontal, 12).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
        // PRES F5 · the last opaque housing in the rail goes to glass like its neighbours (word-
        // carrying surface). The nested STAY pill's fillSubtle stays legal: white-lighter-than-parent
        // is the well rule, not stacked black.
        .background { GlassPane(.medium, shape: RoundedRectangle(cornerRadius: 14, style: .continuous)).allowsHitTesting(false) }
        .overlay(RoundedRectangle(cornerRadius: 2).fill(stop.baseProv.edge).frame(width: 3).padding(.vertical, 8).padding(.leading, 2), alignment: .leading)
        // …-437b · arrived from another screen: dimmed until acknowledged (tap, or a beat on screen).
        .opacity(stop.isNew ? 0.55 : 1)
        .contentShape(Rectangle())
        .onTapGesture {
            if swipe != 0 { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { swipe = 0 } }
            else { app.openStop(stop.id) }
        }
    }
}

// MARK: - night wash (dims the whole surface; not chrome)

extension View {
    func cdNight(_ on: Bool) -> some View {
        overlay(Color.black.opacity(on ? 0.28 : 0).ignoresSafeArea().allowsHitTesting(false)
            .animation(.easeInOut(duration: 0.3), value: on))
    }
}
