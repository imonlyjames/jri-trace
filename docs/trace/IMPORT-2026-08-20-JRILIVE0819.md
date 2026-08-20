# IMPORT — JRILIVE0819 (2026-08-20)

**The live app source is now in this repo at `app/JRI.swiftpm/`.** Imported from James's upload
`JRILIVE0819.zip` (inner folder `JRI-B-08-19-11-20-00.swiftpm`, renamed to the stable path so the
next snapshot diffs cleanly against this one — contents otherwise untouched).

## Identity
- Cut: `JRI-B-08-19-11-20-00` (Components.swift `cutID`)
- Build stamp: `JRIWired-B-2026.08.19-34` (Package.swift)
- The running builder log rides inside the package: `app/JRI.swiftpm/README-BUILDER-RECEIPT.md`,
  newest entry V30 (identity cut — JRIMark, splash symbol-only, brand removals). Per that receipt:
  deployed to sim + phone. That is the receipt's claim, not this chair's verification.

## Kept out of git — on purpose
- `Secrets/` (Mapbox token, Google Places key, HERE key). The package's own `.gitignore` (PRES F2)
  says keys are never tracked; they are not in this commit and the values appear nowhere else in
  the tree (verified by content scan).
- `xcuserdata/`, `*.xcuserstate`, `.DS_Store` — user/derived state, per the same `.gitignore`.

## ⚠ Flag for James — PRES F2 leak in the zip itself
PRES F2 says keys are "never zipped out," but `JRILIVE0819.zip` **did contain the three real key
files**. Nothing from them reached git; the exposure is the zip having travelled through upload.
Whether that warrants rotating the keys is your call — the Mapbox/Google keys may be
bundle-restricted per their source notes, which would cap the blast radius.

## Rung reached — honest
Received and committed. **Not built, not run** — this chair has no Swift toolchain or simulator.
Everything above the "committed" rung comes from the receipt log, not from me.
