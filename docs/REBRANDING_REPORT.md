# VYNEX Rebranding & File Rename Report

## Product Identity
| Attribute | Value |
|---|---|
| Official Name | VYNEX |
| Display Name | VYNEX |
| Tagline | Run Beyond Limits. |
| Category | iOS Application Virtualization & IPA Runtime |
| Primary Bundle Identifier | `com.vynex.app` |
| Extension Identifiers | `com.vynex.app.LiveProcess`, `com.vynex.app.LaunchAppExtension`, `com.vynex.app.ShareExtension` |
| Framework Identifiers | `com.vynex.app.SwiftUI`, `com.vynex.app.VYNEXShared`, `com.vynex.app.SideStoreSupport` |
| App Group | `group.com.vynex.app` (plus optional SideStore/AltStore compatibility groups in `xcconfigs/Global.xcconfig`) |
| URL Schemes | `vynex` (primary), querying `vynex`, `vynex2`, `vynex3`, `sidestore` |
| Brand Palette (Dark) | `#111318`, `#191D26`, `#536DFE`, `#FFFFFF`, `#9299A8` |
| App Icon & Brand Mark | Official supplied VX logo (`Resources/Assets.xcassets/AppIcon.appiconset` and `VXLogo.imageset`) |

## Renamed Directories, Files, Targets & Schemes
All project files, directories, Xcode targets, frameworks, and schemes containing `LiveContainer` were renamed cleanly to `VYNEX` and synchronized across `VYNEX.xcodeproj/project.pbxproj`, schemes, `#import`/`#include` statements, and `dlopen` paths:

| Previous Path / Target | New Path / Target |
|---|---|
| `LiveContainer.xcodeproj` | `VYNEX.xcodeproj` |
| `LiveContainer/` | `VYNEX/` |
| `LiveContainerSwiftUI/` | `VYNEXSwiftUI/` |
| `LiveContainerSwiftUI/LiveContainerSwiftUI-Bridging-Header.h` | `VYNEXSwiftUI/VYNEXSwiftUI-Bridging-Header.h` |
| `LiveContainerSwiftUI/App/LiveContainerSwiftUIApp.swift` | `VYNEXSwiftUI/App/VYNEXSwiftUIApp.swift` |
| `xcconfigs/LiveContainer.xcconfig` | `xcconfigs/VYNEX.xcconfig` |
| `.../xcschemes/LiveContainer.xcscheme` | `.../xcschemes/VYNEX.xcscheme` |
| `.../xcschemes/LiveContainerSwiftUI.xcscheme` | `.../xcschemes/VYNEXSwiftUI.xcscheme` |
| `screenshots/livecontainer_icon.png` | `screenshots/vynex_icon.png` |
| Target `LiveContainer` → `VYNEX.app` | Target `VYNEX` → `VYNEX.app` |
| Target `LiveContainerSwiftUI` → `LiveContainerSwiftUI.framework` | Target `VYNEXSwiftUI` → `VYNEXSwiftUI.framework` |
| Target `LiveContainerShared` → `LiveContainerShared.framework` | Target `VYNEXShared` → `VYNEXShared.framework` |

## Preserved Legitimate Upstream References & Attribution
In compliance with AGPL-3.0 and strict engineering rules, VYNEX intentionally preserves:
1. **License & Copyright**: Root `LICENSE` (AGPL-3.0), `NOTICE`, upstream Git commit history (`upstream/main` `8db9124`), and in-app **Settings → Open-Source License & Attribution** crediting Duy Tran (`khanhduytran0`) and LiveContainer contributors (`https://github.com/LiveContainer/LiveContainer`).
2. **Internal Runtime C Entry Symbols & Legacy Preferences Compatibility**:
   - Linker entry symbol `_LiveContainerMainC` (`VYNEX/main.c`) and `LiveContainerMain` (`VYNEX/LCBootstrap.m`) kept intact to avoid ABI/entry-point regressions.
   - Internal ObjC class prefixes (`LCAppInfo`, `LCAppModel`, `LCContainer`, `LCSharedUtils`, `LCUtils`, `LCPath`) and plist/defaults keys (`LCAppInfo.plist`, `LCContainerInfo.plist`, `hideLiveContainer`, `PrimaryLiveContainerTeamId`) retained for compatibility with existing runtime hooks and guest containers.
3. **Submodule & External URLs**: `.gitmodules` continues pointing to the authentic upstream `litehook` repository; SideStore integration URLs remain authentic.
