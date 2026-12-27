# VYNEX Stability & Performance Engineering

## Memory Management & Retain-Cycle Prevention
- All long-lived asynchronous closures (`DispatchSourceMemoryPressure`, notification observers, `Task` callbacks) capture `self` weakly (`[weak self]`) and cancel cleanly in `deinit` (`memoryPressureSource?.cancel()`, `refreshTask?.cancel()`).
- IPA archive inspection validates ZIP headers by reading only the first 4 bytes via `FileHandle` instead of loading entire multi-hundred-megabyte IPAs into memory (`Data(contentsOf:)`).
- Icon caches (`LCAppInfo.cachedIcon` / `cachedIconDark`) are reused across `Home`, `Library`, and `App Details` without redundant disk decoding.

## Main-Thread Protection
- **IPA Extraction & Mach-O Inspection**: Executed inside `Task.detached(priority: .userInitiated)` with progress bridged back to `@MainActor`.
- **Filesystem Storage Measurement**: `VYNEXStorageCalculator.directorySize(at:)` runs inside `Task.detached(priority: .utility)` so opening the Home or Device tab never stalls scroll performance or UI layout.
- **Container Backup & Restore**: `NSFileCoordinator` ZIP packaging and `libarchive` restore extraction run on detached background tasks, with staging + rollback directories guaranteeing interrupted restores cannot corrupt existing container data.

## Cancellation & Resource Cleanup
- Active IPA inspection tasks are stored in `VYNEXImportView.activeTask` and cancelled cleanly on user request (`Cancel Operation`).
- Temporary staging folders (`VYNEX_IPA_<UUID>`, `VYNEX_Restore_<UUID>`, `VYNEX_Rollback_<UUID>`) are deleted via `defer` blocks on both success and failure paths.
- Device storage refresh cancels any prior in-flight `refreshTask` before starting a new scan.

## Structured Error Propagation & Diagnostics
- Domain-specific `LocalizedError` enums (`VYNEXImportError`, `VYNEXContainerError`) surface actionable, human-readable error descriptions to the UI.
- Runtime launch failures and interrupted signing sessions are captured in `VYNEXRuntimeService.recentActivities` and persisted across launches via `UserDefaults` (capped at 25 entries).
- Lightweight SwiftUI vector graphics power the Device Information visualization (`VYDeviceVisualizationCard`), avoiding GPU/memory overhead from SceneKit/RealityKit.
