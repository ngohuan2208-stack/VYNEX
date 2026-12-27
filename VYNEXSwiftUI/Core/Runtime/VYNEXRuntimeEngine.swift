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

// MARK: - Launch Mode

enum VYNEXLaunchMode: String, CaseIterable, Identifiable {
    case standalone = "standalone"
    case window = "window"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .standalone:
            return VYNEXL10n.t("Full-Screen (Classic)", vi: "Toàn màn hình (Kiểu gốc)")
        case .window:
            return VYNEXL10n.t("Multitask Window", vi: "Cửa sổ đa nhiệm")
        }
    }

    var shortLabel: String {
        switch self {
        case .standalone:
            return VYNEXL10n.t("Full-Screen", vi: "Toàn màn hình")
        case .window:
            return VYNEXL10n.t("Window", vi: "Cửa sổ")
        }
    }

    var symbolName: String {
        switch self {
        case .standalone: return "rectangle.inset.filled"
        case .window: return "macwindow.on.rectangle"
        }
    }
}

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
        case .notImported: return VYNEXL10n.t("Not Imported", vi: "Chưa nhập")
        case .ready: return VYNEXL10n.t("Ready", vi: "Sẵn sàng")
        case .launching: return VYNEXL10n.t("Launching", vi: "Đang mở")
        case .running: return VYNEXL10n.t("Running", vi: "Đang chạy")
        case .stopped: return VYNEXL10n.t("Stopped", vi: "Đã dừng")
        case .failed: return VYNEXL10n.t("Failed", vi: "Lỗi")
        case .unsupported: return VYNEXL10n.t("Unsupported", vi: "Không hỗ trợ")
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

// MARK: - Bounded Icon Memory Cache

private enum VYNEXIconMemoryCache {
    static let shared: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 60
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()

    static func clear() {
        shared.removeAllObjects()
    }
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
            let cost = Int(icon.size.width * icon.size.height * icon.scale * icon.scale * 4)
            VYNEXIconMemoryCache.shared.setObject(icon, forKey: key, cost: max(cost, 4096))
            return icon
        }
        return nil
    }
}

// MARK: - Runtime Service

@MainActor
final class VYNEXRuntimeService: ObservableObject {
    static let shared = VYNEXRuntimeService()
    nonisolated static let launchModeDefaultsKey = "VYNEXDefaultLaunchMode"

    @Published private(set) var statesByAppID: [String: VYNEXRuntimeState] = [:]
    @Published private(set) var recentActivities: [VYNEXActivityEvent] = []
    @Published private(set) var lastRuntimeError: String?

    private let activitiesStorageKey = "VYNEXRecentActivitiesV1"
    private let maxStoredActivities = 25
    private var memoryWarningObserver: NSObjectProtocol?

    var defaultLaunchMode: VYNEXLaunchMode {
        let raw = UserDefaults.standard.string(forKey: Self.launchModeDefaultsKey) ?? VYNEXLaunchMode.standalone.rawValue
        return VYNEXLaunchMode(rawValue: raw) ?? .standalone
    }

    private init() {
        loadActivities()
        memoryWarningObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { _ in
            VYNEXIconMemoryCache.clear()
        }
    }

    deinit {
        if let observer = memoryWarningObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    nonisolated static func clearIconCache() {
        VYNEXIconMemoryCache.clear()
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
            return VYNEXL10n.t("iOS Simulator", vi: "Trình giả lập iOS")
        }
        if Self.isJITCurrentlyEnabled() {
            return isJITLessConfigured ? "JIT + JIT-Less" : "JIT Active"
        }
        if isJITLessConfigured {
            return VYNEXL10n.t("JIT-Less Ready", vi: "JIT-Less sẵn sàng")
        }
        return VYNEXL10n.t("JIT Required", vi: "Cần JIT / Chứng chỉ")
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
        notes.append("iOS Simulator cannot run ARM64 guest IPAs.")
        status = .unsupported("Requires a physical iOS device.")
        #endif

        if isEncrypted {
            notes.append("FairPlay-encrypted binary (cryptid != 0). Decrypted IPA required.")
            status = .unsupported("Encrypted IPA binary cannot be loaded.")
        }

        if appInfo.is32bit {
            notes.append("32-bit binary: requires JIT + translation layer.")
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
            notes.append("Configured to require JIT before launch.")
        } else if LCSharedUtils.certificatePassword() == nil {
            notes.append("No JIT-Less certificate configured. Import one in Settings or enable JIT.")
        }

        if extensionCount > 0 {
            notes.append("Contains \(extensionCount) app extension(s) subject to iOS sandbox limits.")
        }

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

    func launch(app: LCAppModel, mode: VYNEXLaunchMode? = nil) async {
        let appID = app.id
        if isSimulator {
            let reason = VYNEXL10n.t(
                "Guest IPA execution requires a physical iOS device.",
                vi: "Chạy IPA khách yêu cầu thiết bị iOS thật (không hỗ trợ Simulator)."
            )
            statesByAppID[appID] = .unsupported(reason)
            lastRuntimeError = reason
            recordActivity(kind: .error, title: "Launch blocked: \(app.displayName)", detail: reason)
            return
        }

        let effectiveMode = mode ?? defaultLaunchMode
        let useMultitaskWindow = (effectiveMode == .window)

        // Ensure LCAppModel has a live delegate so JIT & multitask handoffs never silently abort.
        if app.delegate == nil {
            app.delegate = self
        }

        statesByAppID[appID] = .launching
        lastRuntimeError = nil

        do {
            try await app.runApp(multitask: useMultitaskWindow)
            statesByAppID[appID] = app.isAppRunning ? .running : .ready
            recordActivity(
                kind: .launched,
                title: "Launched \(app.displayName)",
                detail: "\(effectiveMode.shortLabel) • \(app.bundleIdentifier)"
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

// MARK: - LCAppModelDelegate

extension VYNEXRuntimeService: LCAppModelDelegate {
    func closeNavigationView() {}

    func changeAppVisibility(app: LCAppModel) {}

    func jitLaunch(appName: String, classicMode: UInt) async {
        await jitLaunch(withScript: "", appName: appName, classicMode: classicMode)
    }

    func jitLaunch(withScript script: String, appName: String, classicMode: UInt) async {
        _ = await LCUtils.askForJIT(withScript: script, appName: appName, classicMode: classicMode) { _ in }
        LCSharedUtils.launchToGuestApp(withClassicMode: classicMode)
    }

    func jitLaunch(withPID pid: Int, withScript script: String?, appName: String) async {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let encodedData = script?.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)
        let jitEnabler = JITEnablerType(rawValue: LCUtils.appGroupUserDefault.integer(forKey: "LCJITEnablerType"))

        if jitEnabler == .StosDebug || jitEnabler == .StosDebugLC {
            let encoded = encodedData.map { "&script=\($0)" } ?? ""
            let raw = "stosdebug://enableJIT?bundleId=\(bundleID)&appName=\(appName)&pid=\(pid)&forcePID=true\(encoded)"
            if let url = URL(string: raw) {
                await UIApplication.shared.open(url)
            }
            return
        }

        let encoded = encodedData.map { "&script-data=\($0)" } ?? ""
        let raw = "stikjit://enable-jit?bundle-id=\(bundleID)&pid=\(pid)\(encoded)"
        if let url = URL(string: raw) {
            await UIApplication.shared.open(url)
        }
    }

    func showRunWhenMultitaskAlert() async -> Bool? {
        // Allow seamless switch from active multitask windows to standalone full-screen launch.
        return true
    }
}
