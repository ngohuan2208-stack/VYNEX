# VYNEX Engineering Roadmap

Status categories:
- **IMPLEMENTED** — Implemented in code and verified against real checks/builds.
- **IN_PROGRESS** — Actively running or awaiting final external verification.
- **BLOCKED** — Blocked by OS/environment constraints (e.g., Linux Codespaces, iOS sandbox, missing Apple signing credentials).
- **NOT_STARTED** — Not yet started.

## IMPLEMENTED
- Verified and cloned official upstream LiveContainer repository (`https://github.com/LiveContainer/LiveContainer`, branch `main`, commit `8db9124`, AGPL-3.0) with `litehook` submodule (`a7e9f59`).
- Preserved full upstream Git history, `LICENSE`, and `NOTICE` attribution.
- Rebranded identity (`VYNEX`, tagline `Run Beyond Limits.`, Bundle ID `com.vynex.app`, App Group `group.com.vynex.app`, URL schemes `vynex`/`vynex2`/`vynex3`, brand palette `#111318`, `#191D26`, `#536DFE`, `#FFFFFF`, `#9299A8`, supplied VX logo).
- Renamed all `LiveContainer*` directories, files, targets, frameworks, and schemes (`VYNEX/`, `VYNEXSwiftUI/`, `VYNEXShared.framework`, `VYNEXSwiftUI.framework`, `VYNEX.xcodeproj`, `VYNEX.xcscheme`, `VYNEXSwiftUI.xcscheme`) and updated every `#import`/`#include`/`dlopen` reference.
- Repaired runtime regressions (restored `LiveContainerMain` symbol linkage, `hideLiveContainer` consistency, `#if defined(__arm64__)` guard in `dyld_bypass_validation.m`, unified App Group subfolder `VYNEX/`).
- Implemented Core VYNEX services (`VYNEXRuntimeEngine`, `VYNEXIPAParser` with real ZIP header + `libarchive` extraction + Mach-O inspector, `VYNEXContainerManager` with real sizing/inspection/ZIP backup/restore/removal, `VYNEXDeviceInfoService` using public `utsname`/`sysctl`/`FileManager`/`mach_task_basic_info`/`DispatchSourceMemoryPressure`).
- Redesigned complete 5-tab native SwiftUI interface (`Home`, `Library`, `Import`, `Device`, `Settings`) + `App Details`, Light & Dark adaptive theming, iPhone & iPad layouts, and anti-overlap / animation-safe layout polish.
- Configured `.github/workflows/ios-build.yml` on `macos-latest`.
- **Verified real Xcode build**: GitHub Actions run `#52058583833` (`iOS Build (Debug)`, Xcode 26.6 / Swift 6.3.3) **PASSED** for both `iOS Simulator (arm64)` and `Generic iOS Device (unsigned)` and uploaded artifact `vynex-Debug-52058583833-1`.
- Completed engineering documentation (`README.md`, `CONTRIBUTING.md`, `LICENSE`, `NOTICE`, `docs/ARCHITECTURE.md`, `docs/REPOSITORY_AUDIT.md`, `docs/REBRANDING_REPORT.md`, `docs/BUILDING.md`, `docs/GITHUB_ACTIONS.md`, `docs/RUNTIME.md`, `docs/IPA_IMPORT.md`, `docs/DEVICE_INFORMATION.md`, `docs/TESTING.md`, `docs/PERFORMANCE.md`, `docs/KNOWN_LIMITATIONS.md`, `reports/BUILD_REPORT.md`).

## IN_PROGRESS
- Completion of GitHub Actions `iOS Build (Release)` archive job (`VYNEX.xcarchive.tar.gz`) on `macos-latest` arm64 runners (queued by GitHub macOS runner capacity; automatically re-triggered on `main`).

## BLOCKED
- Local iOS compilation in GitHub Codespaces (Linux `x86_64` environment without macOS/Xcode/iOS SDK) — delegated to GitHub Actions `macos-latest`.
- Signed installable `VYNEX.ipa` export in CI — requires user-provisioned Apple Developer signing secrets (`IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`, `IOS_TEAM_ID`, `IOS_EXPORT_OPTIONS`).
- Guest IPA execution inside iOS Simulator — ARM64 guest execution requires a physical iOS device.

## NOT_STARTED
- Automated `XCTest` unit/UI test target in `VYNEX.xcodeproj` (requires adding an XCTest bundle target in Xcode).
- Physical iPhone/iPad end-to-end QA pass with signed IPA installation.
