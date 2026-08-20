//
//  PermissionsService.swift
//  JRI · App · Services
//
//  M1-04 — fires the REAL iOS permission requests from the "Allow" tap (a valid user gesture, per
//  rotation spec §6 for motion). Location powers the cockpit puck; Motion & Fitness detects rolling;
//  Camera scans BOLs. Every request is fire-and-continue: the onboarding flow advances regardless of
//  the outcome, so a denial never dead-ends (fallback contract).
//
//  iOS-only frameworks are guarded so the shared App library still compiles under SwiftPM on macOS
//  (for `swift test`). Cockpit rotation itself uses `UIDevice` and needs no permission — motion here is
//  an enhancement, requested at this step because it's the valid-gesture moment.
//

import Foundation
#if canImport(CoreLocation)
import CoreLocation
#endif
#if canImport(AVFoundation)
import AVFoundation
#endif
#if os(iOS) && canImport(CoreMotion)
import CoreMotion
#endif

public enum PermissionKind: String, CaseIterable, Sendable { case location, motion, camera }
public enum PermissionStatus: String, Sendable { case notDetermined, granted, denied, unavailable }

public final class PermissionsService: NSObject {
    /// Reports a permission result back to the model (best-effort; may arrive after the flow advanced).
    public var onResult: ((PermissionKind, PermissionStatus) -> Void)?

    #if canImport(CoreLocation)
    private let locationManager = CLLocationManager()
    #endif
    #if os(iOS) && canImport(CoreMotion)
    private lazy var motionManager = CMMotionActivityManager()
    #endif

    public override init() { super.init() }

    /// Request `kind`, then call `completion` so the caller can advance — whether or not it's granted.
    public func request(_ kind: PermissionKind, completion: @escaping () -> Void) {
        switch kind {
        case .location: requestLocation()
        case .motion:   requestMotion()
        case .camera:   requestCamera()
        }
        completion()   // fire-and-continue: never block the flow on the answer
    }

    // MARK: Location

    private func requestLocation() {
        #if canImport(CoreLocation)
        locationManager.delegate = self
        // COCKPIT ruling, Part 5 (Anchor's guess, CONFIRMED here): re-requesting an already-decided
        // location permission is an OS no-op and the delegate does not fire again — so On-after-Later
        // was a dead tap on this one row. "The app should not depend on the OS to say so twice":
        // when the answer already exists, REPORT IT OURSELVES, synchronously; only a genuinely
        // undetermined permission goes to the system prompt.
        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: onResult?(.location, .granted)
        case .denied, .restricted:                    onResult?(.location, .denied)
        case .notDetermined:                          locationManager.requestWhenInUseAuthorization()
        @unknown default:                             locationManager.requestWhenInUseAuthorization()
        }
        #else
        onResult?(.location, .unavailable)
        #endif
    }

    // MARK: Motion (Motion & Fitness)

    private func requestMotion() {
        #if os(iOS) && canImport(CoreMotion)
        guard CMMotionActivityManager.isActivityAvailable() else {
            onResult?(.motion, .unavailable); return
        }
        // Querying triggers the Motion & Fitness prompt; the answer arrives asynchronously.
        let now = Date()
        motionManager.queryActivityStarting(from: now.addingTimeInterval(-60), to: now, to: .main) { [weak self] _, error in
            let status = self?.motionStatus(error: error) ?? .notDetermined
            self?.onResult?(.motion, status)
        }
        #else
        onResult?(.motion, .unavailable)
        #endif
    }

    #if os(iOS) && canImport(CoreMotion)
    private func motionStatus(error: Error?) -> PermissionStatus {
        switch CMMotionActivityManager.authorizationStatus() {
        case .authorized: return .granted
        case .denied, .restricted: return .denied
        case .notDetermined: return error == nil ? .granted : .notDetermined
        @unknown default: return .notDetermined
        }
    }
    #endif

    // MARK: Camera

    /// Current camera authorization, read synchronously (for the row's Already-on / Later state).
    public var cameraStatus: PermissionStatus {
        #if canImport(AVFoundation)
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return .granted
        case .denied, .restricted: return .denied
        case .notDetermined: return .notDetermined
        @unknown default: return .notDetermined
        }
        #else
        return .unavailable
        #endif
    }

    private func requestCamera() {
        #if canImport(AVFoundation)
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async { self?.onResult?(.camera, granted ? .granted : .denied) }
        }
        #else
        onResult?(.camera, .unavailable)
        #endif
    }
}

#if canImport(CoreLocation)
extension PermissionsService: CLLocationManagerDelegate {
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status: PermissionStatus
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: status = .granted
        case .denied, .restricted: status = .denied
        case .notDetermined: status = .notDetermined
        @unknown default: status = .notDetermined
        }
        onResult?(.location, status)
    }
}
#endif
