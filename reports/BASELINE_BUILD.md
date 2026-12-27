# VYNEX — Baseline Build Report (Phase A)

Date: 2026-12-26
Baseline commit: upstream `8db9124` ("Fix #1797, bump version"), merged into VYNEX branch `vynex` at `9c9c79d`.

## 1. Environment capability check

| Tool | Result |
|---|---|
| OS | Linux codespaces-eb896b (x86_64) |
| `xcodebuild` | **not installed** (`command not found`) |
| `swift` / `swiftc` | **not installed** (`command not found`) |
| `clang` | `/usr/bin/clang` (Linux host, no iOS SDK) |
| `python3` | 3.14.2 (used for static plist/pbxproj validation) |
| Xcode / iOS SDK | **unavailable** — macOS-only |

**Honest status:** A real baseline `xcodebuild` compilation, test run, and IPA export **could not be executed** in this Linux Codespaces environment. No build success or failure is claimed. All iOS compilation must run on a macOS GitHub Actions runner.

## 2. Schemes and deployment targets (static inspection)

`xcodebuild -list` cannot run here; schemes were parsed directly from XML:

| Scheme | Buildable target | Product |
|---|---|---|
| `LiveContainer` | `LiveContainer` (main app) | `LiveContainer.app`; Test target `LiveContainerSharedTests.xctest` referenced in scheme |
| `LiveContainerSwiftUI` | `LiveContainerSwiftUI` | `LiveContainerSwiftUI.framework` |
| `LiveProcess` | `LiveProcess`, `LiveContainer` | `LiveProcess.appex`, `LiveContainer.app` |

Project targets (9): `LiveContainer` (application), `LiveContainerShared` (framework), `LiveContainerSwiftUI` (framework), `SideStoreSupport` (framework), `TweakLoader` (dynamic library), `TestJITLess` (dynamic library), `LiveProcess` (app extension), `LaunchAppExtension` (ExtensionKit extension), `ShareExtension` (app extension).

Build settings:
- `IPHONEOS_DEPLOYMENT_TARGET`: 15.0, 16.0, 17.5 (per-target; README states iOS/iPadOS 15+, multitasking 16+)
- `SWIFT_VERSION`: 5.0 and 6.0
- `TARGETED_DEVICE_FAMILY`: `1,2` (iPhone + iPad)
- `SUPPORTED_PLATFORMS`: `iphoneos iphonesimulator`
- `CODE_SIGN_STYLE`: Automatic; `DEVELOPMENT_TEAM`: `AAAAA11111` placeholder in `xcconfigs/Global.xcconfig`
- Main executable entry point: `_LiveContainerMainC` (`LiveContainer/main.c`), loads `LiveContainerShared.framework` and dispatches to `LiveContainerMain` in `LCBootstrap.m`

### Pre-existing configuration observations (NOT VYNEX regressions)

1. `xcconfigs/Global.xcconfig` has placeholder team `AAAAA11111`; real device signing requires a valid Apple Developer Team ID and provisioned App IDs/app groups/keychain groups.
2. `LiveContainer.xcscheme` references test target `LiveContainerSharedTests`, which is not declared as a `PBXNativeTarget` in `project.pbxproj`; `xcodebuild test -scheme LiveContainer` may fail or skip tests on macOS. This is inherited from upstream, not introduced by VYNEX.
3. `project.pbxproj` references SDK-specific `.tbd` files (`Platforms/MacOSX.platform/.../libarchive.tbd`, `Platforms/MacOSX.platform/.../IOKit.framework`) with `sourceTree = DEVELOPER_DIR`; requires matching Xcode/SDK version (upstream CI uses Xcode 27.2).
4. The project uses Xcode 16+ `PBXFileSystemSynchronizedRootGroup`; older Xcode versions cannot open it.
5. `.gitmodules` declares `fishhook` without a gitlink in `HEAD`; `submodules: recursive` checkout is safe and initializes `litehook`.
6. Upstream `.github/workflows/build.yml` uses runner label `xcode-27` (self-hosted) and `actions/upload-artifact@v7`; VYNEX must use a standard `macos-latest` runner with a compatible Xcode.

## 3. Dependency resolution status

- `litehook` submodule: checked out at `a7e9f599d7f0b3d77008ad62bf10cb10dab6eca9` (MIT).
- `SwiftASN1`: declared in `Package.resolved` (Apple Swift ASN.1 library); SPM resolution deferred to macOS runner.
- `CydiaSubstrate.framework`: embedded binary with LICENSE present in `Resources/Frameworks/CydiaSubstrate.framework/`.
- `libarchive.tbd`, `IOKit.framework`, `UniformTypeIdentifiers.framework`: system SDK.

## 4. Baseline static checks performed

- Validated 27 plist/entitlements/scheme XML files (0 app defects).
- Verified all `project.pbxproj` file references resolve (except build products and SDK paths).
- Verified Swift/Obj-C/C source counts: 47 Swift, 45 Obj-C, 4 C, 43 headers.
- Verified upstream git tree clean at `8db9124`; merged cleanly into VYNEX `vynex` branch (only README.md add/add conflict resolved in favor of upstream).

## 5. Baseline verdict

**Static integrity: PASS. Compilation: NOT RUN (environment lacks Xcode).**
Pre-existing build issues are documented above and must not be attributed to VYNEX modifications. Actual compilation results will be recorded from GitHub Actions runs (see `docs/GITHUB_ACTIONS.md` and `docs/BUILDING.md`).
