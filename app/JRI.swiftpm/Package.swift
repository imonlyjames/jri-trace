// swift-tools-version: 5.9
// JRI WIRED — Builder's app. The Designer's skin is the shell (lineage: JRISkin-D-2026.08.16-79);
// the engines inside are REAL, transplanted from claude/skin-port. First engine live: J.R.'s voice
// (vendored Kokoro CoreML neural TTS, weights via scripts/fetch-kokoro-assets.sh; system-voice
// fallback so J.R. never goes silent and never pretends). Real GPS, real Places, real Mapbox world.
// App Playground (.swiftpm) so Xcode opens it and Runs straight onto a simulator with no project setup.
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "JRIWired-B-2026.08.19-34",
    // ORDER h6qc §2 · THE FLOOR IS iOS 26.0 (was 17.0). Design device iPhone 17 Pro Max, running
    // 26.6. No compatibility shims, no fallback path.
    platforms: [ .iOS("26.0") ],
    products: [
        .iOSApplication(
            name: "JRIWired-B-2026.08.19-34",
            targets: ["AppModule"],
            bundleIdentifier: "com.everforwardmedia.jri", // THE app — one identity on the phone (James 2026-08-13: "I need one app"); donor reinstalls from git if ever needed
            teamIdentifier: "9D9BXSS823",
            displayVersion: "0.1",
            bundleVersion: "1",
            // The real brand icon (Designer -49, a1c8): cream pin + gold dot on an opaque brand-blue
            // tile. Delivered as AppIcon-1024.png, wired here by Builder into Assets.xcassets/AppIcon
            // (Designer can't touch build config). Replaced the -47 blue-pin placeholder.
            appIcon: .asset("AppIcon"),
            accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [ .phone ],
            // ORDER-20260819T0945-SEAT · ORIENTATION LOCKED TO PORTRAIT. Landscape has been frozen by
            // ruling for a while; this declaration was the gap that never came into line. Portrait only
            // — and portraitUpsideDown stays OFF (a truck phone lives in a mount or a hand; upside-down
            // is an accident, not an intent). ONE LOCK, ONE NAMED EXCEPTION: the DRIVE screen (phase 3,
            // not built) is the only surface allowed to reintroduce landscape. When it is built, that is
            // the single place landscape returns here AND a runtime orientation hold restricts every
            // other surface to portrait — not scattered per-screen logic. Building that runtime hold now
            // would be inert (this portrait-only ceiling cannot be widened at runtime) and speculative
            // for a frozen screen, so it is deferred to the drive-screen cut, named here.
            supportedInterfaceOrientations: [ .portrait ],
            capabilities: [
                .microphone(purposeString: "JRI listens for \u{201C}Hey J.R.\u{201D} while the drive screen is open, so you can hear route status without touching the phone. Audio never leaves the device."),
                .speechRecognition(purposeString: "Recognition runs on this phone only, to hear the wake word. Nothing is sent anywhere."),
                // REAL GPS (2026-08-14). Position drives the arrow, distance, arrival and every number
                // derived from where the truck actually is. Nothing is simulated behind this.
                .locationWhenInUse(purposeString: "JRI uses your location to show where you are, find stops near you, and work out real distances and arrival times for today's route."),
                .camera(purposeString: "JRI uses the camera so you can snap paperwork at a stop. Photos stay on this phone."),
                // rd7v · real permission prompts. Motion has no explicit request API — it prompts the
                // OS the moment JRMotion first calls startActivityUpdates, which needs this string.
                .motion(purposeString: "JRI uses motion to tell when the truck is moving, so it knows when it's safe to show more on screen.")
            ],
            // BUILDER · ticket "JRI V3 App Identity" (James, 2026-08-18). The driver-facing label is
            // "JRI V3"; the product name above stays the version string so the built .app's filename
            // and CFBundleName keep answering "which build is this" and deploy.sh's install guard
            // keeps working. CFBundleDisplayName beats CFBundleName for the Home Screen label — see
            // AppInfo.plist for the full reasoning.
            additionalInfoPlistContentFilePath: "AppInfo.plist"
        )
    ],
    dependencies: [
        // -72 · the real world. v11 is public SPM — no netrc, no secret download token needed.
        .package(url: "https://github.com/mapbox/mapbox-maps-ios.git", from: "11.8.0")
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            dependencies: [ .product(name: "MapboxMaps", package: "mapbox-maps-ios") ],
            path: ".",
            // Secrets/ is GITIGNORED and carries the iOS-bundle-restricted Google Places key. It
            // ships inside the app (that is how a bundle-restricted key is meant to work — it only
            // authorizes calls carrying our bundle id) but is never committed to the repo.
            // VOICE IS LIVE (ORDER-20260819T1840-VOIC, 2026-08-19). The old comment here said the
            // weights were "held for this pass" and would return "the moment voice is wired" — this is
            // that moment, but the assets deliberately still are NOT declared as a bundle resource.
            //
            // WHY NOT BUNDLE-EMBED: the real asset set measured 950MB on disk (22 CoreML packages),
            // not the ~180MB the order estimated. Embedding that in the app binary is not viable, and
            // a trimmed bucket set is UNSAFE: `availableBucketSeconds()` is hardcoded [3,7,10,15,30]
            // and does not consult the disk, so a missing bucket throws at compile-time-of-model on a
            // longer line rather than degrading. All or nothing, out-of-bundle.
            //
            // DELIVERY: the weights live in Application Support/Kokoro/ — resolution path #2 in
            // KokoroVoiceAssets.assetsDirectory(), the production destination the code already
            // implements. Staged there by scripts/fetch-kokoro-assets.sh (host) + devicectl copy, and
            // properly by Background Assets when that ships. The system-voice fallback stays the
            // honest behaviour whenever they are absent or mid-download.
            resources: [.process("Assets.xcassets"), .copy("Secrets")],
            // rd7v DEVICE-CRASH FIX (2026-08-16, VERIFIED from the Mach-O): Mapbox is the first binary
            // framework in this product. The .swiftpm App-Playground build embeds Turf/MapboxCommon/
            // MapboxCoreMaps into .app/Frameworks but does NOT give the app's own debug dylib an rpath
            // pointing there — its rpaths were a dead build-machine path + @executable_path/../lib. On
            // an Xcode Run, Xcode injects the search path; on a standalone devicectl install there is
            // no such help, so dyld can't find Turf and aborts at launch (same crash the sim showed).
            // This adds the one rpath dyld needs: the frameworks sit at @executable_path/Frameworks
            // (relative to the MAIN executable, which is what @executable_path resolves against for a
            // loaded dylib), so the app finds them whether launched by Xcode, simctl, or devicectl.
            linkerSettings: [ .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/Frameworks"]) ]
        )
    ]
)
