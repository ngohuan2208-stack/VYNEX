# Building VYNEX

## Requirements
- **macOS** with **Xcode 16.2+** (CI verified on **Xcode 26.6**, **Swift 6.3.3**, iOS SDK 26.5)
- **iOS Deployment Target**: iOS 15.0+ (iPhone & iPad)
- **Git submodules** initialized (`litehook`)
- **Apple Developer Team / Signing Certificate** (required only for signed device installation / IPA export; unsigned compilation works without signing credentials)

> **Note on GitHub Codespaces:** Codespaces runs Linux (`x86_64`) without Xcode or the iOS SDK. Local development, refactoring, and static checks are performed in Codespaces, while actual iOS compilation runs on GitHub Actions `macos-latest` runners or a local Mac.

## Clone & Initialize Submodules
```bash
git clone --recurse-submodules https://github.com/ngohuan2208-stack/VYNEX.git
cd VYNEX
git submodule update --init --recursive
```

## Inspect Schemes & Resolve Packages
```bash
xcodebuild -list -project VYNEX.xcodeproj
xcodebuild -resolvePackageDependencies -project VYNEX.xcodeproj -scheme VYNEX
```

## Build Commands

### 1. iOS Simulator (arm64, unsigned)
```bash
xcodebuild build \
  -project VYNEX.xcodeproj \
  -scheme VYNEX \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  ARCHS=arm64 \
  ONLY_ACTIVE_ARCH=YES \
  CODE_SIGNING_ALLOWED=NO
```

### 2. Generic iOS Device (unsigned compilation check)
```bash
xcodebuild build \
  -project VYNEX.xcodeproj \
  -scheme VYNEX \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO
```

### 3. Signed Archive & IPA Export (requires Apple signing credentials)
Configure `DEVELOPMENT_TEAM` and provisioning profiles for:
- `com.vynex.app` (Main app)
- `com.vynex.app.LiveProcess`
- `com.vynex.app.LaunchAppExtension`
- `com.vynex.app.ShareExtension`
- App Group: `group.com.vynex.app`

Then archive and export:
```bash
xcodebuild archive \
  -project VYNEX.xcodeproj \
  -scheme VYNEX \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/VYNEX.xcarchive \
  DEVELOPMENT_TEAM="<YOUR_TEAM_ID>"

xcodebuild -exportArchive \
  -archivePath build/VYNEX.xcarchive \
  -exportOptionsPlist ExportOptions.plist \
  -exportPath build/export
```
