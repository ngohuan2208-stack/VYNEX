# VYNEX — iOS Build Report

## Build Environment
- **Development Environment**: GitHub Codespaces (Ubuntu 22.04 Linux x86_64)
- **Compilation Environment**: GitHub Actions (`macos-latest`, Apple Silicon arm64)
- **Xcode Version**: `Xcode 26.6 (Build 17F113)`
- **Swift Compiler**: `Apple Swift version 6.3.3`
- **iOS SDKs**: `iPhoneSimulator26.5.sdk`, `iPhoneOS26.5.sdk`
- **Project & Scheme**: `VYNEX.xcodeproj` / scheme `VYNEX`

## Verified Build History

| Run ID | Commit | Branch | Job | Simulator (arm64) | Generic Device (unsigned) | Archive | Artifact |
|---|---|---|---|---|---|---|---|
| `52052971020` | `9a0a776` | `vynex` | `.github/workflows/ios-build.yml` | Failed (YAML syntax error) | — | — | None |
| `52057353719` | `dcf5e15` | `vynex` | `iOS Build (Debug)` | Failed (`x86_64` inline asm in `dyld_bypass_validation.m`) | Skipped | — | `vynex-Debug-52057353719-1` |
| `52058583833` | `7f7599b` | `vynex` | `iOS Build (Debug)` | **PASSED** (`BUILD SUCCEEDED`) | **PASSED** (`BUILD SUCCEEDED`) | N/A (Debug) | `vynex-Debug-52058583833-1` |
| `52058583833` | `7f7599b` | `vynex` | `iOS Build (Release)` | Queued on runner capacity | Queued | Queued | Pending |

## Signing Status
- **Signing Mode**: Unsigned compilation (no `IOS_CERTIFICATE_BASE64` / `IOS_PROVISIONING_PROFILE_BASE64` / `IOS_TEAM_ID` secrets configured on repository).
- **Important**: Unsigned builds verify full Objective-C, C, and Swift compilation and framework linking across all targets (`VYNEX`, `VYNEXSwiftUI`, `VYNEXShared`, `LiveProcess`, `LaunchAppExtension`, `ShareExtension`, `SideStoreSupport`, `TweakLoader`, `litehook`, `SwiftASN1`), but do **not** produce a signed, ready-to-install `.ipa` until Apple Developer signing secrets are supplied.
