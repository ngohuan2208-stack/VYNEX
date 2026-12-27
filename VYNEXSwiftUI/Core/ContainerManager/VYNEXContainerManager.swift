//
//  VYNEXContainerManager.swift
//  VYNEX
//
//  Real container sizing, inspection, backup archiving, restore extraction,
//  and safe application removal for VYNEX.
//

import Foundation
import UIKit

enum VYNEXContainerError: LocalizedError {
    case missingContainer
    case backupArchiveFailed
    case invalidBackupArchive
    case restoreExtractionFailed(Int32)
    case missingAppBundle

    var errorDescription: String? {
        switch self {
        case .missingContainer:
            return "This application does not have a data container initialized yet."
        case .backupArchiveFailed:
            return "Failed to package the container directory into a ZIP backup archive."
        case .invalidBackupArchive:
            return "The selected file is not a valid ZIP backup archive."
        case .restoreExtractionFailed(let code):
            return "Failed to extract backup archive (status \(code))."
        case .missingAppBundle:
            return "Application bundle path could not be resolved."
        }
    }
}

struct VYNEXAppInspectionSummary {
    let bundleSizeBytes: Int64
    let containersSizeBytes: Int64
    let executableName: String
    let minimumOSVersion: String
    let urlSchemes: [String]
    let frameworkCount: Int
    let pluginCount: Int
    let entitlementsPreview: String?
}

enum VYNEXContainerManager {
    /// Calculates real bundle + data container disk footprint off the main thread.
    static func inspectAppStorageAndMetadata(app: LCAppModel) async -> VYNEXAppInspectionSummary {
        let bundlePath = app.appInfo.bundlePath()
        let containerURLs = app.uiContainers.map { $0.containerURL }
        let schemes = (app.appInfo.urlSchemes() as? [String]) ?? []

        return await Task.detached(priority: .utility) {
            let fm = FileManager.default
            var bundleSize: Int64 = 0
            var executableName = "Unavailable"
            var minOS = "Unavailable"
            var frameworkCount = 0
            var pluginCount = 0
            var entitlementsPreview: String?

            if let bundlePath {
                let bundleURL = URL(fileURLWithPath: bundlePath)
                bundleSize = VYNEXStorageCalculator.directorySize(at: bundleURL)

                let infoPlistURL = bundleURL.appendingPathComponent("Info.plist")
                if let plist = NSDictionary(contentsOf: infoPlistURL) as? [String: Any] {
                    executableName = (plist["CFBundleExecutable"] as? String) ?? "Unavailable"
                    minOS = (plist["MinimumOSVersion"] as? String) ?? "Unavailable"
                }

                let frameworksURL = bundleURL.appendingPathComponent("Frameworks")
                if let items = try? fm.contentsOfDirectory(atPath: frameworksURL.path) {
                    frameworkCount = items.count
                }

                let plugInsURL = bundleURL.appendingPathComponent("PlugIns")
                if let items = try? fm.contentsOfDirectory(atPath: plugInsURL.path) {
                    pluginCount = items.filter { $0.hasSuffix(".appex") }.count
                }

                if executableName != "Unavailable" {
                    let execPath = bundleURL.appendingPathComponent(executableName).path
                    if fm.fileExists(atPath: execPath) {
                        entitlementsPreview = getExecutableEntitlementXML(execPath)
                    }
                }
            }

            var containersTotal: Int64 = 0
            for url in containerURLs {
                containersTotal += VYNEXStorageCalculator.directorySize(at: url)
            }

            return VYNEXAppInspectionSummary(
                bundleSizeBytes: bundleSize,
                containersSizeBytes: containersTotal,
                executableName: executableName,
                minimumOSVersion: minOS,
                urlSchemes: schemes,
                frameworkCount: frameworkCount,
                pluginCount: pluginCount,
                entitlementsPreview: entitlementsPreview
            )
        }.value
    }

    /// Creates a real ZIP archive of the selected data container using NSFileCoordinator (.forUploading),
    /// which uses Apple's native ZIP packaging without private APIs.
    static func createContainerBackup(for app: LCAppModel) async throws -> URL {
        guard let container = app.uiSelectedContainer ?? app.uiContainers.first else {
            throw VYNEXContainerError.missingContainer
        }

        let sourceURL = container.containerURL
        let fm = FileManager.default
        if !fm.fileExists(atPath: sourceURL.path) {
            try fm.createDirectory(at: sourceURL, withIntermediateDirectories: true)
        }

        let safeBundle = app.bundleIdentifier.sanitizeNonACSII()
        let timestamp = Int(Date().timeIntervalSince1970)
        let outputURL = fm.temporaryDirectory.appendingPathComponent("\(safeBundle)_\(container.folderName)_\(timestamp).zip")

        return try await Task.detached(priority: .userInitiated) {
            if fm.fileExists(atPath: outputURL.path) {
                try fm.removeItem(at: outputURL)
            }

            var coordinatorError: NSError?
            var copyError: Error?
            let coordinator = NSFileCoordinator()
            coordinator.coordinate(readingItemAt: sourceURL, options: .forUploading, error: &coordinatorError) { zipURL in
                do {
                    try fm.copyItem(at: zipURL, to: outputURL)
                } catch {
                    copyError = error
                }
            }

            if let coordinatorError {
                throw coordinatorError
            }
            if let copyError {
                throw copyError
            }
            guard fm.fileExists(atPath: outputURL.path) else {
                throw VYNEXContainerError.backupArchiveFailed
            }
            return outputURL
        }.value
    }

    /// Safely restores a ZIP backup archive into the application's active container directory
    /// with staging + rollback protection so a failed extraction never destroys existing data.
    static func restoreContainerBackup(from archiveURL: URL, for app: LCAppModel) async throws {
        let fm = FileManager.default
        let container: LCContainer
        if let existing = app.uiSelectedContainer ?? app.uiContainers.first {
            container = existing
        } else {
            let newUUID = UUID().uuidString
            let created = LCContainer(folderName: newUUID, name: newUUID, isShared: app.uiIsShared)
            await MainActor.run {
                app.uiContainers.append(created)
                app.uiSelectedContainer = created
                app.appInfo.containers = app.uiContainers
                app.appInfo.dataUUID = newUUID
                app.uiDefaultDataFolder = newUUID
                created.makeLCContainerInfoPlist(
                    appIdentifier: app.bundleIdentifier,
                    keychainGroupId: Int.random(in: 0..<SharedModel.keychainAccessGroupCount)
                )
            }
            container = created
        }

        let targetURL = container.containerURL
        try await Task.detached(priority: .userInitiated) {
            let scopedAccess = archiveURL.startAccessingSecurityScopedResource()
            defer {
                if scopedAccess {
                    archiveURL.stopAccessingSecurityScopedResource()
                }
            }
            guard let handle = try? FileHandle(forReadingFrom: archiveURL) else {
                throw VYNEXContainerError.invalidBackupArchive
            }
            let magic = (try? handle.read(upToCount: 4)) ?? Data()
            try? handle.close()
            guard magic.count == 4, magic[0] == 0x50, magic[1] == 0x4B else {
                throw VYNEXContainerError.invalidBackupArchive
            }

            let stagingDir = fm.temporaryDirectory.appendingPathComponent("VYNEX_Restore_\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: stagingDir, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: stagingDir) }

            let progress = Progress(totalUnitCount: 100)
            let rc = extract(archiveURL.path, stagingDir.path, progress)
            guard rc == 0 else {
                throw VYNEXContainerError.restoreExtractionFailed(rc)
            }

            // If NSFileCoordinator wrapped contents in a single top-level directory, unwrap it
            let entries = try fm.contentsOfDirectory(at: stagingDir, includingPropertiesForKeys: [.isDirectoryKey])
            let sourcePayloadDir: URL
            if entries.count == 1,
               (try? entries[0].resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                sourcePayloadDir = entries[0]
            } else {
                sourcePayloadDir = stagingDir
            }

            let rollbackDir = fm.temporaryDirectory.appendingPathComponent("VYNEX_Rollback_\(UUID().uuidString)", isDirectory: true)
            let hadExisting = fm.fileExists(atPath: targetURL.path)
            if hadExisting {
                try fm.moveItem(at: targetURL, to: rollbackDir)
            }

            do {
                try fm.createDirectory(at: targetURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try fm.moveItem(at: sourcePayloadDir, to: targetURL)
                if hadExisting {
                    try? fm.removeItem(at: rollbackDir)
                }
            } catch {
                // Rollback previous container data on failure
                if hadExisting && fm.fileExists(atPath: rollbackDir.path) {
                    try? fm.removeItem(at: targetURL)
                    try? fm.moveItem(at: rollbackDir, to: targetURL)
                }
                throw error
            }
        }.value
    }

    /// Removes an imported application bundle (and optionally its data containers) cleanly.
    @MainActor
    static func removeApplication(
        app: LCAppModel,
        deleteDataContainers: Bool,
        sharedModel: SharedModel
    ) throws {
        guard let bundlePath = app.appInfo.bundlePath() else {
            throw VYNEXContainerError.missingAppBundle
        }
        let fm = FileManager.default
        if fm.fileExists(atPath: bundlePath) {
            try fm.removeItem(atPath: bundlePath)
        }

        if deleteDataContainers {
            for container in app.uiContainers {
                let url = container.containerURL
                if fm.fileExists(atPath: url.path) {
                    try? fm.removeItem(at: url)
                }
            }
        }

        sharedModel.apps.removeAll { $0 == app }
        sharedModel.hiddenApps.removeAll { $0 == app }
        sharedModel.arm32EmuApps.removeAll { $0 == app }
        VYNEXRuntimeService.shared.setState(.notImported, for: app.id)
        VYNEXRuntimeService.shared.recordActivity(
            kind: .removed,
            title: "Removed \(app.displayName)",
            detail: deleteDataContainers ? "Bundle and data containers deleted" : "Bundle deleted (data preserved)"
        )
    }
}
