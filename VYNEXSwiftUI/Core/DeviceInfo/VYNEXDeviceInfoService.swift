//
//  VYNEXDeviceInfoService.swift
//  VYNEX
//
//  Real device, storage, memory, and system diagnostics using public iOS/Darwin APIs.
//  Never fabricates values; returns "Unavailable" when an API cannot supply a value.
//

import Darwin
import Foundation
import SwiftUI
import UIKit

// MARK: - Storage Calculation Utilities

enum VYNEXStorageCalculator {
    static func directorySize(at url: URL) -> Int64 {
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { return 0 }
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey]
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: [],
            errorHandler: nil
        ) else {
            return 0
        }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: keys),
                  values.isRegularFile == true else { continue }
            if let allocated = values.totalFileAllocatedSize {
                total += Int64(allocated)
            } else if let size = values.fileSize {
                total += Int64(size)
            }
        }
        return total
    }

    static func formatBytes(_ bytes: Int64?) -> String {
        guard let bytes, bytes >= 0 else { return "Unavailable" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    static func formatMemoryBytes(_ bytes: UInt64?) -> String {
        guard let bytes else { return "Unavailable" }
        return ByteCountFormatter.string(fromByteCount: Int64(clamping: bytes), countStyle: .memory)
    }
}

// MARK: - Device Cutout Style (for illustrative visualization)

enum VYNEXDeviceCutoutStyle {
    case dynamicIsland
    case notch
    case classic
}

// MARK: - Snapshots

struct VYNEXDeviceIdentitySnapshot {
    let modelName: String
    let hardwareIdentifier: String
    let iOSVersion: String
    let osBuildNumber: String
    let screenPoints: String
    let screenPixels: String
    let screenScale: String
    let architecture: String
    let appVersion: String
    let appBuild: String
    let cutoutStyle: VYNEXDeviceCutoutStyle
    let isPad: Bool
}

struct VYNEXStorageSnapshot {
    let totalBytes: Int64?
    let usedBytes: Int64?
    let availableBytes: Int64?
    let usageFraction: Double?
    let vynexSandboxBytes: Int64
    let importedAppsBytes: Int64
    let libraryDirectoryBytes: Int64

    var usagePercentageText: String {
        guard let usageFraction else { return "Unavailable" }
        return String(format: "%.1f%%", usageFraction * 100.0)
    }

    var vynexOtherBytes: Int64 {
        max(0, vynexSandboxBytes - importedAppsBytes)
    }

    var systemAndOtherUsedBytes: Int64 {
        guard let usedBytes else { return 0 }
        return max(0, usedBytes - max(vynexSandboxBytes, importedAppsBytes))
    }
}

struct VYNEXMemorySnapshot {
    let physicalMemoryBytes: UInt64
    let processResidentBytes: UInt64?
    let processFootprintBytes: UInt64?
    let memoryPressureLabel: String
    let thermalStateLabel: String
    let resourceWarnings: [String]
}

struct VYNEXSystemSnapshot {
    let operatingSystem: String
    let systemVersion: String
    let buildNumber: String
    let runtimeMode: String
    let jitAvailability: String
    let lastRefresh: Date
    let diagnosticStatus: String
    let diagnosticNotes: [String]
}

// MARK: - Device Info Service

@MainActor
final class VYNEXDeviceInfoService: ObservableObject {
    static let shared = VYNEXDeviceInfoService()

    @Published private(set) var deviceIdentity: VYNEXDeviceIdentitySnapshot
    @Published private(set) var storageSnapshot: VYNEXStorageSnapshot?
    @Published private(set) var memorySnapshot: VYNEXMemorySnapshot
    @Published private(set) var systemSnapshot: VYNEXSystemSnapshot
    @Published private(set) var isRefreshingStorage = false

    private var memoryPressureSource: DispatchSourceMemoryPressure?
    private var currentMemoryPressure: String = "Normal"
    private var refreshTask: Task<Void, Never>?
    private var lastStorageRefreshDate: Date?
    private var backgroundObserver: NSObjectProtocol?

    private init() {
        // Never query UIWindow.safeAreaInsets inside singleton init() — doing so can re-enter
        // SwiftUI AttributeGraph and cause a recursive dispatch_once deadlock on Thread 0.
        let identity = Self.collectDeviceIdentity(allowWindowInset: false)
        self.deviceIdentity = identity
        self.memorySnapshot = Self.collectMemorySnapshot(pressureLabel: "Normal", availableStorageBytes: nil)
        self.systemSnapshot = Self.collectSystemSnapshot(identity: identity, pressureLabel: "Normal", availableStorageBytes: nil)
        startMemoryPressureMonitor()
        backgroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshTask?.cancel()
                self?.refreshTask = nil
                self?.isRefreshingStorage = false
            }
        }
    }

    deinit {
        memoryPressureSource?.cancel()
        refreshTask?.cancel()
        if let observer = backgroundObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// Lightweight refresh used on view appearances: avoids cancelling an in-flight scan
    /// or re-walking the sandbox filesystem if refreshed recently, while keeping RAM metrics live.
    func refreshIfNeeded(maxAge: TimeInterval = 20) {
        if isRefreshingStorage {
            return
        }
        if let last = lastStorageRefreshDate,
           storageSnapshot != nil,
           Date().timeIntervalSince(last) < maxAge {
            memorySnapshot = Self.collectMemorySnapshot(
                pressureLabel: currentMemoryPressure,
                availableStorageBytes: storageSnapshot?.availableBytes
            )
            return
        }
        refreshAll()
    }

    func refreshAll() {
        refreshTask?.cancel()
        isRefreshingStorage = true

        let identity = Self.collectDeviceIdentity(allowWindowInset: false)
        self.deviceIdentity = identity
        let pressure = currentMemoryPressure

        refreshTask = Task {
            let storage = await Task.detached(priority: .utility) {
                Self.collectStorageSnapshot()
            }.value

            guard !Task.isCancelled else { return }

            let updatedIdentity = Self.collectDeviceIdentity(allowWindowInset: true)
            self.deviceIdentity = updatedIdentity
            self.lastStorageRefreshDate = Date()
            self.storageSnapshot = storage
            self.memorySnapshot = Self.collectMemorySnapshot(
                pressureLabel: pressure,
                availableStorageBytes: storage.availableBytes
            )
            self.systemSnapshot = Self.collectSystemSnapshot(
                identity: updatedIdentity,
                pressureLabel: pressure,
                availableStorageBytes: storage.availableBytes
            )
            self.isRefreshingStorage = false
        }
    }

    // MARK: - Memory Pressure Monitor (Public GCD API)

    private func startMemoryPressureMonitor() {
        let source = DispatchSource.makeMemoryPressureSource(
            eventMask: [.normal, .warning, .critical],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            guard let self, let source = self.memoryPressureSource else { return }
            let event = source.data
            if event.contains(.critical) {
                self.currentMemoryPressure = "Critical"
                VYNEXRuntimeService.clearIconCache()
            } else if event.contains(.warning) {
                self.currentMemoryPressure = "Warning"
                VYNEXRuntimeService.clearIconCache()
            } else {
                self.currentMemoryPressure = "Normal"
            }
            self.memorySnapshot = Self.collectMemorySnapshot(
                pressureLabel: self.currentMemoryPressure,
                availableStorageBytes: self.storageSnapshot?.availableBytes
            )
        }
        source.resume()
        self.memoryPressureSource = source
    }

    // MARK: - Public Sysctl Helpers

    nonisolated static func sysctlString(_ name: String) -> String? {
        var size: Int = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else {
            return nil
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else {
            return nil
        }
        let value = String(cString: buffer)
        return value.isEmpty ? nil : value
    }

    nonisolated static func hardwareMachineIdentifier() -> String {
        #if targetEnvironment(simulator)
        if let simModel = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"], !simModel.isEmpty {
            return "\(simModel) (Simulator)"
        }
        #endif
        var systemInfo = utsname()
        uname(&systemInfo)
        let machine = withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        if !machine.isEmpty {
            return machine
        }
        return sysctlString("hw.machine") ?? "Unavailable"
    }

    // MARK: - Snapshot Collectors

    private static func collectDeviceIdentity(allowWindowInset: Bool = false) -> VYNEXDeviceIdentitySnapshot {
        let rawMachine = hardwareMachineIdentifier()
        let baseIdentifier = rawMachine.replacingOccurrences(of: " (Simulator)", with: "")
        let marketingName = mapHardwareIdentifierToModelName(baseIdentifier) ?? UIDevice.current.model
        let osVersion = UIDevice.current.systemVersion.isEmpty ? "Unavailable" : UIDevice.current.systemVersion
        let osBuild = sysctlString("kern.osversion") ?? "Unavailable"

        let activeScreen = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen ?? UIScreen.main
        let bounds = activeScreen.bounds.size
        let nativeBounds = activeScreen.nativeBounds.size
        let scale = activeScreen.scale

        let arch: String
        #if arch(arm64)
        arch = "arm64"
        #elseif arch(x86_64)
        arch = "x86_64"
        #elseif arch(arm)
        arch = "arm32"
        #else
        arch = "Unavailable"
        #endif

        let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unavailable"
        let appBuild = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unavailable"

        let cutoutStyle = detectCutoutStyle(baseIdentifier: baseIdentifier, allowWindowInset: allowWindowInset)
        let isPad = UIDevice.current.userInterfaceIdiom == .pad

        return VYNEXDeviceIdentitySnapshot(
            modelName: marketingName,
            hardwareIdentifier: rawMachine,
            iOSVersion: osVersion,
            osBuildNumber: osBuild,
            screenPoints: "\(Int(bounds.width)) × \(Int(bounds.height)) pt",
            screenPixels: "\(Int(nativeBounds.width)) × \(Int(nativeBounds.height)) px",
            screenScale: String(format: "%.0fx", scale),
            architecture: arch,
            appVersion: appVersion,
            appBuild: appBuild,
            cutoutStyle: cutoutStyle,
            isPad: isPad
        )
    }

    private static func detectCutoutStyle(baseIdentifier: String, allowWindowInset: Bool = false) -> VYNEXDeviceCutoutStyle {
        if UIDevice.current.userInterfaceIdiom == .pad {
            return .classic
        }
        // Only inspect UIWindow.safeAreaInsets outside singleton init() after scene layout is ready.
        if allowWindowInset {
            let topInset = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first(where: { $0.isKeyWindow })?
                .safeAreaInsets.top ?? 0

            if topInset >= 52 {
                return .dynamicIsland
            }
            if topInset >= 44 {
                return .notch
            }
        }
        // Deterministic hardware-identifier classification (safe during init and before layout)
        if baseIdentifier == "iPhone17,5" {
            return .notch // iPhone 16e uses a notch, not Dynamic Island
        }
        if baseIdentifier.hasPrefix("iPhone15,") || baseIdentifier.hasPrefix("iPhone16,") ||
            baseIdentifier.hasPrefix("iPhone17,") || baseIdentifier.hasPrefix("iPhone18,") {
            return .dynamicIsland
        }
        if baseIdentifier.hasPrefix("iPhone10,3") || baseIdentifier.hasPrefix("iPhone10,6") ||
            baseIdentifier.hasPrefix("iPhone11,") || baseIdentifier.hasPrefix("iPhone12,") ||
            baseIdentifier.hasPrefix("iPhone13,") || baseIdentifier.hasPrefix("iPhone14,") {
            if baseIdentifier == "iPhone12,8" || baseIdentifier == "iPhone14,6" {
                return .classic // iPhone SE 2nd / 3rd gen
            }
            return .notch
        }
        return .classic
    }

    nonisolated private static func collectStorageSnapshot() -> VYNEXStorageSnapshot {
        let homeURL = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        var totalBytes: Int64?
        var availableBytes: Int64?

        if let values = try? homeURL.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ]) {
            if let total = values.volumeTotalCapacity {
                totalBytes = Int64(total)
            }
            if let importantAvail = values.volumeAvailableCapacityForImportantUsage {
                availableBytes = importantAvail
            } else if let avail = values.volumeAvailableCapacity {
                availableBytes = Int64(avail)
            }
        }

        if totalBytes == nil || availableBytes == nil,
           let attrs = try? FileManager.default.attributesOfFileSystem(forPath: homeURL.path) {
            if totalBytes == nil {
                totalBytes = (attrs[.systemSize] as? NSNumber)?.int64Value
            }
            if availableBytes == nil {
                availableBytes = (attrs[.systemFreeSize] as? NSNumber)?.int64Value
            }
        }

        let usedBytes: Int64?
        let usageFraction: Double?
        if let total = totalBytes, let avail = availableBytes, total > 0 {
            let used = max(0, total - avail)
            usedBytes = used
            usageFraction = min(1.0, max(0.0, Double(used) / Double(total)))
        } else {
            usedBytes = nil
            usageFraction = nil
        }

        let appsPrefix = LCPath.bundlePath.standardizedFileURL.path + "/"
        let libraryPrefix = homeURL.appendingPathComponent("Library", isDirectory: true).standardizedFileURL.path + "/"

        var vynexSandboxBytes: Int64 = 0
        var importedAppsBytes: Int64 = 0
        var libraryBytes: Int64 = 0

        let keys: Set<URLResourceKey> = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey]
        if let enumerator = FileManager.default.enumerator(
            at: homeURL,
            includingPropertiesForKeys: Array(keys),
            options: [],
            errorHandler: nil
        ) {
            for case let fileURL as URL in enumerator {
                guard let values = try? fileURL.resourceValues(forKeys: keys),
                      values.isRegularFile == true else { continue }
                let size = Int64(values.totalFileAllocatedSize ?? values.fileSize ?? 0)
                vynexSandboxBytes += size
                let path = fileURL.standardizedFileURL.path
                if path.hasPrefix(appsPrefix) {
                    importedAppsBytes += size
                } else if path.hasPrefix(libraryPrefix) {
                    libraryBytes += size
                }
            }
        }

        if LCPath.lcGroupBundlePath.standardizedFileURL.path != LCPath.bundlePath.standardizedFileURL.path {
            importedAppsBytes += VYNEXStorageCalculator.directorySize(at: LCPath.lcGroupBundlePath)
        }

        return VYNEXStorageSnapshot(
            totalBytes: totalBytes,
            usedBytes: usedBytes,
            availableBytes: availableBytes,
            usageFraction: usageFraction,
            vynexSandboxBytes: vynexSandboxBytes,
            importedAppsBytes: importedAppsBytes,
            libraryDirectoryBytes: libraryBytes
        )
    }

    private static func collectMemorySnapshot(pressureLabel: String, availableStorageBytes: Int64?) -> VYNEXMemorySnapshot {
        let physical = ProcessInfo.processInfo.physicalMemory

        var basicInfo = mach_task_basic_info()
        var basicCount = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
        let basicResult: kern_return_t = withUnsafeMutablePointer(to: &basicInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(basicCount)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &basicCount)
            }
        }
        let residentBytes: UInt64? = (basicResult == KERN_SUCCESS) ? basicInfo.resident_size : nil

        var vmInfo = task_vm_info_data_t()
        var vmCount = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let vmResult: kern_return_t = withUnsafeMutablePointer(to: &vmInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(vmCount)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &vmCount)
            }
        }
        let footprintBytes: UInt64? = (vmResult == KERN_SUCCESS) ? vmInfo.phys_footprint : nil

        let thermal = ProcessInfo.processInfo.thermalState
        let thermalLabel: String
        switch thermal {
        case .nominal: thermalLabel = "Nominal"
        case .fair: thermalLabel = "Fair"
        case .serious: thermalLabel = "Serious"
        case .critical: thermalLabel = "Critical"
        @unknown default: thermalLabel = "Unknown"
        }

        var warnings: [String] = []
        if pressureLabel == "Critical" {
            warnings.append("Critical system memory pressure detected.")
        } else if pressureLabel == "Warning" {
            warnings.append("Elevated system memory pressure.")
        }
        if thermal == .serious || thermal == .critical {
            warnings.append("Device thermal state is \(thermalLabel.lowercased()).")
        }
        if let avail = availableStorageBytes, avail < 1_000_000_000 {
            warnings.append("Low available storage (< 1 GB free).")
        }

        return VYNEXMemorySnapshot(
            physicalMemoryBytes: physical,
            processResidentBytes: residentBytes,
            processFootprintBytes: footprintBytes,
            memoryPressureLabel: pressureLabel,
            thermalStateLabel: thermalLabel,
            resourceWarnings: warnings
        )
    }

    private static func collectSystemSnapshot(
        identity: VYNEXDeviceIdentitySnapshot,
        pressureLabel: String,
        availableStorageBytes: Int64?
    ) -> VYNEXSystemSnapshot {
        let runtimeService = VYNEXRuntimeService.shared
        let jitStatus: String
        #if targetEnvironment(simulator)
        jitStatus = "Not supported (Simulator)"
        #else
        if VYNEXRuntimeService.isJITCurrentlyEnabled() {
            jitStatus = "Active (CS_DEBUGGED)"
        } else if runtimeService.isJITLessConfigured {
            jitStatus = "Inactive (JIT-Less mode available)"
        } else {
            jitStatus = "Not detected (requires external JIT enabler)"
        }
        #endif

        var notes: [String] = []
        if runtimeService.isSimulator {
            notes.append("Running in iOS Simulator; guest IPA execution requires a real device.")
        } else if !runtimeService.isJITLessConfigured && !VYNEXRuntimeService.isJITCurrentlyEnabled() {
            notes.append("Configure a JIT-Less certificate in Settings or attach a JIT enabler to launch guest apps.")
        }
        let groupID = LCSharedUtils.appGroupID()
        if groupID == nil || groupID == "Unknown" {
            notes.append("Shared App Group container is not active; multi-instance sharing is disabled.")
        }
        if pressureLabel != "Normal" {
            notes.append("Memory pressure state: \(pressureLabel).")
        }
        if let avail = availableStorageBytes, avail < 1_000_000_000 {
            notes.append("Available storage is below 1 GB.")
        }

        let diagStatus: String
        if runtimeService.isSimulator {
            diagStatus = "Simulator Mode"
        } else if notes.isEmpty {
            diagStatus = "Healthy"
        } else {
            diagStatus = "Attention Recommended"
        }

        return VYNEXSystemSnapshot(
            operatingSystem: UIDevice.current.systemName,
            systemVersion: identity.iOSVersion,
            buildNumber: identity.osBuildNumber,
            runtimeMode: runtimeService.runtimeModeSummary,
            jitAvailability: jitStatus,
            lastRefresh: Date(),
            diagnosticStatus: diagStatus,
            diagnosticNotes: notes
        )
    }

    // MARK: - Known Hardware Identifier Map (Common iPhone / iPad Models)

    private static func mapHardwareIdentifierToModelName(_ identifier: String) -> String? {
        let map: [String: String] = [
            "iPhone12,1": "iPhone 11",
            "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max",
            "iPhone12,8": "iPhone SE (2nd generation)",
            "iPhone13,1": "iPhone 12 mini",
            "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro",
            "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,2": "iPhone 13 Pro",
            "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 mini",
            "iPhone14,5": "iPhone 13",
            "iPhone14,6": "iPhone SE (3rd generation)",
            "iPhone14,7": "iPhone 14",
            "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro",
            "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            "iPhone17,5": "iPhone 16e"
        ]
        return map[identifier]
    }
}
