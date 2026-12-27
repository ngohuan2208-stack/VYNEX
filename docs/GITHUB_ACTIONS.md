# GitHub Actions — Automated iOS Build

## Workflow File
- Primary CI workflow: [`.github/workflows/ios-build.yml`](../.github/workflows/ios-build.yml)
- Legacy upstream workflow (manual only): [`.github/workflows/build.yml`](../.github/workflows/build.yml)

## Triggers
- `push` to `main`, `vynex`, and version tags (`v*`)
- `pull_request` targeting `main` or `vynex`
- Manual `workflow_dispatch`

## Single-Job Pipeline (Debug + Release)
Runs both **Debug** and **Release** inside a single `macos-latest` job (avoiding duplicate macOS runner queue waits and redundant checkouts/SPM resolves):
1. Checkout repository (`submodules: recursive`, `fetch-depth: 0`)
2. Initialize required submodules (`litehook`)
3. Inspect Xcode, Swift, and installed iOS SDKs
4. Resolve Swift Package dependencies (`xcodebuild -resolvePackageDependencies`)
5. Validate `VYNEX.xcodeproj` and scheme `VYNEX` (`xcodebuild -list`)
6. **Debug**: Build iOS Simulator (`arm64`) + Generic iOS Device (unsigned)
7. **Release**: Build iOS Simulator (`arm64`) + Generic iOS Device (unsigned)
8. **Release Archive & Export**:
   - **When signing secrets are present**: Imports `.p12` certificate into a temporary keychain, installs `.mobileprovision`, builds signed `VYNEX.xcarchive`, and exports `VYNEX.ipa` (if `IOS_EXPORT_OPTIONS` is provided), then deletes temporary credentials/keychain.
   - **When signing secrets are absent**: Builds unsigned `VYNEX.xcarchive` and packages `VYNEX-unsigned.ipa` (`Payload/VYNEX.app`, clearly marked unsigned — requires re-signing via SideStore / AltStore / Sideloadly before installing on iOS).
9. Packages `build/VYNEX.xcarchive.tar.gz` and `build/VYNEX-unsigned.ipa`
10. Uploads full build artifact `vynex-ios-build-<run_id>-<run_attempt>` plus standalone `VYNEX-unsigned-ipa-<run_id>-<run_attempt>` (retention: 30 days)
11. Writes a structured Markdown build summary to `$GITHUB_STEP_SUMMARY`

## Optional Signing Secrets
Configure under **Settings → Secrets and variables → Actions** to enable signed IPA export:
- `IOS_CERTIFICATE_BASE64`: Base64-encoded `.p12` signing certificate
- `IOS_CERTIFICATE_PASSWORD`: Password for the `.p12` certificate
- `IOS_PROVISIONING_PROFILE_BASE64`: Base64-encoded `.mobileprovision` file
- `IOS_TEAM_ID`: 10-character Apple Developer Team ID
- `IOS_EXPORT_OPTIONS`: Base64-encoded `ExportOptions.plist`

Secrets are injected strictly via step `env:` variables and are never printed to logs.

## Downloading Artifacts
1. Open the repository on GitHub → **Actions** tab.
2. Select a completed **iOS Build — VYNEX** run.
3. Scroll to the **Artifacts** section and download `vynex-ios-build-<run_id>-<attempt>`.
4. Or via GitHub CLI:
   ```bash
   gh run download <RUN_ID> -R <OWNER>/<REPO>
   ```
