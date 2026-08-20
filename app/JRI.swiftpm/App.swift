//
//  App.swift
//  JRI Skin
//
//  Entry point + root. One state object, one screen switch (CDRootView). The persistent brand bar is
//  hosted here ONCE above the screen body for every operational screen; onboarding and the landscape
//  cockpit opt out. Sheets present through one host; the confirm dialog and the centered day-modals
//  sit above everything.
//

import SwiftUI

@main
struct JRISkinApp: App {
    @StateObject private var app = AppModel()
    init() {
        JRFlightRecorder.log("app.launch", "JRIWired · \(BuildStamp.value) · voice+recorder")
        JRVoice.shared.warm(JRScript.lines)
        // ORDER-MIND §7 · availability is a PRODUCT STATE, read once at launch and logged. Three
        // states, three behaviours: unsupportedDevice hides the Garage row forever;
        // appleIntelligenceNotEnabled gets one honest row and never a nag; modelNotReady runs the
        // reflex lane and retries quietly. J.R. never fakes a mind she does not have.
        Task { @MainActor in JRMind.shared.refreshPresence() }
        // BUG (James, 2026-08-18): "every time I launch it asks me the same questions over and over."
        // The restore call USED to live here as `_app.wrappedValue.restore()`. Reaching through a
        // @StateObject's wrappedValue from an App's init touches the object BEFORE SwiftUI has
        // installed it on the view graph, so it restores a THROWAWAY AppModel and then discards it —
        // SwiftUI builds a second, unrestored instance for the real render. Everything restore()
        // loaded (onboarded ⇒ skip the gate chain, the rig, the rolodex) was silently
        // thrown away on every cold start, which is exactly what the driver saw. Restore now happens
        // inside AppModel.init (Model.swift), so whichever instance SwiftUI keeps IS the restored one.
    }
    var body: some Scene {
        WindowGroup {
            // One palette (Night). The system appearance is pinned dark so materials, keyboards and the
            // status bar match the cockpit. ORDER-MONO: the old `.id(app.opsMode)` repaint-on-mode-swap
            // is gone — it was keyed ONLY to the retired ops-mode toggle (nothing else ever wrote it),
            // so with no mode there is no swap to force a rebuild for, and nothing else depended on it.
            RootView().environmentObject(app)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.dynamicTypeSize) private var dts
    /// Landscape iPhone = compact vertical class. The DEVICE's orientation, not leftover space.
    @Environment(\.verticalSizeClass) private var vClass

    var body: some View {
        // Mirror the app: set the global font multiplier from the OS text size before children render.
        DS.dtScale = DS.multiplier(for: dts)
        // -48 · fcvh: GeometryReader at the root reports the DEVICE bottom inset (before safeAreaInset
        // consumes it), so the shared window can fill to the physical edge. It cannot read that inset
        // from inside its own closure — the whole reason the dead band existed.
        return GeometryReader { proxy in
        ZStack {
            // TICKET K7QM · NO MAP BEFORE SAVED VEHICLE. The onboarding launch world (LaunchWorldLayer)
            // and its cold-load still (LaunchStillLayer) are intentionally NOT mounted: no map may be
            // visible — or flash, load, or peek through — on any screen up to and including Saved
            // Vehicle. Splash and Teaser now paint the design's own token Backdrop (Onboarding.swift).
            // The launch-world types stay dormant in MapboxWorld.swift (as the retired SatelliteStandIn
            // already does), so restoring a pre-vehicle map later is a one-line remount, not a rebuild.
            // THE WORLD, MOUNTED ONCE. Both the plan screen and the drive screen are panels over this.
            // It is deliberately outside `screenBody`'s switch: anything inside that switch is torn
            // down on a screen change, and a torn-down map is the scene cut this design forbids.
            if app.screen == .route || app.screen == .drive { WorldLayer() }
            screenBody
            // B-3 (picked 11:01) · THE TOP WORDMARK RIDES PERMANENTLY. Mounted at the root, not per
            // screen, so it cannot disappear on a screen change — bare caps in the notch's dead zone,
            // no housing, no press state. It hides with the rest of the chrome while a confirmation
            // card owns the screen (P-6), and returns when he answers. The onboarding screens paint
            // their own lockup, so it stays off them to avoid two names on one surface.
            // B-3 HELD, NOT SHIPPED — and this is a real collision, not a preference. Mounted and
            // tested on sim: the hub's top is owned by the SEARCH FIELD (doctrine law 5: "nothing
            // above it") and, once the tray closes, by the stop rail — so a permanent top wordmark
            // lands ON the first stop row. Above the safe area it disappears behind the Dynamic
            // Island instead. Both outcomes are defects, so the name stays on the setup lockups
            // (Onboarding) where it already reads, and the permanent placement waits on the A4 pick
            // — A frees the hub's top by moving the field low. Designer: if B-3 must land before A4,
            // it needs a placement that fights neither the island nor the field.
            // if app.cardStopID == nil, app.screen != .splash, … { CadenceName(size: 12) … }
            if let dm = app.dayModal { DayModalCard(kind: dm).zIndex(9) }
            if app.attribution {
                AttributionPanel { withAnimation(.easeInOut(duration: 0.2)) { app.attribution = false } }.zIndex(10)
            }
            if app.confirm != nil { ConfirmDialog().zIndex(11) }
        }
        // THE WINDOW (ARCH-20260814T010500-wndw): one reserve, mounted once, at the bottom of every
        // screen for the life of the app. Same pattern as WorldLayer — outside the screen switch, so
        // it never unmounts; only its population changes.
        .safeAreaInset(edge: .bottom, spacing: 0) { TheWindow(bottomInset: proxy.safeAreaInsets.bottom) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(item: $app.sheet) { s in
            Group {
                switch s {
                case .add:        AddStopSheet()
                case .tune:       TuneSheet()
                case .store:      StoreSheet()
                case .customize:  CustomizeSheet()
                case .fuelFinder: FuelFinderSheet()
                case .vehicle:    VehicleSheet()
                case .backup:     BackupSheet()
                case .calSync:    CalendarSheet()
                case .block:      BlockSheet()
                case .mintChip:   MintChipSheet()
                case .runComplete: RunCompleteSheet()
                case .dwell:       DwellSheet()
                case .mindInfo:    MindInfoSheet()
                }
            }
            // BUG-20260813T211200-c8e2 · the scrim answers: tapping outside any sheet is Done. No
            // sheet in this skin is destructive on dismiss — run-finished PARKS its run on any
            // non-answer exit, by design — so none is exempt.
            .background(ScrimTapDismiss { app.hideSheet() })
            .environmentObject(app)
            .presentationDetents(s == .tune || s == .store ? [.large] : [.fraction(0.7), .large])
            .presentationDragIndicator(.visible)
            // h6qc §6/§8 · the presentation background goes CLEAR. Anything opaque here sits UNDER
            // the sheet's glass and guarantees there is never anything worth blurring — FINDING B
            // rebuilt by the presentation API. The glass itself lives in SheetShell.
            .presentationBackground(.clear)
        }
        }
    }

    // DOCTRINE law 5: no brand bar wrapper. Screens paint their own backdrop and own their full height —
    // the top of the front page is the search field and nothing above it.
    @ViewBuilder private var screenBody: some View {
        switch app.screen {
        case .splash:       SplashScreen()
        case .teaser:       TeaserScreen()
        case .disclaimer:   DisclaimerScreen()
        case .permissions:  PermissionsScreen()
        case .vehicleSetup: VehicleSetupScreen()
        case .route:        RouteHub()
        case .garage:       GarageScreen()
        case .routes:       SavedRoutesScreen()
        case .places:       SavedPlacesScreen()
        case .reminders:    RemindersScreen()
        case .pay:          PayScreen()
        case .drive:
            // Sim screenshot FEC8202B: the old GeometryReader test measured LEFTOVER space, so a
            // too-tall inset flipped it and the landscape cockpit rendered in portrait. The size
            // class is the device's own orientation and cannot be fooled by an inset.
            // cut-JRI-D-08-19-DRIVE · the portrait drive screen is now Designer's cockpit (turns
            // 25–27), wired to real state with every unearned instrument absent. Landscape keeps the
            // existing CockpitScreen until that cut is drawn.
            if vClass == .compact { CockpitScreen() } else { DriveCockpitScreen() }
        case .cockpit:      CockpitScreen()
        case .sampler:      ColorSampler()
        }
    }
}

// MARK: - the reusable confirm dialog (safe option LEFT, destructive RIGHT — CDConfirmDialog doctrine)

struct ConfirmDialog: View {
    @EnvironmentObject private var app: AppModel
    var body: some View {
        if let c = app.confirm {
            let tone = c.destructive ? DS.Color.critical : DS.Color.data
            ZStack {
                DS.Color.scrim.ignoresSafeArea().onTapGesture { app.cancelConfirm() }
                VStack(spacing: 0) {
                    Circle().fill(tone.opacity(0.12)).frame(width: 46, height: 46)
                        .overlay(Circle().stroke(tone.opacity(0.45), lineWidth: 1))
                        .overlay(Image(systemName: c.glyph).font(.system(size: 20, weight: .semibold)).foregroundColor(tone))
                        .padding(.bottom, 14)
                    Text(c.title).font(DS.sans(18, .black)).foregroundColor(DS.Color.data)
                        .multilineTextAlignment(.center)
                    Text(c.body).font(DS.sans(14)).foregroundColor(DS.Color.unknown)
                        .multilineTextAlignment(.center).lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 7).padding(.horizontal, 6)
                    HStack(spacing: 10) {
                        if let cancel = c.cancelLabel {
                            JRIButton(cancel, kind: .secondary, size: .large) { app.cancelConfirm() }
                        }
                        JRIButton(c.confirmLabel, kind: c.destructive ? .destructive : .primary,
                                 state: .solid, size: .large) { app.runConfirm() }
                    }
                    .padding(.top, 18)
                }
                .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 18)
                .frame(maxWidth: 320)
                .background(GlassPane(shape: RoundedRectangle(cornerRadius: DS.Radius.sheet), tint: 0.45))
                .padding(.horizontal, 24)
            }
            .transition(.opacity)
        }
    }
}

// MARK: - map attribution (info control destination — reachable, ToS)

struct AttributionPanel: View {
    var onClose: () -> Void
    var body: some View {
        ZStack {
            DS.Color.scrimSoft.ignoresSafeArea().onTapGesture(perform: onClose)
            VStack(alignment: .leading, spacing: 10) {
                Text("Map data").font(DS.sans(17, .black)).foregroundColor(DS.Color.data)
                VStack(alignment: .leading, spacing: 6) {
                    Text("© Mapbox").font(DS.sans(14, .semibold)).foregroundColor(DS.Color.data)
                    Text("© OpenStreetMap contributors").font(DS.sans(14, .semibold)).foregroundColor(DS.Color.data)
                }
                JRIButton("Done", kind: .primary, state: .solid, size: .large) { onClose() }.padding(.top, 4)
            }
            .padding(18).frame(maxWidth: 320).glass(20).padding(.horizontal, 24)
        }.transition(.opacity)
    }
}
