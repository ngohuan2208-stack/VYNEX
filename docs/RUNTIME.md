# VYNEX Runtime Engine

## Heritage and Preservation

VYNEX preserves the core virtualization runtime inherited from LiveContainer (`upstream/main` commit `8db9124`):

- **Bootstrap & Loader (`VYNEX/main.c`, `VYNEX/LCBootstrap.m`)**: Initializes host preferences and App Group paths, evaluates whether a guest application has been selected for launch, loads `TweakLoader.dylib` when configured, or hands off to `VYNEXSwiftUI.framework` (`VyNEXSwiftUIApp`) to present the VYNEX user interface.
- **Mach-O Patching & Inspection (`VYNEX/LCMachOUtils.m`)**: Parses thin and fat Mach-O headers, verifies FairPlay encryption (`LCIsMachOEncrypted`), inspects entitlements (`getExecutableEntitlementXML`), checks code signatures (`checkCodeSignature`), and patches executables for containerized loading.
- **JIT & JIT-Less Execution (`VYNEX/dyld_bypass_validation.m`, `VYNEXSwiftUI/codesign/`)**: Supports JIT-based dyld library validation bypass when `CS_DEBUGGED` is active, and JIT-Less execution using a user-supplied PKCS#12 signing certificate via Apple's `Security.framework` signer (`CodeSigner.m`, `PKCS12Parser.swift`).
- **Guest Hooks (`VYNEX/Tweaks/`, `VYNEX/LivePlugInSupport/`)**: Redirects `NSFileManager`, `NSUserDefaults`, `SecItem` (Keychain access groups), `IDFV`, `NSURLSessionConfiguration`, and `NSExtension` APIs into the guest app's isolated container under VYNEX's sandbox or shared App Group (`VYNEX/`).
- **Multitask Process Isolation (`LiveProcess/`, `VYNEXSwiftUI/MultitaskSupport/`)**: Launches guest applications in dedicated `LiveProcess.appex` extension processes when Multitask mode is enabled on iOS 16+.

## VYNEX Runtime State Machine

`VYNEXRuntimeService` (`VYNEXSwiftUI/Core/Runtime/VYNEXRuntimeEngine.swift`) exposes explicit, verifiable runtime states for every application:

| State | Meaning |
|---|---|
| `Not Imported` | Bundle is absent on disk or has been removed. |
| `Ready` | Decrypted, architecture-compatible bundle present on a physical iOS device. |
| `Launching` | Pre-launch signing/patching and bootstrap handoff are in progress. |
| `Running` | Guest launch handoff is active (`LCAppModel.isAppRunning == true`). |
| `Stopped` | Launch session returned without an active guest foreground process. |
| `Failed` | Launch or signing threw an error (exact error message surfaced to UI and Activity Log). |
| `Unsupported` | Blocked by environment or binary constraints (e.g., iOS Simulator, FairPlay-encrypted binary, incompatible CPU slice, or 32-bit binary without a translation layer). |

## Real Compatibility Assessment

Before launching, `VYNEXRuntimeService.inspectCompatibility(for:)` evaluates:
1. **Execution environment**: Detects iOS Simulator (`#if targetEnvironment(simulator)`) and marks guest execution unsupported instead of failing silently.
2. **Mach-O slices**: Reads real thin/fat headers (`arm64`, `arm64e`, `armv7`, `armv7s`, `x86_64`).
3. **FairPlay encryption**: Calls `LCParseMachO` (read-only) + `LCIsMachOEncrypted`. Encrypted App Store IPAs cannot be loaded without decryption.
4. **JIT / JIT-Less readiness**: Queries `csops(getpid(), 0, &flags, ...)` for `CS_DEBUGGED` and checks `LCSharedUtils.certificatePassword()` for JIT-Less signing configuration.
5. **Embedded Extensions**: Counts `.appex` plugins inside `PlugIns/` and informs the user of sandbox limits.

## Documented iOS Limitations

Not every IPA can execute inside VYNEX. The following constraints are enforced by iOS and are **not** bypassed by deceptive mechanisms:
- **Code Signing & Provisioning**: Guest executables require either active JIT (`CS_DEBUGGED`) or valid JIT-Less re-signing with a developer certificate matching VYNEX's Team ID.
- **Entitlements**: Guest apps inherit VYNEX's signed entitlements; restricted Apple entitlements (e.g., Push Notifications, iCloud/CloudKit, Associated Domains, CarPlay, Network Extensions) cannot be granted dynamically.
- **App Groups & Keychain**: Scoped to VYNEX's container/keychain access groups (`com.vynex.app.shared.*`); external apps cannot share data with containerized guest apps unless sharing VYNEX's App Group.
- **Extensions, Widgets & Background Execution**: Home Screen widgets, Notification Service Extensions, VPN extensions, and background refresh tasks are bound by iOS extension registration rules.
- **iOS Simulator**: ARM64 device IPAs cannot execute natively in the iOS Simulator; a physical iOS device is required for guest execution.
