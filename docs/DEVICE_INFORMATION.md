# VYNEX Device Information Center

## Overview

The **Device** tab (`VYNEXDeviceView.swift` + `VYNEXDeviceInfoService.swift`) provides a technical system telemetry dashboard powered strictly by public iOS/Darwin APIs, respecting iOS sandbox boundaries and never fabricating metrics.

## Sections and Data Sources

### 1. Device Visualization
- Lightweight native SwiftUI vector illustration (`VYDeviceVisualizationCard`) rendered with zero heavy 3D engine overhead.
- Proportions adapt automatically for iPhone vs iPad (`UIDevice.current.userInterfaceIdiom`).
- Top screen cutout (Dynamic Island, Notch, or Classic bezel) is selected from real safe-area insets and hardware model class.
- Supports subtle interactive drag-to-tilt 3D perspective with spring reset.
- Explicitly captioned as an **illustrative representation**, not an official Apple CAD model.

### 2. Device Information
| Field | Public API Source | Fallback |
|---|---|---|
| Device Model | Mapped from `hw.machine` + `UIDevice.current.model` | `UIDevice.current.model` |
| Hardware Identifier | `uname(&utsname).machine` / `sysctlbyname("hw.machine")` (or `SIMULATOR_MODEL_IDENTIFIER` on Simulator) | `"Unavailable"` |
| iOS Version | `UIDevice.current.systemVersion` | `"Unavailable"` |
| OS Build Number | Public BSD `sysctlbyname("kern.osversion")` (no private `UIDevice` APIs) | `"Unavailable"` |
| Screen Dimensions | `UIScreen.main.bounds.size` (pt) & `UIScreen.main.nativeBounds.size` (px) | Measured live |
| Screen Scale | `UIScreen.main.scale` | Measured live |
| Device Architecture | Compile-time architecture (`arm64` / `x86_64`) | `"Unavailable"` |
| VYNEX Version / Build | `Bundle.main` `CFBundleShortVersionString` / `CFBundleVersion` | `"Unavailable"` |

### 3. Storage Dashboard
Calculated asynchronously off the main thread via `VYNEXStorageCalculator`:
- **Total / Available / Used Capacity**: `URL.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])` with `FileManager.attributesOfFileSystem` fallback.
- **Usage Percentage**: Computed directly from measured `used / total`.
- **VYNEX App Storage**: Recursive file allocation sum of `NSHomeDirectory()`.
- **Imported IPA Bundles**: Recursive sum of `LCPath.bundlePath` (plus `LCPath.lcGroupBundlePath` when distinct).
- **Library Storage Estimate**: Recursive sum of `<sandbox>/Library`.
- Automatically refreshes when the Device tab opens and supports on-demand manual refresh.

### 4. Memory Dashboard
Clearly distinguishes total hardware RAM from VYNEX's own process memory:
- **Device Physical RAM**: `ProcessInfo.processInfo.physicalMemory` (total device RAM).
- **VYNEX Process Footprint**: `task_info(mach_task_self_, TASK_VM_INFO, ...)` (`phys_footprint`).
- **VYNEX Resident Memory**: `task_info(mach_task_self_, MACH_TASK_BASIC_INFO, ...)` (`resident_size`).
- **Memory Pressure**: Live GCD `DispatchSource.makeMemoryPressureSource(eventMask: [.normal, .warning, .critical])`.
- **Thermal State**: `ProcessInfo.processInfo.thermalState`.
- **Resource Warnings**: Derived strictly from live pressure, thermal state, and `< 1 GB` free storage checks.

### 5. System Dashboard
- Operating System (`UIDevice.current.systemName`), Version, OS Build (`kern.osversion`).
- Runtime Mode (`Simulator` / `JIT Active` / `JIT-Less` / `JIT Required`).
- JIT Availability (`csops(getpid(), 0, ...)` `CS_DEBUGGED` flag on device; clearly reported as `Not supported (Simulator)` on Simulator).
- Last Refresh Timestamp and live Diagnostic Status.
