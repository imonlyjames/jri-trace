# JRI GPT V3 — BUILDER HANDOFF

## CUT
JRI GPT V3 — visual proof / native Liquid Glass foundation.

## BASE CUT
JRI GPT V2.

## PURPOSE
This cut deliberately proves one thing before wiring resumes: the canonical bottom action is a native iOS 26 Liquid Glass instrument, not a solid capsule inside a faux-glass tray.

## WHAT CHANGED
- `JRIButton.swift` remains the single action source.
- Primary action height is 64pt and the footprint remains full-width with stable bottom placement.
- The component now uses native `Glass.regular`, low semantic tint, and `.interactive(true)`.
- Removed the high-opacity tint that made the control read as a cream/amber/green slab.
- Normal forward = nearly neutral glass. Green = ready. Amber = blocker. Purple = paid. These are subtle material tints, not opaque fills.
- The button itself is the glass. There is no parent action tray.
- Teaser sample promise was tightened so “You'd be home by 4:42 PM” reads as one cohesive datum.

## VISUAL-PROOF MODE
`JRIButton.visualPrototypeOnly` is `true`. JRIButton presses intentionally commit no product actions in this cut. Native glass still gets its interactive material response. This prevents visual validation from being confused with behavioral validation.

The splash still auto-advances to the Teaser so James can reach the proof screen without wiring the CTA.

## FIRST ACCEPTANCE TARGET
Teaser / WHY JRI screen, bottom action: `See My Real Numbers →`.

Target character:
- one elongated native iOS glass capsule
- no surrounding tray or second pane
- full-width action footprint
- label and forward arrow grouped on the right side
- world/screen remains visually visible through the material
- no cream slab
- native highlights, refraction, blur and touch response come from SwiftUI Liquid Glass

## DO NOT WIRE YET
Do not treat V3 as a production behavior cut. Once James accepts the native glass chassis visually, Builder can wire accepted states back into `APP / LIVE` while preserving Builder-owned behavior.

## BUILDER NOTE
Apple's current SwiftUI API supports this directly with `glassEffect(_:in:)`, `Glass.regular`, `tint(_:)`, and `interactive(_:)`. Do not replace it with custom blur/material approximations.

## PARITY STATUS
- Splash brand glass: existing / not re-reviewed in V3.
- Teaser `See My Real Numbers`: PARITY CANDIDATE — awaiting James render and acceptance.
- Remaining screens: UNVERIFIED.

## NEXT
After James renders and accepts the Teaser action, apply the same canonical component to the next screen only. Repeat screen by screen.


## V3.1 HOTFIX — BUTTON ACTIONS RESTORED
The V3 visual-proof guard intentionally swallowed all JRIButton actions. This hotfix disables that guard. Existing prototype actions now execute after the native Liquid Glass press response. No visual geometry/material changes in this hotfix.
