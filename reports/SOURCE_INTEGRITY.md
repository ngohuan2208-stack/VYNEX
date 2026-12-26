# VYNEX — Source Integrity Report (Phase A)

Date: 2026-12-26
Workspace: `/workspaces/VYNEX` (GitHub Codespaces, Linux x86_64)
Working branch: `vynex` (created from `main` at `c66229e`, merged upstream at `8db9124`)

## 1. Verified upstream identity

| Field | Value |
|---|---|
| Owner | `LiveContainer` (organization, not a fork) |
| Repository | `LiveContainer/LiveContainer` |
| Official URL | https://github.com/LiveContainer/LiveContainer |
| Verified via | `gh api search/repositories` + `gh api repos/LiveContainer/LiveContainer` |
| Default branch | `main` |
| Upstream commit | `8db9124` ("Fix #1797, bump version") |
| Stars | 15,946 (at audit time) |
| Description | "Run iOS apps without actually installing them!" |
| License | AGPL-3.0 (`LICENSE`, 34,523 bytes) |
| Latest release | `3.8.0` (2026-07-17), assets `LiveContainer.ipa`, `LiveContainer+SideStore.ipa` |
| Submodules in `.gitmodules` | `fishhook`, `litehook` |
| Submodules actually in git tree | `litehook` only (`a7e9f599d7f0b3d77008ad62bf10cb10dab6eca9`, MIT) |
| Git LFS | Not configured (`git lfs ls-files` empty; no LFS pointers in tree) |

`fishhook` is a stale `.gitmodules` entry with no gitlink in `HEAD`; `git clone --recurse-submodules` correctly initializes only `litehook`.

## 2. Clone verification

```
VYNEX-Workspace/upstream  -> pristine clone of LiveContainer/LiveContainer (main @ 8db9124)
/workspaces/VYNEX         -> VYNEX working repo, branch vynex, full upstream history merged
```

- `git -C VYNEX-Workspace/upstream status` — clean working tree
- `git -C VYNEX-Workspace/upstream submodule status` — `a7e9f599... litehook (heads/main)`
- Root repo `git status` — clean after merge; `litehook` submodule initialized at the exact upstream commit
- `git remote add upstream https://github.com/LiveContainer/LiveContainer.git` (reference only; never pushed)
- `origin` remains the pre-existing user repository `https://github.com/ngohuan2208-stack/VYNEX` (never pushed)

## 3. Source completeness inventory

| Category | Count / Status |
|---|---|
| Tracked files (upstream) | 252 |
| Swift files | 47 |
| Objective-C `.m` files | 45 |
| C `.c` files | 4 |
| Headers `.h` | 43 |
| Xcode project | `LiveContainer.xcodeproj/project.pbxproj` (83,112 bytes, Xcode 16+ synchronized root groups) |
| Shared Xcode schemes | 3 (`LiveContainer`, `LiveContainerSwiftUI`, `LiveProcess`) |
| Info.plist files | 9 (app + 3 extensions + frameworks/resources) |
| Entitlements files | 5 (`entitlements.xml`, `entitlements.catalyst.xml`, 3 extensions) |
| xcconfig files | 5 |
| Asset catalogs | `Resources/Assets.xcassets` (AppIcon, AppIconGrey, colors, images) |
| Localization | `Resources/Localizable.xcstrings` + 38 `.lproj/InfoPlist.strings` |
| Embedded binary framework | `Resources/Frameworks/CydiaSubstrate.framework` (+ LICENSE) |
| Submodule source | `litehook/src/litehook.c` (+ MIT LICENSE) |
| GitHub Actions | `.github/workflows/build.yml`, `.github/workflows/update_source.yml` |
| SPM dependency | `SwiftASN1` (resolved in `project.xcworkspace/xcshareddata/swiftpm/Package.resolved`, linked by `LiveContainerSwiftUI`) |
| Other dependency references | `libarchive.tbd`, `IOKit.framework`, `UniformTypeIdentifiers.framework` (SDK-provided) |
| Screenshots | 6 files in `screenshots/` |

### Static validation results (Linux, no Xcode)

- 27 plist / entitlements / scheme files validated with `plistlib` / `ElementTree`: **0 structural errors in app files**.
  - `litehook/Tests/entitlements.plist` (submodule test fixture) omits the `<?xml ...?>` declaration, which Python's `plistlib` rejects without an explicit format; Apple's parser accepts it. Not a project defect.
- `project.pbxproj`: all 42 `path = ...` references resolve to existing files, directories, or build products (`*.app`, `*.framework`, `*.dylib`, `*.appex`, `*.xctest`) except SDK-relative paths. No missing source files.
- `SwiftASN1` SPM dependency present in `Package.resolved`; requires network/package resolution on macOS.
- `.gitmodules` contains a stale `fishhook` entry with no matching gitlink; left untouched to avoid altering upstream history, documented here.

### Supplied VX logo

- `2FBB2C9E-20F4-48FB-A28E-4DAF285FC4D9.png` — 2048×2048 RGB PNG, 2,042,674 bytes, committed in `c66229e`.
- Used as the canonical source for the VYNEX app icon (must not be replaced with a generated logo).

## 4. Integrity verdict

**PASS** — upstream source is complete and consistent with the verified public repository at commit `8db9124`. The only environment limitation is that iOS compilation cannot be executed in Linux Codespaces; see `reports/BASELINE_BUILD.md`.
