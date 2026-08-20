//
//  Typography.swift
//  JRI Skin
//
//  ONE FONT PATH. The shipped app had three: `Font.geist` (DesignSystem, ×1.2), `CDFont.sans/.mono`
//  (CDMain, literal px × FD-1 dtScale + floors), and raw `.system(size:)` sprinkled through the Wired
//  screens. BUG-028 / ARCH-001 already resolved the FACE to Apple's own (San Francisco for prose, SF
//  Mono for the numeric/label role), so the only real drift left was WHICH scaling a given call got.
//
//  Everything now funnels through `DS.sans` / `DS.mono`, which apply the FD-1 in-cab legibility curve
//  (OS-default `.large` = ×1.30) and the per-role floors verbatim from CDFont — so this skin renders at
//  the same physical sizes the driver sees in the real app, and scales with the OS Text Size setting.
//  `DS.sansFixed` is the one escape hatch: brand geometry (the wordmark) that must NOT grow with the
//  reader's setting. Named §5 roles sit on top so a screen says `.title` / `.rowTitle` instead of a px.
//

import SwiftUI

extension DS {

    /// Global Dynamic Type multiplier — mirrors the app's `CDFont.dtScale`. RootView writes it from the
    /// live OS text size before any child renders; `.large` (iOS default) → 1.30, identical to the app.
    nonisolated(unsafe) static var dtScale: CGFloat = 1.30

    /// FD-1 Dynamic Type curve (CDFont.multiplier) — verbatim.
    static func multiplier(for size: DynamicTypeSize) -> CGFloat {
        switch size {
        case .xSmall: return 1.10
        case .small: return 1.16
        case .medium: return 1.23
        case .large: return 1.30
        case .xLarge: return 1.40
        case .xxLarge: return 1.52
        case .xxxLarge: return 1.66
        case .accessibility1: return 1.85
        case .accessibility2: return 2.05
        case .accessibility3: return 2.25
        case .accessibility4: return 2.45
        case .accessibility5: return 2.65
        @unknown default: return 1.30
        }
    }

    /// Per-role absolute floor keyed off the source px band (CDFont.floorPt) — verbatim.
    private static func floorPt(_ px: CGFloat) -> CGFloat {
        switch px {
        case ..<11: return 12
        case ..<14: return 14
        case ..<19: return 15
        case ..<27: return 20
        default:    return 30
        }
    }

    private static func rendered(_ px: CGFloat) -> CGFloat { max(px * dtScale, floorPt(px)) }

    /// Sans (SF) at a transcribed px value — prose, headings, buttons. Scales with Dynamic Type.
    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: rendered(size), weight: weight)
    }
    /// Mono (SF Mono) — numbers, units, labels, timestamps, provenance tags. Scales with Dynamic Type.
    static func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: rendered(size), weight: weight, design: .monospaced)
    }
    /// TRUE fixed point size — brand geometry only (the wordmark). dtScale is deliberately NOT applied.
    static func sansFixed(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    // MARK: §5 named roles (over the primitives above)
    enum Role {
        static var title: Font { sans(24, .black) }              // screen / sheet title
        static var sectionTitle: Font { sans(15, .heavy) }
        static var body: Font { sans(13, .regular) }
        static var bodyBold: Font { sans(13, .bold) }
        static func rowTitle(_ w: Font.Weight = .heavy) -> Font { sans(15, w) }
        static var metricValue: Font { mono(23, .bold) }
        static func meta(_ w: Font.Weight = .bold) -> Font { mono(10, w) }
        static func eyebrow(_ w: Font.Weight = .bold) -> Font { mono(8, w) }
    }
}
