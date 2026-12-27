# VYNEX

**Run Beyond Limits.**

VYNEX is an iOS Application Virtualization & IPA Runtime built on top of the open-source [LiveContainer](https://github.com/LiveContainer/LiveContainer) runtime engine (AGPL-3.0). It combines LiveContainer's native Mach-O loader, `dyld` hooks, JIT/JIT-Less execution, and isolated app containers with a redesigned five-tab native SwiftUI interface, a real `libarchive`-backed IPA inspection and import pipeline, container backup/restore tooling, and a public-API Device Information Center.

<p align="center">
  <img src="screenshots/vynex_icon.png" alt="VYNEX VX Logo" width="128" />
</p>

## Key Features
- **Five-Tab Native iOS Interface**: `Home`, `Library`, `Import`, `Device`, and `Settings` designed with VYNEX's dark technical identity (`#111318`, `#191D26`, `#536DFE`, `#FFFFFF`, `#9299A8`) plus adaptive Light/Dark support for iPhone and iPad.
- **Real IPA Import & Validation**: Native iOS Document Picker, streaming ZIP header verification, real free-storage pre-checks, `libarchive` extraction, `Info.plist` metadata & icon parsing, Mach-O architecture and FairPlay encryption inspection, and duplicate Bundle ID resolution.
- **Application Management & Details**: Search, sort, and filter imported applications; launch via the preserved runtime engine; inspect bundle metadata, Mach-O slices, and entitlements; manage containers; create and restore ZIP container backups; and safely remove applications.
- **Device Information Center**: Lightweight illustrative iPhone/iPad visualization plus live public-API hardware identity (`utsname` / `sysctlbyname("kern.osversion")`), asynchronous filesystem storage breakdown, physical RAM vs VYNEX process memory & GCD memory pressure monitoring, and runtime/JIT diagnostics.
- **Automated iOS CI**: GitHub Actions macOS build workflow (`.github/workflows/ios-build.yml`) compiling iOS Simulator (arm64), Generic iOS Device (unsigned), and Release Archive / conditional signed IPA export.

## Project Structure
- `VYNEX/` — Native bootstrapper, Mach-O utilities, `dyld` hooks, and guest hooks
- `VYNEXSwiftUI/` — SwiftUI 5-tab UI (`Views/VYNEX/`), Core services (`Core/`), models, multitask support, and Security.framework signer
- `LiveProcess/`, `LaunchAppExtension/`, `ShareExtension/`, `SideStoreSupport/`, `TweakLoader/` — Supporting extensions and runtime frameworks
- `litehook/` — Git submodule for Mach-O symbol rebinding
- `docs/` — Architecture, repository audit, rebranding report, runtime, IPA import, device information, building, GitHub Actions, testing, performance, known limitations, and roadmap
- `reports/` — Baseline build, source integrity, git integrity, and CI build reports

## Documentation
- [Architecture](docs/ARCHITECTURE.md)
- [Runtime Engine](docs/RUNTIME.md)
- [IPA Import Pipeline](docs/IPA_IMPORT.md)
- [Device Information Center](docs/DEVICE_INFORMATION.md)
- [Building Locally](docs/BUILDING.md)
- [GitHub Actions CI](docs/GITHUB_ACTIONS.md)
- [Testing & Verification](docs/TESTING.md)
- [Performance & Stability](docs/PERFORMANCE.md)
- [Known Limitations](docs/KNOWN_LIMITATIONS.md)
- [Rebranding Report](docs/REBRANDING_REPORT.md)
- [Repository Audit](docs/REPOSITORY_AUDIT.md)
- [Engineering Roadmap](docs/VYNEX_ROADMAP.md)

## Technical Honesty & Limitations
VYNEX does not bypass Apple code signing or iOS sandbox rules. Guest IPA execution requires a physical iOS device and either an active external JIT enabler or a valid developer signing certificate configured for JIT-Less mode. FairPlay-encrypted App Store IPAs, restricted entitlements (Push Notifications, iCloud, CarPlay, VPN), and Simulator guest execution are not supported. See [Known Limitations](docs/KNOWN_LIMITATIONS.md).

## License & Attribution
VYNEX is distributed under the **GNU Affero General Public License v3.0 (AGPL-3.0)** — see [LICENSE](LICENSE) and [NOTICE](NOTICE).

VYNEX is a derivative work of [LiveContainer](https://github.com/LiveContainer/LiveContainer) by Duy Tran (`khanhduytran0`) and the LiveContainer contributors. All mandatory upstream copyright notices, license obligations, and third-party attributions (`litehook`, `libarchive`, `swift-asn1`) are preserved.
