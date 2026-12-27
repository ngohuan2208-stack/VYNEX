//
//  VYNEXRuntimeEngine.swift
//  VYNEX
//
//  Runtime state tracking, compatibility inspection, activity logging,
//  and safe delegation to the preserved LiveContainer runtime engine.
//

import Darwin
import Foundation
import SwiftUI
import UIKit

// MARK: - Runtime State

enum VYNEXRuntimeState: Equatable {
    case notImported
    case ready
    case launching
    case running
    case stopped
    case failed(String)
    case unsupported(String)

    var label: String {
        switch self {
        case .notImported: return "Not Imported"
        case .ready: return "Ready"
        case .launching: return "Launching"
        case .running: return "Running"
        case .stopped: return "Stopped"
        case .failed: return "Failed"
        case .unsupported: return "Unsupported"
        }
    }

    var detail: String? {
        switch self {
        case .failed(let message), .unsupported(let message):
            return message
        default:
            return nil
        }
    }

    var symbolName: String {
        switch self {
        case .notImported: return "tray"
        case .ready: return "checkmark.circle.fill"
        case .launching: return "arrow.triangle.2.circlepath.circle.fill"
        case .running: return "play.circle.fill"
        case .stopped: return "stop.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        case .unsupported: return "xmark.octagon.fill"
        }
    }
}

// MARK: - Activity Event

struct VYNEXActivityEvent: Identifiable, Codable, Equatable {
    enum Kind: String, Codable {
        case imported
        case launched
        case backup
        case restored
        case removed
        case error
    }

    let id: UUID
    let timestamp: Date
    let kind: Kind
    let title: String
    let detail: String

    init(id: UUID = UUID(), timestamp: Date = Date(), kind: Kind, title: String, detail: String) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.title = title
        self.detail = detail
    }
}

// MARK: - Compatibility Report

struct VYNEXAppCompatibilityReport: Equatable {
    let architectures: [String]
    let isEncrypted: Bool
    let is32Bit: Bool
    let requiresJIT: Bool
    let hasAppExtensions: Bool
    let extensionCount: Int
    let minimumOSVersion: String?
    let buildNumber: String?
    let isCodeSigned: Bool
    let status: VYNEXRuntimeState
    let notes: [String]
}

// MARK: - LCAppModel Identifiable + Convenience

private enum VYNEXIconMemoryCache {
    static let shared: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 96
        return cache
    }()
}

extension LCAppModel: Identifiable {
    public var id: String {
        appInfo.relativeBundlePath ?? appInfo.bundlePath() ?? bundleIdentifier
    }

    var buildNumber: String {
        let infoPlist = appInfo.info()
        if let build = infoPlist?["CFBundleVersion"] as? String, !build.isEmpty {
            return build
        }
        return "Unavailable"
    }

    var minimumOSVersion: String {
        let infoPlist = appInfo.info()
        if let minOS = infoPlist?["MinimumOSVersion"] as? String, !minOS.isEmpty {
            return minOS
        }
        return "Unavailable"
    }

    func resolvedIcon(darkMode: Bool = false) -> UIImage? {
        let key = "\(id)|\(darkMode ? "1" : "0")" as NSString
        if let cached = VYNEXIconMemoryCache.shared.object(forKey: key) {
            return cached
        }
        if let icon = appInfo.iconIsDarkIcon(darkMode) {
            VYNEXIconMemoryCache.shared.setObject(icon, forKey: key)
            return icon
        }
        return nil
    }
}

// MARK: - Runtime Service

@MainActor
final class VYNEXRuntimeService: ObservableObject {
    static let shared = VYNEXRuntimeService()

    @Published private(set) var statesByAppID: [String: VYNEXRuntimeState] = [:]
    @Published private(set) var recentActivities: [VYNEXActivityEvent] = []
    @Published private(set) var lastRuntimeError: String?

    private let activitiesStorageKey = "VYNEXRecentActivitiesV1"
    private let maxStoredActivities = 25

    private init() {
        loadActivities()
    }

    // MARK: - Environment Capabilities

    var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    var isJITLessConfigured: Bool {
        LCSharedUtils.certificatePassword() != nil
    }

    nonisolated static func isJITCurrentlyEnabled() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        var flags: UInt32 = 0
        let result = csops(getpid(), 0, &flags, MemoryLayout<UInt32>.size)
        guard result == 0 else { return false }
        return (flags & UInt32(CS_DEBUGGED)) != 0
        #endif
    }

    var runtimeModeSummary: String {
        if isSimulator {
            return "iOS Simulator (Guest execution unavailable)"
        }
        if Self.isJITCurrentlyEnabled() {
            return isJITLessConfigured ? "JIT Active + JIT-Less Ready" : "JIT Active"
        }
        if isJITLessConfigured {
            return "JIT-Less (Signing Certificate Configured)"
        }
        return "JIT Required (No Certificate Configured)"
    }

    // MARK: - State Queries

    func state(for app: LCAppModel) -> VYNEXRuntimeState {
        if let stored = statesByAppID[app.id] {
            return stored
        }
        if app.isAppRunning {
            return .running
        }
        guard let path = app.appInfo.bundlePath(), !path.isEmpty else {
            return .notImported
        }
        if isSimulator {
            return .unsupported("Guest IPA execution requires a physical iOS device.")
        }
        if app.uiIs32bit && app.uiSelected32BitEmulator.isEmpty {
            return .unsupported("32-bit executable requires a configured translation layer.")
        }
        return .ready
    }

    func setState(_ newState: VYNEXRuntimeState, for appID: String) {
        statesByAppID[appID] = newState
    }

    // MARK: - Compatibility Inspection

    nonisolated static func inspectCompatibility(for appInfo: LCAppInfo) -> VYNEXAppCompatibilityReport {
        guard let bundlePath = appInfo.bundlePath(),
              FileManager.default.fileExists(atPath: bundlePath) else {
            return VYNEXAppCompatibilityReport(
                architectures: [],
                isEncrypted: false,
                is32Bit: appInfo.is32bit,
                requiresJIT: appInfo.isJITNeeded,
                hasAppExtensions: false,
                extensionCount: 0,
                minimumOSVersion: nil,
                buildNumber: nil,
                isCodeSigned: false,
                status: .notImported,
                notes: ["Application bundle is missing on disk."]
            )
        }

        let bundleURL = URL(fileURLWithPath: bundlePath)
        let infoPlistURL = bundleURL.appendingPathComponent("Info.plist")
        let plist = NSDictionary(contentsOf: infoPlistURL) as? [String: Any]
        let executableName = plist?["CFBundleExecutable"] as? String
        let minOS = plist?["MinimumOSVersion"] as? String
        let buildNumber = plist?["CFBundleVersion"] as? String

        var architectures: [String] = []
        var isEncrypted = false
        var isCodeSigned = false

        if let executableName {
            let execURL = bundleURL.appendingPathComponent(executableName)
            let machO = VYNEXMachOInspector.inspect(executableURL: execURL)
            architectures = machO.architectures
            isEncrypted = machO.isEncrypted
            isCodeSigned = checkCodeSignature(execURL.path)
        }

        let plugInsURL = bundleURL.appendingPathComponent("PlugIns")
        let extensionCount: Int
        if let items = try? FileManager.default.contentsOfDirectory(atPath: plugInsURL.path) {
            extensionCount = items.filter { $0.hasSuffix(".appex") }.count
        } else {
            extensionCount = 0
        }

        var notes: [String] = []
        var status: VYNEXRuntimeState = .ready

        #if targetEnvironment(simulator)
        notes.append("Running on iOS Simulator: ARM64 guest binaries cannot execute natively in the Simulator.")
        status = .unsupported("Requires a physical iOS device for guest execution.")
        #endif

        if isEncrypted {
            notes.append("Executable appears FairPlay-encrypted (cryptid != 0). Decrypted IPAs are required for containerized execution.")
            status = .unsupported("Encrypted IPA binary cannot be loaded.")
        }

        if appInfo.is32bit {
            notes.append("32-bit binary detected. Requires JIT and a compatible 32-bit translation layer.")
            if appInfo.selected32BitEmulator?.isEmpty ?? true {
                status = .unsupported("No 32-bit translation layer configured.")
            }
        }

        if architectures.isEmpty {
            notes.append("Could not detect executable CPU architectures.")
        } else if !architectures.contains("arm64") && !architectures.contains("arm64e") && !appInfo.is32bit {
            notes.append("No arm64 slice found (\(architectures.joined(separator: ", "))).")
            status = .unsupported("Incompatible CPU architecture.")
        }

        if appInfo.isJITNeeded {
            notes.append("App is configured to require JIT before launch.")
        } else if LCSharedUtils.certificatePassword() == nil {
            notes.append("No JIT-Less signing certificate configured. Configure a certificate in Settings or enable JIT externally.")
        }

        if extensionCount > 0 {
            notes.append("Contains \(extensionCount) embedded extension(s). Widgets, push extensions, and VPN extensions are subject to iOS sandbox limits.")
        }

        notes.append("Push notifications, background execution, iCloud/App Groups, and Keychain sharing are bounded by iOS sandbox & signing entitlements.")

        return VYNEXAppCompatibilityReport(
            architectures: architectures,
            isEncrypted: isEncrypted,
            is32Bit: appInfo.is32bit,
            requiresJIT: appInfo.isJITNeeded,
            hasAppExtensions: extensionCount > 0,
            extensionCount: extensionCount,
            minimumOSVersion: minOS,
            buildNumber: buildNumber,
            isCodeSigned: isCodeSigned,
            status: status,
            notes: notes
        )
    }

    // MARK: - Launch Orchestration

    func launch(app: LCAppModel) async {
        let appID = app.id
        if isSimulator {
            let reason = "Guest IPA execution is not supported on iOS Simulator. Build and install on a physical iOS device."
            statesByAppID[appID] = .unsupported(reason)
            lastRuntimeError = reason
            recordActivity(kind: .error, title: "Launch blocked: \(app.displayName)", detail: reason)
            return
        }

        statesByAppID[appID] = .launching
        lastRuntimeError = nil

        do {
            try await app.runApp()
            statesByAppID[appID] = app.isAppRunning ? .running : .stopped
            recordActivity(
                kind: .launched,
                title: "Launched \(app.displayName)",
                detail: app.bundleIdentifier
            )
        } catch {
            let message = error.localizedDescription
            statesByAppID[appID] = .failed(message)
            lastRuntimeError = message
            recordActivity(
                kind: .error,
                title: "Launch failed: \(app.displayName)",
                detail: message
            )
        }
    }

    // MARK: - Activity Persistence

    func recordActivity(kind: VYNEXActivityEvent.Kind, title: String, detail: String) {
        let event = VYNEXActivityEvent(kind: kind, title: title, detail: detail)
        recentActivities.insert(event, at: 0)
        if recentActivities.count > maxStoredActivities {
            recentActivities = Array(recentActivities.prefix(maxStoredActivities))
        }
        saveActivities()
    }

    func clearActivities() {
        recentActivities.removeAll()
        UserDefaults.standard.removeObject(forKey: activitiesStorageKey)
    }

    private func loadActivities() {
        guard let data = UserDefaults.standard.data(forKey: activitiesStorageKey),
              let decoded = try? JSONDecoder().decode([VYNEXActivityEvent].self, from: data) else {
            return
        }
        recentActivities = decoded
    }

    private func saveActivities() {
        guard let data = try? JSONEncoder().encode(recentActivities) else { return }
        UserDefaults.standard.set(data, forKey: activitiesStorageKey)
    }
}
