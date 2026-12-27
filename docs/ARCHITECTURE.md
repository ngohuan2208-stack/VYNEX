# VYNEX Architecture

## Overview

VYNEX is an iOS Application Virtualization & IPA Runtime built on top of the open-source [LiveContainer](https://github.com/VYNEX/LiveContainer) runtime engine (AGPL-3.0). Rather than replacing the battle-tested Mach-O bootstrapper, `dyld` hooks, and multi-container sandboxing engine with an unproven stub, VYNEX preserves the native runtime targets while introducing a clean, modular SwiftUI application layer and Core service layer.

## Module Organization

```text
VYNEX.xcodeproj
├── VYNEX/                  # Preserved host app bootstrap, Mach-O loader, dyld & guest hooks
│   ├── main.c                      # Entry point (LiveContainerMainC -> LiveContainerShared)
│   ├── LCBootstrap.m               # Runtime bootstrapper (LiveContainerMain -> guest or SwiftUI)
│   ├── LCSharedUtils.m             # Shared app group, container lock, URL scheme routing
│   ├── LCMachOUtils.m              # Mach-O header parsing, patching, encryption & signature checks
│   ├── dyld_bypass_validation.m    # JIT / JIT-Less dyld library validation hooks
│   ├── Tweaks/                     # SecItem, NSUserDefaults, NSFileManager, Dyld, IDFV guest hooks
│   └── LivePlugInSupport/          # XPC guest plugin server and NSExtension hooks
├── VYNEXSwiftUI/           # UI & Core Swift/ObjC framework (auto-synced by Xcode)
│   ├── App/
│   │   ├── VyNEXSwiftUIApp.swift   # SwiftUI @main entry point mounting VYNEXTabView
│   │   └── AppDelegate.swift       # UIApplicationDelegate + SceneDelegate + App Intents
│   ├── Core/
│   │   ├── Runtime/
│   │   │   └── VYNEXRuntimeEngine.swift      # State machine, compatibility report, launch & activity log
│   │   ├── IPAParser/
│   │   │   └── VYNEXIPAParser.swift          # Streaming ZIP check, libarchive unpack, Info.plist & Mach-O inspector
│   │   ├── ContainerManager/
│   │   │   └── VYNEXContainerManager.swift   # Async sizing, bundle inspector, ZIP backup/restore, safe removal
│   │   └── DeviceInfo/
│   │       └── VYNEXDeviceInfoService.swift  # Public sysctl/FileManager/mach_task_basic_info/GCD telemetry
│   ├── Views/
│   │   ├── VYNEX/                  # Redesigned 5-tab VYNEX interface + Design System
│   │   │   ├── VYNEXDesignSystem.swift
│   │   │   ├── VYNEXTabIdentifier.swift
│   │   │   ├── VYNEXTabView.swift
│   │   │   ├── VYNEXHomeView.swift
│   │   │   ├── VYNEXLibraryView.swift
│   │   │   ├── VYNEXImportView.swift
│   │   │   ├── VYNEXAppDetailView.swift
│   │   │   ├── VYNEXDeviceView.swift
│   │   │   └── VYNEXSettingsView.swift
│   │   ├── AppList/                # Preserved container/app preference editors (LCAppSettingsView, LCContainerView)
│   │   └── Settings/               # Preserved JIT-Less diagnostics, storage/data management, multitask settings
│   ├── Models/                     # LCAppInfo, LCAppModel, LCContainer, LCStorageManagementModel
│   ├── MultitaskSupport/           # Virtual windowing, PiP, status bar, scene hosting
│   ├── Utilities/                  # LCUtils, Shared.swift (LCPath, SharedModel), libarchive unarchive.m
│   └── codesign/                   # Security.framework CodeSigner & PKCS#12 parser
├── LiveProcess/                    # App Extension hosting isolated guest app processes
├── LaunchAppExtension/             # AppIntents shortcut extension (vynex://vynex-launch)
├── ShareExtension/                 # Share sheet extension routing files into VYNEX
├── SideStoreSupport/               # Optional SideStore integration framework
├── TweakLoader/                    # Dynamic tweak loader library
├── litehook/                       # Git submodule: Mach-O symbol rebinding
├── Resources/Assets.xcassets/      # VXLogo, AppIcon (light/dark/tinted), VYNEX color tokens
└── xcconfigs/                      # Bundle ID (com.vynex.app) & App Group configuration
```

## Architectural Principles

1. **Strict Separation of UI and Runtime**:
   - The 5-tab VYNEX UI (`Views/VYNEX/`) never mutates containers or parses binaries directly on the main thread; it delegates to `Core/` services (`VYNEXIPAParser`, `VYNEXContainerManager`, `VYNEXDeviceInfoService`, `VYNEXRuntimeService`), which in turn bridge cleanly to the preserved LiveContainer runtime (`LCAppModel`, `LCAppInfo`, `LCSharedUtils`, `LCMachOUtils`, `unarchive.m`).
2. **Main-Thread Protection**:
   - Archive extraction (`libarchive`), Mach-O inspection, filesystem directory sizing, and ZIP backup/restore all execute in detached background tasks with cancellation handling.
3. **Preserved Runtime Compatibility**:
   - Internal binary entry points (`LiveContainerMainC`, `LiveContainerMain`, `VYNEXShared.framework`, `VYNEXSwiftUI.framework`, `LiveProcess.appex`) remain aligned with `VYNEX.xcodeproj` targets so no launch-time `dlopen`/`dlsym` regressions occur.
4. **Adaptive Native iOS Design**:
   - Built for iOS 15.0+ deployment target using native SwiftUI navigation, Dynamic Type typography, Light and Dark appearance tokens (dark brand exact hex `#111318`, `#191D26`, `#536DFE`, `#FFFFFF`, `#9299A8`), and responsive iPhone/iPad grids.
