# VYNEX IPA Import Pipeline

## Architecture

`VYNEXIPAParser` (`VYNEXSwiftUI/Core/IPAParser/VYNEXIPAParser.swift`) and `VYNEXImportView` (`VYNEXSwiftUI/Views/VYNEX/VYNEXImportView.swift`) implement an end-to-end, asynchronous, cancellable IPA validation and installation pipeline backed by `libarchive` (`VYNEXSwiftUI/Utilities/unarchive.m`).

## Step-by-Step Workflow

1. **Native Document Selection**: Presents `UIDocumentPickerViewController` (`forOpeningContentTypes: [.ipa, .tipa], asCopy: true`). Also handles incoming `.ipa` file URLs routed via `onOpenURL`.
2. **File & Extension Validation**: Verifies the file exists on disk and has a `.ipa` or `.tipa` extension.
3. **Streaming ZIP Header Check**: Opens a `FileHandle` and reads only the first 4 bytes (`PK\x03\x04` or `PK\x05\x06`) to reject corrupted or non-ZIP files without loading large archives into RAM.
4. **Pre-Extraction Storage Check**: Queries `URLResourceValues.volumeAvailableCapacityForImportantUsage` (with fallback to `FileManager.attributesOfFileSystem`) and ensures sufficient free space (at least `max(2 × archiveSize, 32 MB)`) before extracting.
5. **Isolated Background Extraction**: Creates a temporary staging folder (`tmp/VYNEX_IPA_<UUID>`) and calls `extract(ipaURL.path, stagingDir.path, progress)` off the main thread while streaming percentage updates to the UI.
6. **Structure & `Info.plist` Validation**: Verifies `Payload/` exists, locates `Payload/*.app`, parses `Info.plist`, and extracts:
   - `CFBundleDisplayName` / `CFBundleName`
   - `CFBundleIdentifier` (required — missing Bundle ID aborts import)
   - `CFBundleShortVersionString` (version) and `CFBundleVersion` (build)
   - `MinimumOSVersion` and `CFBundleExecutable`
7. **Mach-O Architecture & Encryption Inspection**: `VYNEXMachOInspector.inspect(executableURL:)` parses thin/fat Mach-O headers (`arm64`, `arm64e`, `armv7`, `armv7s`, `x86_64`, `i386`) and checks FairPlay encryption via `LCParseMachO` / `LCIsMachOEncrypted`.
8. **Icon Extraction & Disk Footprint**: Resolves the real app icon via `LCAppInfo.iconIsDarkIcon(false)` and calculates actual extracted bundle size.
9. **Interactive Review & Duplicate Handling**: Displays the extracted metadata, warnings, and real available storage before committing. If an existing app shares the same Bundle ID, the user explicitly chooses:
   - **Replace Existing** (preserves container settings via `LCAppModel.copy`)
   - **Install as Additional Copy** (unique timestamped bundle directory)
   - **Discard** (deletes temporary staging directory)
10. **Container Install, Signing & Metadata Persistence**: Moves `.app` into `LCPath.bundlePath`, runs `patchExecAndSignIfNeed` (honoring `LCDontSignApp`), sets `installationDate`, updates `SharedModel.apps` and `LCGuestURLSchemes`, records a real event in `VYNEXRuntimeService.recentActivities`, and removes temporary staging files in `defer`.

## Error Handling Guarantees

- Validation failures **never** report success and always surface the exact `VYNEXImportError` reason.
- Cancelling an active import cancels the Swift `Task` and cleans up temporary staging folders.
- Signing warnings during commit are reported explicitly rather than silently swallowed.
