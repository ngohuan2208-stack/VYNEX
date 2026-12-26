<div align="center">
   <img width="217" height="217" src="Resources/Assets.xcassets/VXLogo.imageset/VXLogo.png" alt="VYNEX Logo">
</div>

<div align="center">
  <h1><b>VYNEX</b></h1>
  <p><i>Run Beyond Limits.</i></p>
  <p><b>iOS Application Virtualization &amp; IPA Runtime</b></p>
</div>

# VYNEX

VYNEX is an iOS application virtualization and IPA runtime. It lets you run imported iOS apps (IPA files) inside a host container without installing them through the App Store, using the same on-device dynamic-loading architecture inherited from the upstream **LiveContainer** project.

- **VYNEX is an app launcher / IPA runtime (not an emulator or hypervisor)** that runs iOS guest apps inside the VYNEX host process.
- Import and manage unlimited IPA files with a single app identity (`com.vynex.app`), including multiple versions of the same app with separate data containers.
- When JIT is available, code signing is entirely bypassed. Otherwise, guest apps are signed on-device with the certificate configured for VYNEX.
- Bundle Identifier: `com.vynex.app`
- Deployment target: iOS/iPadOS 15+ (multitasking requires iOS/iPadOS 16.0+)
- Target devices: iPhone and iPad

## Source attribution

VYNEX is a rebranded, reengineered fork of [**LiveContainer**](https://github.com/LiveContainer/LiveContainer) (owner: `LiveContainer`, license: AGPL-3.0). The core runtime, guest executable loader, Mach-O patching, dyld hooks, JIT/JIT-less execution, codesigning, and multitasking support are inherited from LiveContainer and preserved where functionally required.

VYNEX does **not** claim that inherited source code was written entirely by VYNEX. Upstream copyright, license, and attribution notices are preserved. See `LICENSE`, `NOTICE`, `docs/REBRANDING_REPORT.md`, and `docs/REPOSITORY_AUDIT.md` for full details.

## Installation

VYNEX is built from source. There are no official VYNEX IPAs published yet.

1. Clone this repository (and submodules): `git clone --recurse-submodules <this-repo>`
2. Open `VYNEX.xcodeproj` in Xcode on macOS.
3. Set a real `DEVELOPMENT_TEAM` in `xcconfigs/Global.xcconfig` (replace the placeholder `AAAAA11111`).
4. Build and run on a physical iOS device (the simulator cannot run guest IPAs due to code-signing restrictions).

For sideloading, install the built app via AltStore 2.0+ / SideStore 0.6.0+ or a comparable developer-install tool. See `docs/BUILDING.md` and `docs/GITHUB_ACTIONS.md` for automated CI builds.

> [!CAUTION]
> **Third-party builds.** All apps you import run inside VYNEX, so any build of VYNEX has full access to your imported app data, including sensitive information such as keychain items and login credentials. Only use builds you trust. The VYNEX project does not provide support for issues in unofficial third-party builds.

## Requirements

- iOS / iPadOS 15+
  - Multitasking requires iOS / iPadOS 16.0+
- Xcode 16+ on macOS (GitHub Actions `macos-latest` runners are used for CI)
- AltStore 2.0+ / SideStore 0.6.0+ (for sideloading builds)

## Features & Guides

### Importing Apps
- Open VYNEX, use the **Import** tab to select IPA files via the native document picker.
- VYNEX validates the archive, inspects its structure, reads `Info.plist`, extracts the app icon and bundle metadata, checks available storage, and prepares the app container.
- Choose the app you want to launch in the **Library** tab.
- Long-press an app to manage its data, back up, restore, or remove it.

### [Device Information Center](docs/DEVICE_INFORMATION.md)
A dedicated Device tab displays real system information: device model, hardware identifier, iOS version/build, screen dimensions, storage usage, memory, and runtime/JIT diagnostics.

### Five navigation tabs
1. **Home** — dashboard with VYNEX branding, app count, recent apps, quick import, runtime status, storage summary.
2. **Library** — imported app management with icons, names, bundle IDs, versions, search/sort/filter, and detail pages.
3. **Import** — real IPA import workflow.
4. **Device** — system information dashboard.
5. **Settings** — app and runtime configuration.

## Compatibility

Unfortunately, not all IPA files run in VYNEX. See `docs/KNOWN_LIMITATIONS.md` and the upstream [compatibility list](https://github.com/LiveContainer/LiveContainer/labels/compatibility). If an app is not listed, it may still run; if it does not work, please open an issue against this repository.

## Building

Open `VYNEX.xcodeproj` in Xcode, set your Apple Developer Team ID in `xcconfigs/Global.xcconfig`, and compile. CI builds run on GitHub Actions `macos-latest` runners via `.github/workflows/ios-build.yml`. See `docs/BUILDING.md` for details.

## Project structure

### Main executable (`LiveContainer/`)
- Core runtime: guest environment setup, Mach-O patching, guest app loading, fallback to the SwiftUI management UI when no guest is selected.
- Inherited from LiveContainer; preserved where functionally required.

### `LiveContainerSwiftUI/`
- SwiftUI management interface (rewrite by @hugeBlack).
- VYNEX 5-tab UI (Home, Library, Import, Device, Settings) replaces the legacy views.
- `Localizable.xcstrings` provides multilingual support.

### `LiveProcess/`, `LaunchAppExtension/`, `ShareExtension/`
- App extensions for JIT attach/multitasking, App Intents, and the share sheet.

### `TweakLoader/`
- Tweak injector that loads CydiaSubstrate and guest tweaks.

### `codesign/`
- Uses Apple's Security.framework to sign apps and tweaks on-device (replaces ZSign/OpenSSL).

### `Resources/Assets.xcassets/`
- VX logo app icon and VYNEX theme colors (`VYBackground`, `VYSurface`, `VYTextSecondary`, `VYAccent`).

## How it works

VYNEX uses the same on-device dynamic-loading architecture as LiveContainer:

### Patching the guest executable
- Patch the `__PAGEZERO` segment (`vmaddr` → `0xFFFFC000`, `vmsize` → `0x4000`)
- Change the Mach-O type `MH_EXECUTE` → `MH_DYLIB`
- Inject a load command to load `TweakLoader.dylib`

### Patching `@executable_path`
- Hook `dyld4::APIs::_NSGetExecutablePath`
- Redirect `NSBundle.mainBundle`, `NSUserDefaults`, `FileManager`, `SecItem`, and other guest hooks
- Bypass library validation when JIT is available

### Launching
- `dlopen` the patched guest executable and jump to its entry point
- The guest app calls `UIApplicationMain` and runs like any other iOS app

### Multi-account & keychain separation
128 keychain access groups are created in `entitlements.xml` and allocated per container, allowing up to 128 separate data containers per app with distinct keychain groups.

## Limitations

- Guest app entitlements are not applied to the host app.
- App permissions are globally applied.
- Guest app containers are not sandboxed (one guest app can access other guests' data).
- App extensions are not supported inside guests (VYNEX itself is sandboxed).
- Remote push notifications do not work for guest apps.
- Not every IPA can run; code signing, provisioning, entitlements, App Groups, Keychain, extensions, background execution, and JIT all have iOS-imposed restrictions. See `docs/KNOWN_LIMITATIONS.md`.

## License

This project is licensed under the [GNU Affero General Public License v3.0](LICENSE). The upstream LiveContainer project (AGPL-3.0) copyright and license notices are preserved.

## Credits

VYNEX builds on the following upstream and third-party work:

- Upstream project: [**LiveContainer**](https://github.com/LiveContainer/LiveContainer) (AGPL-3.0)
- [xpn's blogpost: Restoring Dyld Memory Loading](https://blog.xpnsec.com/restoring-dyld-memory-loading)
- [LinusHenze's CFastFind](https://github.com/pinauten/PatchfinderUtils/blob/master/Sources/CFastFind/CFastFind.c) (MIT)
- [litehook](https://github.com/LiveContainer/litehook) (MIT) — git submodule
- @haxi0 & @m1337v for the original icon
- @Vishram1123 for the initial shortcut implementation
- @hugeBlack for the SwiftUI contribution
- @Staubgeborener for automatic AltStore/SideStore source updater
- @fkunn1326 for improved app hiding
- @slds1 for dynamic color feature
- @Vishram1123 for iOS 26+ JIT script support
- @StephenDev0 for AltStore source support
- @SideStore for P12 parsing code
- @claration for the original Security.framework signer implementation

The supplied **VX logo** (`Resources/Assets.xcassets/VXLogo.imageset/VXLogo.png`) is the official VYNEX branding mark.
