//
//  VYNEXIPAParser.swift
//  VYNEX
//
//  Real IPA archive validation, libarchive extraction, Info.plist parsing,
//  Mach-O architecture & encryption inspection, icon extraction, storage
//  verification, duplicate detection, and container installation.
//

import Foundation
import MachO
import UIKit

// MARK: - Mach-O Inspector

struct VYNEXMachOInfo: Equatable {
    let architectures: [String]
    let isEncrypted: Bool
    let is32BitOnly: Bool
}

enum VYNEXMachOInspector {
    static func inspect(executableURL: URL) -> VYNEXMachOInfo {
        guard let handle = try? FileHandle(forReadingFrom: executableURL) else {
            return VYNEXMachOInfo(architectures: [], isEncrypted: false, is32BitOnly: false)
        }
        defer { try? handle.close() }

        guard let headerData = try? handle.read(upToCount: 4096), headerData.count >= 8 else {
            return VYNEXMachOInfo(architectures: [], isEncrypted: false, is32BitOnly: false)
        }

        let magic = headerData.withUnsafeBytes { $0.load(as: UInt32.self) }
        var archs: [String] = []

        if magic == FAT_MAGIC || magic == FAT_CIGAM {
            let isSwapped = (magic == FAT_CIGAM)
            let rawNfat = headerData.withUnsafeBytes { $0.load(fromByteOffset: 4, as: UInt32.self) }
            let nfat = isSwapped ? rawNfat.byteSwapped : rawNfat
            let maxSlices = min(Int(nfat), 16)
            for i in 0..<maxSlices {
                let offset = 8 + i * 20
                guard offset + 8 <= headerData.count else { break }
                let rawCPU = headerData.withUnsafeBytes { $0.load(fromByteOffset: offset, as: UInt32.self) }
                let rawSub = headerData.withUnsafeBytes { $0.load(fromByteOffset: offset + 4, as: UInt32.self) }
                let cpuType = cpu_type_t(bitPattern: isSwapped ? rawCPU.byteSwapped : rawCPU)
                let cpuSubtype = cpu_subtype_t(bitPattern: isSwapped ? rawSub.byteSwapped : rawSub)
                let name = architectureName(cpuType: cpuType, cpuSubtype: cpuSubtype)
                if !archs.contains(name) {
                    archs.append(name)
                }
            }
        } else if magic == MH_MAGIC_64 || magic == MH_CIGAM_64 || magic == MH_MAGIC || magic == MH_CIGAM {
            let isSwapped = (magic == MH_CIGAM_64 || magic == MH_CIGAM)
            let rawCPU = headerData.withUnsafeBytes { $0.load(fromByteOffset: 4, as: UInt32.self) }
            let rawSub = headerData.withUnsafeBytes { $0.load(fromByteOffset: 8, as: UInt32.self) }
            let cpuType = cpu_type_t(bitPattern: isSwapped ? rawCPU.byteSwapped : rawCPU)
            let cpuSubtype = cpu_subtype_t(bitPattern: isSwapped ? rawSub.byteSwapped : rawSub)
            archs.append(architectureName(cpuType: cpuType, cpuSubtype: cpuSubtype))
        }

        var encrypted = false
        _ = LCParseMachO(executableURL.path, true) { _, header, _, _, _ in
            if let header, LCIsMachOEncrypted(header) {
                encrypted = true
            }
        }

        let has64Bit = archs.contains { $0.contains("64") }
        let has32Bit = archs.contains { $0 == "armv7" || $0 == "armv7s" || $0 == "arm32" || $0 == "i386" }
        return VYNEXMachOInfo(
            architectures: archs,
            isEncrypted: encrypted,
            is32BitOnly: has32Bit && !has64Bit
        )
    }

    private static func architectureName(cpuType: cpu_type_t, cpuSubtype: cpu_subtype_t) -> String {
        let maskedSubtype = cpuSubtype & ~cpu_subtype_t(bitPattern: 0xFF00_0000)
        switch cpuType {
        case CPU_TYPE_ARM64:
            return maskedSubtype == CPU_SUBTYPE_ARM64E ? "arm64e" : "arm64"
        case CPU_TYPE_ARM64_32:
            return "arm64_32"
        case CPU_TYPE_ARM:
            switch maskedSubtype {
            case CPU_SUBTYPE_ARM_V7S: return "armv7s"
            case CPU_SUBTYPE_ARM_V7: return "armv7"
            default: return "arm32"
            }
        case CPU_TYPE_X86_64:
            return "x86_64"
        case CPU_TYPE_I386:
            return "i386"
        default:
            return "unknown(\(cpuType))"
        }
    }
}

// MARK: - IPA Inspection & Import Errors

enum VYNEXImportError: LocalizedError {
    case fileNotFound
    case invalidFileType(String)
    case corruptedArchive
    case extractionFailed(Int32)
    case missingPayloadDirectory
    case missingAppBundle
    case missingInfoPlist
    case missingBundleIdentifier
    case insufficientStorage(requiredBytes: Int64, availableBytes: Int64)
    case storageUnavailable
    case duplicateApplication(bundleID: String)
    case appInfoInitializationFailed
    case cancelled

    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            return "The selected IPA file could not be found or read."
        case .invalidFileType(let ext):
            return "Unsupported file type '.\(ext)'. Please select a valid .ipa or .tipa archive."
        case .corruptedArchive:
            return "The selected file does not have a valid ZIP/IPA header and may be corrupted."
        case .extractionFailed(let code):
            return "Archive extraction failed (libarchive status \(code)). The IPA may be incomplete or corrupted."
        case .missingPayloadDirectory:
            return "Invalid IPA structure: missing 'Payload/' directory."
        case .missingAppBundle:
            return "Invalid IPA structure: no '.app' bundle found inside 'Payload/'."
        case .missingInfoPlist:
            return "Missing or unreadable 'Info.plist' inside the application bundle."
        case .missingBundleIdentifier:
            return "Application metadata is incomplete: 'CFBundleIdentifier' is missing."
        case .insufficientStorage(let required, let available):
            let reqStr = ByteCountFormatter.string(fromByteCount: required, countStyle: .file)
            let availStr = ByteCountFormatter.string(fromByteCount: available, countStyle: .file)
            return "Insufficient device storage. Need approximately \(reqStr), but only \(availStr) is available."
        case .storageUnavailable:
            return "Unable to query available filesystem storage."
        case .duplicateApplication(let bundleID):
            return "An application with Bundle ID '\(bundleID)' is already imported."
        case .appInfoInitializationFailed:
            return "Failed to initialize application metadata after copying the bundle."
        case .cancelled:
            return "Import was cancelled."
        }
    }
}

// MARK: - Staged IPA Metadata

struct VYNEXStagedIPA {
    let sourceURL: URL
    let stagingDirectory: URL
    let appBundleURL: URL
    let appBundleName: String
    let displayName: String
    let bundleIdentifier: String
    let version: String
    let buildNumber: String
    let minimumOSVersion: String
    let executableName: String?
    let architectures: [String]
    let isEncrypted: Bool
    let is32BitOnly: Bool
    let archiveSizeBytes: Int64
    let extractedSizeBytes: Int64
    let availableStorageBytes: Int64
    let iconImage: UIImage?
    let warnings: [String]
}

enum VYNEXDuplicateResolution {
    case installAsNewCopy
    case replace(LCAppModel)
}

struct VYNEXImportCompletion {
    let appModel: LCAppModel
    let signingWarning: String?
    let installedPath: URL
}

// MARK: - IPA Importer Service

enum VYNEXIPAParser {
    /// Validates and extracts an IPA archive into an isolated temporary staging directory,
    /// parses Info.plist, inspects Mach-O architectures, extracts the app icon, and checks storage.
    static func stageAndInspect(
        ipaURL: URL,
        progressHandler: @escaping @Sendable (Double, String) -> Void
    ) async throws -> VYNEXStagedIPA {
        try Task.checkCancellation()

        return try await Task.detached(priority: .userInitiated) {
            let scopedAccess = ipaURL.startAccessingSecurityScopedResource()
            defer {
                if scopedAccess {
                    ipaURL.stopAccessingSecurityScopedResource()
                }
            }
            let fm = FileManager.default
            guard fm.fileExists(atPath: ipaURL.path) else {
                throw VYNEXImportError.fileNotFound
            }

            let ext = ipaURL.pathExtension.lowercased()
            guard ext == "ipa" || ext == "tipa" else {
                throw VYNEXImportError.invalidFileType(ext)
            }

            progressHandler(0.05, "Validating archive header…")
            let attrs = try fm.attributesOfItem(atPath: ipaURL.path)
            let archiveSize = (attrs[.size] as? NSNumber)?.int64Value ?? 0

            // Validate ZIP magic bytes without loading the full archive into memory
            guard let handle = try? FileHandle(forReadingFrom: ipaURL) else {
                throw VYNEXImportError.fileNotFound
            }
            let magicBytes = (try? handle.read(upToCount: 4)) ?? Data()
            try? handle.close()

            let validZIPMagic = magicBytes.count == 4 &&
                magicBytes[0] == 0x50 && magicBytes[1] == 0x4B &&
                ((magicBytes[2] == 0x03 && magicBytes[3] == 0x04) ||
                 (magicBytes[2] == 0x05 && magicBytes[3] == 0x06))
            guard validZIPMagic else {
                throw VYNEXImportError.corruptedArchive
            }

            try Task.checkCancellation()

            // Pre-check storage before unpacking (require at least 2x archive size + 32 MB safety margin)
            let availableBeforeExtract = try queryAvailableStorageBytes()
            let preflightRequired = max(archiveSize * 2, 32 * 1024 * 1024)
            if availableBeforeExtract < preflightRequired {
                throw VYNEXImportError.insufficientStorage(
                    requiredBytes: preflightRequired,
                    availableBytes: availableBeforeExtract
                )
            }

            // Create isolated staging directory
            let stagingDir = fm.temporaryDirectory
                .appendingPathComponent("VYNEX_IPA_\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: stagingDir, withIntermediateDirectories: true)

            do {
                progressHandler(0.15, "Extracting IPA archive…")
                let extractProgress = Progress(totalUnitCount: 100)
                let observation = extractProgress.observe(\.fractionCompleted, options: [.new]) { prog, _ in
                    let mapped = 0.15 + (prog.fractionCompleted * 0.55)
                    progressHandler(min(mapped, 0.70), "Extracting IPA archive…")
                }

                let rc = extract(ipaURL.path, stagingDir.path, extractProgress)
                observation.invalidate()

                try Task.checkCancellation()
                guard rc == 0 else {
                    throw VYNEXImportError.extractionFailed(rc)
                }

                progressHandler(0.75, "Inspecting Payload and Info.plist…")
                guard let appBundleURL = resolveAppBundleURL(in: stagingDir, fileManager: fm) else {
                    throw VYNEXImportError.missingPayloadDirectory
                }
                let appBundleName = appBundleURL.lastPathComponent
                let infoPlistURL = appBundleURL.appendingPathComponent("Info.plist")
                guard let infoDict = NSDictionary(contentsOf: infoPlistURL) as? [String: Any] else {
                    throw VYNEXImportError.missingInfoPlist
                }

                guard let bundleID = infoDict["CFBundleIdentifier"] as? String, !bundleID.isEmpty else {
                    throw VYNEXImportError.missingBundleIdentifier
                }

                let displayName = (infoDict["CFBundleDisplayName"] as? String)
                    ?? (infoDict["CFBundleName"] as? String)
                    ?? (appBundleName as NSString).deletingPathExtension
                let version = (infoDict["CFBundleShortVersionString"] as? String) ?? "Unavailable"
                let buildNumber = (infoDict["CFBundleVersion"] as? String) ?? "Unavailable"
                let minOS = (infoDict["MinimumOSVersion"] as? String) ?? "Unavailable"
                let executableName = infoDict["CFBundleExecutable"] as? String

                progressHandler(0.85, "Analyzing executable architecture…")
                var machOInfo = VYNEXMachOInfo(architectures: [], isEncrypted: false, is32BitOnly: false)
                if let executableName {
                    let execURL = appBundleURL.appendingPathComponent(executableName)
                    if fm.fileExists(atPath: execURL.path) {
                        machOInfo = VYNEXMachOInspector.inspect(executableURL: execURL)
                    }
                }

                progressHandler(0.92, "Extracting icon and checking storage…")
                let tempAppInfo = LCAppInfo(bundlePath: appBundleURL.path)
                let iconImage = tempAppInfo?.iconIsDarkIcon(false)
                let extractedSize = VYNEXStorageCalculator.directorySize(at: appBundleURL)
                let availableNow = try queryAvailableStorageBytes()

                var warnings: [String] = []
                if machOInfo.isEncrypted {
                    warnings.append("Binary appears FairPlay-encrypted and may fail to launch without decryption.")
                }
                if machOInfo.is32BitOnly {
                    warnings.append("32-bit only executable requires a 32-bit translation layer and JIT.")
                }
                if machOInfo.architectures.isEmpty {
                    warnings.append("Executable architecture could not be verified.")
                }
                if LCSharedUtils.certificatePassword() == nil {
                    warnings.append("No JIT-Less signing certificate configured. Signing may require a certificate in Settings.")
                }

                progressHandler(1.0, "Inspection complete.")
                return VYNEXStagedIPA(
                    sourceURL: ipaURL,
                    stagingDirectory: stagingDir,
                    appBundleURL: appBundleURL,
                    appBundleName: appBundleName,
                    displayName: displayName,
                    bundleIdentifier: bundleID,
                    version: version,
                    buildNumber: buildNumber,
                    minimumOSVersion: minOS,
                    executableName: executableName,
                    architectures: machOInfo.architectures,
                    isEncrypted: machOInfo.isEncrypted,
                    is32BitOnly: machOInfo.is32BitOnly,
                    archiveSizeBytes: archiveSize,
                    extractedSizeBytes: extractedSize,
                    availableStorageBytes: availableNow,
                    iconImage: iconImage,
                    warnings: warnings
                )
            } catch {
                try? fm.removeItem(at: stagingDir)
                throw error
            }
        }.value
    }

    /// Commits a previously staged IPA into VYNEX's Applications container,
    /// runs executable patching/signing when configured, saves metadata, and updates SharedModel.
    @MainActor
    static func commitImport(
        staged: VYNEXStagedIPA,
        duplicateResolution: VYNEXDuplicateResolution?,
        sharedModel: SharedModel,
        progressHandler: @escaping (Double, String) -> Void
    ) async throws -> VYNEXImportCompletion {
        let fm = FileManager.default
        defer {
            try? fm.removeItem(at: staged.stagingDirectory)
        }

        progressHandler(0.1, "Preparing application container…")
        try fm.createDirectory(at: LCPath.bundlePath, withIntermediateDirectories: true)

        let sanitizedBundleID = staged.bundleIdentifier.sanitizeNonACSII()
        var relativePath = "\(sanitizedBundleID).app"
        var destinationURL = LCPath.bundlePath.appendingPathComponent(relativePath)
        var appToReplace: LCAppModel? = nil

        if let resolution = duplicateResolution {
            switch resolution {
            case .installAsNewCopy:
                relativePath = "\(sanitizedBundleID)_\(Int(CFAbsoluteTimeGetCurrent())).app"
                destinationURL = LCPath.bundlePath.appendingPathComponent(relativePath)
            case .replace(let existing):
                appToReplace = existing
                relativePath = existing.appInfo.relativeBundlePath ?? relativePath
                if existing.uiIsShared {
                    destinationURL = LCPath.lcGroupBundlePath.appendingPathComponent(relativePath)
                } else {
                    destinationURL = LCPath.bundlePath.appendingPathComponent(relativePath)
                }
                if fm.fileExists(atPath: destinationURL.path) {
                    try fm.removeItem(at: destinationURL)
                }
            }
        } else if fm.fileExists(atPath: destinationURL.path) {
            throw VYNEXImportError.duplicateApplication(bundleID: staged.bundleIdentifier)
        }

        progressHandler(0.4, "Installing application bundle…")
        try fm.moveItem(at: staged.appBundleURL, to: destinationURL)

        guard let finalAppInfo = LCAppInfo(bundlePath: destinationURL.path) else {
            throw VYNEXImportError.appInfoInitializationFailed
        }
        finalAppInfo.relativeBundlePath = relativePath
        finalAppInfo.isShared = appToReplace?.uiIsShared ?? false

        progressHandler(0.65, "Patching and preparing runtime signature…")
        var signError: String?
        var signSuccess = false

        await withCheckedContinuation { continuation in
            if appToReplace?.uiDontSign ?? false || LCUtils.appGroupUserDefault.bool(forKey: "LCDontSignApp") {
                finalAppInfo.dontSign = true
            }
            finalAppInfo.patchExecAndSignIfNeed(completionHandler: { success, error in
                signSuccess = success
                signError = error
                continuation.resume()
            }, progressHandler: { _ in
                Task { @MainActor in
                    progressHandler(0.8, "Signing application binaries…")
                }
            }, forceSign: false)
        }

        if let appToReplace {
            LCAppModel.copy(fromApp: appToReplace, toAppInfo: finalAppInfo)
        } else {
            finalAppInfo.spoofSDKVersion = true
        }
        finalAppInfo.installationDate = Date()
        finalAppInfo.save()

        let newModel = LCAppModel(appInfo: finalAppInfo)
        if let appToReplace {
            if appToReplace.uiIsHidden {
                sharedModel.hiddenApps.removeAll { $0 == appToReplace }
                sharedModel.hiddenApps.append(newModel)
            } else {
                sharedModel.apps.removeAll { $0 == appToReplace }
                sharedModel.apps.append(newModel)
            }
        } else {
            sharedModel.apps.append(newModel)
            if let schemes = finalAppInfo.urlSchemes() as? [String], !schemes.isEmpty {
                var existingSchemes = Set(UserDefaults.lcShared().stringArray(forKey: "LCGuestURLSchemes") ?? [])
                existingSchemes.formUnion(schemes)
                UserDefaults.lcShared().set(Array(existingSchemes), forKey: "LCGuestURLSchemes")
            }
        }

        let signingWarning: String?
        if let signError, !signError.isEmpty {
            signingWarning = signSuccess
                ? "Imported with signing warning: \(signError.loc)"
                : "Imported, but signing did not complete: \(signError.loc)"
        } else {
            signingWarning = nil
        }

        VYNEXRuntimeService.shared.recordActivity(
            kind: .imported,
            title: "Imported \(newModel.displayName)",
            detail: "\(newModel.bundleIdentifier) • v\(newModel.version)"
        )

        progressHandler(1.0, "Import complete.")
        return VYNEXImportCompletion(
            appModel: newModel,
            signingWarning: signingWarning,
            installedPath: destinationURL
        )
    }

    private static func resolveAppBundleURL(in stagingDir: URL, fileManager fm: FileManager) -> URL? {
        func findApp(in directory: URL) -> URL? {
            guard let items = try? fm.contentsOfDirectory(atPath: directory.path) else { return nil }
            guard let appName = items.first(where: { $0.lowercased().hasSuffix(".app") }) else { return nil }
            let url = directory.appendingPathComponent(appName, isDirectory: true)
            var isDir: ObjCBool = false
            return (fm.fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue) ? url : nil
        }

        // 1. Standard Payload/ (exact or case-insensitive)
        if let topLevel = try? fm.contentsOfDirectory(atPath: stagingDir.path) {
            if let payloadName = topLevel.first(where: { $0.lowercased() == "payload" }) {
                let payloadURL = stagingDir.appendingPathComponent(payloadName, isDirectory: true)
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: payloadURL.path, isDirectory: &isDir), isDir.boolValue,
                   let appURL = findApp(in: payloadURL) {
                    return appURL
                }
            }

            // 2. Direct .app at archive root
            if let rootApp = findApp(in: stagingDir) {
                return rootApp
            }

            // 3. Single wrapper directory containing Payload/ or .app
            let visibleDirs = topLevel.filter { name in
                guard !name.hasPrefix("."), name != "__MACOSX" else { return false }
                let full = stagingDir.appendingPathComponent(name, isDirectory: true)
                var isDir: ObjCBool = false
                return fm.fileExists(atPath: full.path, isDirectory: &isDir) && isDir.boolValue
            }
            for dirName in visibleDirs {
                let wrapperURL = stagingDir.appendingPathComponent(dirName, isDirectory: true)
                if let nested = try? fm.contentsOfDirectory(atPath: wrapperURL.path),
                   let payloadName = nested.first(where: { $0.lowercased() == "payload" }),
                   let appURL = findApp(in: wrapperURL.appendingPathComponent(payloadName, isDirectory: true)) {
                    return appURL
                }
                if let appURL = findApp(in: wrapperURL) {
                    return appURL
                }
            }
        }
        return nil
    }

    static func cleanupStaging(_ staged: VYNEXStagedIPA?) {
        guard let dir = staged?.stagingDirectory else { return }
        try? FileManager.default.removeItem(at: dir)
    }

    static func queryAvailableStorageBytes() throws -> Int64 {
        let homeURL = URL(fileURLWithPath: NSHomeDirectory())
        if let values = try? homeURL.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
           let cap = values.volumeAvailableCapacityForImportantUsage {
            return cap
        }
        let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
        guard let free = attrs[.systemFreeSize] as? NSNumber else {
            throw VYNEXImportError.storageUnavailable
        }
        return free.int64Value
    }

    /// Removes orphaned VYNEX temporary staging folders and old backup ZIPs from tmp/.
    @discardableResult
    static func purgeStaleTemporaryFiles(olderThan age: TimeInterval = 3600) -> Int64 {
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory
        guard let items = try? fm.contentsOfDirectory(
            at: tmp,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey, .isDirectoryKey]
        ) else {
            return 0
        }
        let cutoff = Date().addingTimeInterval(-age)
        var reclaimed: Int64 = 0
        for url in items {
            let name = url.lastPathComponent
            let isVynexTemp = name.hasPrefix("VYNEX_IPA_") ||
                name.hasPrefix("VYNEX_Restore_") ||
                name.hasPrefix("VYNEX_Rollback_")
            guard isVynexTemp else { continue }
            let vals = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isDirectoryKey, .fileSizeKey])
            if age > 0, let mod = vals?.contentModificationDate, mod > cutoff {
                continue
            }
            if vals?.isDirectory == true {
                reclaimed += VYNEXStorageCalculator.directorySize(at: url)
            } else {
                reclaimed += Int64(vals?.fileSize ?? 0)
            }
            try? fm.removeItem(at: url)
        }
        return reclaimed
    }
}
