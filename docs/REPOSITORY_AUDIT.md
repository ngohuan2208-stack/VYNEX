# VYNEX — Repository Audit (Phases A & B)

Date: 2026-12-26
Upstream audited: `https://github.com/LiveContainer/LiveContainer` @ `8db9124` (`main`, AGPL-3.0)

This audit replaces the earlier pre-clone note in `docs/REPOSITORY_AUDIT.md`, which described the empty VYNEX starter repository before upstream discovery and cloning.

## 1. Architecture overview

LiveContainer is **not** an emulator or hypervisor. It is an in-process iOS app launcher and dynamic-loader harness:

1. The host app's Mach-O entry point (`LiveContainer/main.c` → `LiveContainerMainC`) preloads optional libraries and `dlopen`s `LiveContainerShared.framework`, calling `LiveContainerMain` in `LCBootstrap.m`.
2. If a guest app is selected (`UserDefaults["selected"]`), `LCBootstrap.m` patches the guest Mach-O executable (`__PAGEZERO`, `MH_EXECUTE` → `MH_DYLIB`, injects `TweakLoader.dylib`), overrides dyld's `@executable_path`, `NSBundle.mainBundle`, `NSUserDefaults`, file manager, SecItem, and other hooks from `LiveContainer/Tweaks/`, bypasses library validation when JIT is available, `dlopen`s the guest executable, and jumps to its entry point.
3. If no guest app is selected, `LCBootstrap.m` loads `LiveContainerSwiftUI.framework`, whose `@main` `LiveContainerSwiftUIApp` renders the SwiftUI management interface.
4. Guest IPAs are stored under `Documents/Applications/*.app` (or the shared App Group directory), with per-app container directories under `Documents/Data/Application/<UUID>` and plist metadata inside each `.app/LCAppInfo.plist`.
5. On-device signing uses Apple `Security.framework` (`LiveContainerSwiftUI/codesign/`) without ZSign/OpenSSL, supporting JIT-less execution when a valid signing certificate is configured.

## 2. Module inventory

| Original file(s) | Responsibility | Key dependencies | Preserve? | Refactor / Replace | Compatibility risks |
|---|---|---|---|---|---|
| `LiveContainer/main.c` | Host Mach-O entry point; preloads libraries from `~/Library/preloadLibraries.txt`, loads `LiveContainerShared`, tail-calls `LiveContainerMain` | `dlfcn.h`, `LiveContainerShared` | **Must preserve** | No change | Entry symbol exported via `-e _LiveContainerMainC` |
| `LiveContainer/LCBootstrap.m` | Core runtime: guest environment setup, Mach-O patching, dyld path override, guest launch, fallback to SwiftUI UI | `LCMachOUtils`, `dyld_bypass_validation`, `Tweaks/*`, `LCSharedUtils`, private CF/dyld symbols | **Must preserve** | Minimal product-string updates only | Uses OS-version-dependent dyld4 internals and private APIs; highest regression risk |
| `LiveContainer/LCMachOUtils.h/.m` | Mach-O header parsing, LC_RPATH insertion, executable patching, segment/symbol utilities | `mach-o/*`, `LCTweaks` | **Must preserve** | No change | Guest architecture assumptions (arm64) |
| `LiveContainer/dyld_bypass_validation.h/.m` | Library validation bypass for JIT-enabled launches | dyld internals, `builtin_vm_protect` / TPRO | **Must preserve** | No change | Requires JIT entitlement / debugger attach; iOS version sensitive |
| `LiveContainer/LCSharedUtils.h/.m` | Shared app-group resolution, team identifier, URL scheme discovery, launch helper coordination | Security.framework, NSUserDefaults(suiteName:) | **Preserve** | Recreate identifiers for VYNEX where safe | SideStore/AltStore app-group coupling; multi-LC URL scheme list |
| `LiveContainer/utils.h/.m`, `Localization.h/.m`, `FoundationPrivate.h`, `UIKitPrivate.h`, `XPCPrivate.h` | Utility helpers, localized strings, private API declarations | Foundation/UIKit | **Preserve** | No change | Private declarations may break on new iOS |
| `LiveContainer/Tweaks/*.m/.c/.h` | Guest hooks: dyld, Dead10cc fix, IDFV, NSBundle/NSFileManager/NSURLSessionConfiguration/NSUserDefaults/SecItem fixes, MIG exception server | `litehook` submodule, fishhook symbols (`FISHHOOK_EXPORT=1`), CydiaSubstrate | **Must preserve** | No change | Sandbox and entitlement constraints |
| `LiveContainer/LivePlugInSupport/*` | Guest `NSExtension` hook server and private XPC declarations | PlugInKit private APIs | **Preserve** | No change | Extensions cannot be registered by SpringBoard (documented upstream limitation) |
| `LiveContainerSwiftUI/App/LiveContainerSwiftUIApp.swift` | `@main` SwiftUI app, loads installed apps into `SharedModel`, declares WindowGroups | `LCAppInfo`, `LCAppModel`, `SharedModel`, `MultitaskAppWindow` | **Preserve loader; replace body** | Keep app discovery/init; replace `LCTabView()` with `VYNEXRootView()` | App list must refresh after new imports |
| `LiveContainerSwiftUI/App/AppDelegate.swift` | AppDelegate/SceneDelegate, JIT cleanup, scene activation hook, symbol cache invalidation | `LCUtils`, `UIDevice.buildVersion` | **Preserve** | Minimal string updates | Method swizzling of private `UIApplication` selector |
| `LiveContainerSwiftUI/Models/LCAppInfo.h/.m` | Per-app metadata plist, icon caching, Info.plist reading, patch & sign pipeline, web clip config | `LCUtils`, `CodeSigner`, UIKit | **Must preserve** | Extend via Swift wrapper for VYNEX metadata | `patchExecAndSignIfNeed` is central to runtime |
| `LiveContainerSwiftUI/Models/LCAppModel.swift` | Observable app model; launch, sign, multitask, JIT coordination, container selection | `LCAppInfo`, `LCContainer`, `MultitaskManager`, `LCSharedUtils` | **Must preserve** | UI consumes it directly | Launch semantics depend on `UserDefaults["selected"]` |
| `LiveContainerSwiftUI/Models/LCContainer.swift` | Container metadata, external bookmarked containers, keychain group IDs | `LCPath`, `LCAppInfo` | **Preserve** | No change | Bookmark security scoping |
| `LiveContainerSwiftUI/Models/LCStorageManagementModel.swift` | Real filesystem size calculation by category and per app | `FileManager`, `URLResourceKey`, Swift concurrency | **Preserve / reuse** | Reuse for VYNEX Device + Storage dashboards | Cancellation-safe via `Task.checkCancellation()` |
| `LiveContainerSwiftUI/Models/BuiltInSideStoreAppInfo.swift` | Built-in SideStore metadata adapter | `LCAppInfo` | **Preserve** | UI should not expose SideStore as a fake imported app | Only present when SideStore is installed |
| `LiveContainerSwiftUI/Utilities/Shared.swift` | `LCPath`, `SharedModel`, `DataManager`, `LCTabIdentifier`, localization helpers, `UTType.ipa` | Foundation, SwiftUI | **Preserve core; adapt tab enum** | Add `VYNextTabIdentifier` or extend tab enum; keep `LCPath` | `LCPath.lcGroupDocPath` borrows store app group |
| `LiveContainerSwiftUI/Utilities/LCUtils.h/.m`, `LCUtilsExtensions.swift`, `IconServices.m`, `ViewExtensions.swift` | Signing entry points, IPA archiving, JIT-less validation, certificate checks, icon generation, Swift helpers | Security.framework, `libarchive.tbd`, `CodeSigner`, `LCAppInfo` | **Must preserve** | Rebrand user-facing strings/IDs | Hardcoded `com.kdt.livecontainer` fallback in `liveProcessBundleIdentifier` |
| `LiveContainerSwiftUI/Utilities/unarchive.h/.m`, `archive.h`, `archive_entry.h` | libarchive-based IPA extraction with `NSProgress` reporting | `libarchive.tbd` | **Preserve** | Wrap in VYNEX import validator | Path traversal safety must be enforced before extraction |
| `LiveContainerSwiftUI/Utilities/OfflineClassicModeProbe.m` | Classic mode capability probe | Foundation | **Preserve** | No change | — |
| `LiveContainerSwiftUI/codesign/*` | On-device codesigning via Security.framework; PKCS12 parsing | Security.framework, SwiftASN1 | **Must preserve** | No change | Requires valid certificate in keychain |
| `LiveContainerSwiftUI/MultitaskSupport/*` | Virtual windows, dock, status bar, PiP, UIKit hooks | FrontBoard/UIKit private APIs | **Preserve** | Reachable from VYNEX launch flow | iOS 16+ only; private APIs |
| `LiveContainerSwiftUI/Views/**` | Old LiveContainer SwiftUI UI (sources, app list/banners, tweaks, settings, web view, download) | All models/utilities | **Replace visible UI** | New VYNEX 5-tab UI; keep non-UI helpers (`LCAppSortManager`, `DownloadHelper`, JIT launch helpers) where reused | Removing `LCTabView` must preserve deep link / crash error handling |
| `LiveProcess/*` | Helper app extension for JIT attach by PID and multitask guest launch | `LiveContainerShared`, PlugInKit | **Must preserve** | Rebrand bundle ID/entitlements | Requires Keep Extensions when sideloading |
| `LaunchAppExtension/*` | Home Screen shortcut / App Intents launcher | `LiveContainerShared`, Intents | **Preserve** | Rebrand bundle ID | ExtensionKit availability |
| `ShareExtension/*` | Share sheet "Open in LiveContainer" flow | `LiveContainerShared`, `LCAppInfo` | **Preserve** | Rebrand display name and bundle ID | App group dependency |
| `SideStoreSupport/*` | SideStore XPC / intent integration | Private SideStore headers | **Preserve** | Rebrand bundle ID prefix | Optional integration |
| `TweakLoader/*` | Injected dylib: CydiaSubstrate, tweak loading, guest UI/file picker/notification/background hooks | CydiaSubstrate.framework | **Preserve** | Update user-facing alert titles | Injected into every guest app |
| `TestJITLess/*` | JIT-less probe dylib | — | **Preserve** | No change | Diagnostic only |
| `Resources/Assets.xcassets/*` | App icon, grey icon, colors, default icon, GitHub/Twitter images | — | **Replace app icon with VX logo; add VYNEX theme colors** | Keep grey/icon infrastructure | Must not generate replacement logo |
| `Resources/Localizable.xcstrings`, `*.lproj/*` | Localization catalog | — | **Preserve; add VYNEX strings** | New UI uses VYNEX strings directly | Old `lc.*` keys remain for inherited runtime |
| `xcconfigs/*`, `entitlements*.xml`, `*/Info.plist` | Build configuration, signing, entitlements | — | **Reconfigure for VYNEX** | Bundle ID, display name, icon, URL scheme, app group, keychain groups | Must not enable unsupported entitlements |
| `.github/workflows/*`, `.github/build_github.sh` | Upstream CI, nightly release, SideStore IPA packaging | Self-hosted `xcode-27` runner, `ldid`, `dylibify` | **Replace** | VYNEX `ios-build.yml` on `macos-latest` | Upstream CI not portable to standard runners |

## 3. Dependency map

```
VYNEX.app (main executable: main.c)
 ├── LiveContainerShared.framework  ← litehook (git submodule, MIT)
 │    └── LiveContainer/Tweaks/*, LCSharedUtils, LCBootstrap, LCMachOUtils, dyld_bypass_validation
 ├── LiveContainerSwiftUI.framework ← libarchive.tbd, IOKit.framework, SwiftASN1 (SPM), CodeSigner/*, unarchive.m
 │    └── VYNEX 5-tab UI (replaces Views/*) → LCAppModel / LCAppInfo / LCContainer / LCUtils / LCStorageManagementModel
 ├── SideStoreSupport.framework     ← LiveContainerShared
 ├── TweakLoader.dylib              ← CydiaSubstrate.framework (embedded, MIT-ish license included)
 ├── TestJITLess.dylib
 ├── LiveProcess.appex              ← LiveContainerShared (JIT attach, multitask)
 ├── LaunchAppExtension.appex       ← LiveContainerShared (App Intents)
 └── ShareExtension.appex           ← LiveContainerShared (share sheet)
```

System/SDK: `Security.framework`, `UIKit`, `Foundation`, `UniformTypeIdentifiers`, `Intents`, `libarchive.tbd`, `IOKit.framework`, `SwiftASN1` (SPM).

## 4. Key design constraints discovered

- **Bundle identifier coupling**: `xcconfigs/Global.xcconfig` defines `LIVECONTAINER_BUNDLE_IDENTIFIER`; `entitlements.xml` uses 128 `keychain-access-groups` entries `$(AppIdentifierPrefix)com.kdt.livecontainer.shared.N`; `LCUtils.m:50` hardcodes the `com.kdt.livecontainer` fallback; `LCSharedUtils.m` probes SideStore/AltStore app groups; `UIKit+GuestHooks.m` and `LCSharedUtils.m` use `livecontainer-launch` URL host and `livecontainer`/`livecontainer2`/`livecontainer3` URL schemes. All must be reconfigured consistently for `com.vynex.app` / `vynex`.
- **On-disk compatibility**: App Group subdirectory named `LiveContainer` (`LCSharedUtils.m`, `Shared.swift`, `LCPath`) is a storage path shared with SideStore/AltStore; keep the directory name for data compatibility, and document it as a legacy compatibility path, not branding.
- **Runtime entry / executable name**: `-e _LiveContainerMainC`, `@executable_path/Frameworks/LiveContainerShared.framework/...`, and `TweakLoader.dylib` are internal binary identifiers; renaming them is unnecessary and risky.
- **Legal**: AGPL-3.0 requires preserving license, copyright notices, and corresponding source availability; litehook is MIT; CydiaSubstrate includes its own LICENSE; upstream README credits must be retained in `NOTICE` and `docs/REBRANDING_REPORT.md`.

## 5. Baseline build

See `reports/BASELINE_BUILD.md`. No Xcode on Linux Codespaces; compilation not run.
