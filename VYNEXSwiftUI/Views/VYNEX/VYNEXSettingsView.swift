//
//  VYNEXSettingsView.swift
//  VYNEX
//
//  Redesigned Settings integrating real VYNEX configuration, appearance,
//  signing & JIT-Less diagnostics, storage/data management, advanced runtime
//  settings, and transparent About & open-source attribution.
//

import SwiftUI

struct VYNEXSettingsView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var runtimeService: VYNEXRuntimeService
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService

    @AppStorage("VYNEXAppearanceMode") private var appearanceModeRaw: String = VYNEXAppearanceMode.dark.rawValue
    @AppStorage("LCDontSignApp", store: LCUtils.appGroupUserDefault) private var dontSignApp = false
    @AppStorage("LCSwitchAppWithoutAsking") private var silentSwitchApp = false
    @AppStorage("LCOpenWebPageWithoutAsking") private var silentOpenWebPage = false

    @State private var showClearActivityConfirmation = false
    @State private var showAdvancedRuntimeSettings = false

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Unavailable"
    }

    private var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Unavailable"
    }

    private var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "com.vynex.app"
    }

    var body: some View {
        NavigationView {
            List {
                // Appearance
                Section("Appearance") {
                    Picker("Theme", selection: $appearanceModeRaw) {
                        ForEach(VYNEXAppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode.rawValue)
                        }
                    }
                }

                // Runtime & Signing
                Section {
                    HStack {
                        Text("Runtime Mode")
                        Spacer()
                        Text(runtimeService.runtimeModeSummary)
                            .font(VYNEXFont.caption)
                            .foregroundColor(.vySecondaryText)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("JIT-Less Certificate")
                        Spacer()
                        VYStatusBadge(
                            text: runtimeService.isJITLessConfigured ? "Configured" : "Not Configured",
                            color: runtimeService.isJITLessConfigured ? .vySuccess : .vyWarning
                        )
                    }

                    NavigationLink {
                        LCJITLessDiagnoseView()
                    } label: {
                        Label("JIT-Less Diagnostics & Entitlements", systemImage: "stethoscope")
                    }

                    Button {
                        showAdvancedRuntimeSettings = true
                    } label: {
                        Label("Advanced Runtime & Certificate Settings", systemImage: "slider.horizontal.3")
                    }

                    if #available(iOS 16.1, *) {
                        NavigationLink {
                            LCMultitaskSettingView()
                        } label: {
                            Label("Multitask Window Settings", systemImage: "macwindow.on.rectangle")
                        }
                    }
                } header: {
                    Text("Runtime & Signing")
                } footer: {
                    Text("Import signing certificates, configure external JIT enablers, and manage multi-instance VYNEX containers in Advanced Runtime Settings.")
                }

                // Behavior
                Section("Runtime Behavior") {
                    Toggle("Skip Automatic App Re-Signing", isOn: $dontSignApp)
                    Toggle("Switch Apps Without Confirmation", isOn: $silentSwitchApp)
                    Toggle("Open URLs Without Prompt", isOn: $silentOpenWebPage)
                }

                // Storage & Data
                Section("Storage & Container Data") {
                    if sharedModel.multiLCStatus != 2 {
                        NavigationLink {
                            LCStorageManagementView()
                                .environmentObject(sharedModel)
                        } label: {
                            Label("Storage Management", systemImage: "externaldrive.fill")
                        }
                    }

                    NavigationLink {
                        LCDataManagementView()
                            .environmentObject(sharedModel)
                    } label: {
                        Label("Container Data Management", systemImage: "folder.fill.badge.gearshape")
                    }

                    Button(role: .destructive) {
                        showClearActivityConfirmation = true
                    } label: {
                        Label("Clear Recent Activity Log", systemImage: "clock.arrow.circlepath")
                    }
                    .disabled(runtimeService.recentActivities.isEmpty)
                }

                // About & Attribution
                Section("About & Licensing") {
                    NavigationLink {
                        VYNEXAboutView(
                            appVersion: appVersion,
                            appBuild: appBuild,
                            bundleIdentifier: bundleIdentifier
                        )
                    } label: {
                        Label("About VYNEX", systemImage: "info.circle.fill")
                    }

                    NavigationLink {
                        VYNEXLicenseAttributionView()
                    } label: {
                        Label("Open-Source License & Attribution", systemImage: "doc.plaintext.fill")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAdvancedRuntimeSettings) {
                LCSettingsView()
                    .environmentObject(sharedModel)
            }
            .confirmationDialog(
                "Clear recent activity log?",
                isPresented: $showClearActivityConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Activity Log", role: .destructive) {
                    runtimeService.clearActivities()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - About VYNEX View

struct VYNEXAboutView: View {
    let appVersion: String
    let appBuild: String
    let bundleIdentifier: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VYNEXSpacing.lg) {
                VYCard {
                    VStack(spacing: VYNEXSpacing.sm) {
                        Image("VXLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 84, height: 84)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        Text("VYNEX")
                            .font(VYNEXFont.title2)
                            .foregroundColor(.vyTextPrimary)
                        Text("Run Beyond Limits.")
                            .font(VYNEXFont.subheadline)
                            .foregroundColor(.vyPrimary)
                        Text("iOS Application Virtualization & IPA Runtime")
                            .font(VYNEXFont.caption)
                            .foregroundColor(.vySecondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, VYNEXSpacing.sm)
                }

                VYSectionHeader(title: "Product Identity")
                VYCard {
                    VStack(spacing: 2) {
                        VYInfoRow(title: "Display Name", value: "VYNEX")
                        VYInfoRow(title: "Bundle Identifier", value: bundleIdentifier, isMonospaced: true)
                        VYInfoRow(title: "Version", value: appVersion)
                        VYInfoRow(title: "Build", value: appBuild, isMonospaced: true)
                        VYInfoRow(title: "URL Scheme", value: LCUtils.appUrlScheme() ?? "vynex", isMonospaced: true)
                    }
                }

                VYSectionHeader(title: "Technical Honesty")
                VYCard {
                    Text("VYNEX is built atop the open-source LiveContainer runtime architecture and adds a redesigned native iOS interface, structured IPA validation & inspection, container backup/restore tooling, and a public-API Device Information Center. Execution of guest IPAs remains governed by iOS code signing, sandbox boundaries, entitlements, and JIT/JIT-Less capabilities.")
                        .font(VYNEXFont.footnote)
                        .foregroundColor(.vySecondaryText)
                }
            }
            .padding(VYNEXSpacing.md)
        }
        .background(Color.vyBackground.ignoresSafeArea())
        .navigationTitle("About VYNEX")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Open-Source License & Attribution View

struct VYNEXLicenseAttributionView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VYNEXSpacing.md) {
                VYSectionHeader(title: "Upstream Heritage")
                VYCard {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        Text("LiveContainer (AGPL-3.0)")
                            .font(VYNEXFont.headline)
                            .foregroundColor(.vyTextPrimary)
                        Text("VYNEX is a derivative work of the open-source LiveContainer project originally created by Duy Tran (khanhduytran0) and the LiveContainer contributors (https://github.com/LiveContainer/LiveContainer). VYNEX preserves all required copyright notices, AGPL-3.0 licensing terms, and upstream runtime attributions.")
                            .font(VYNEXFont.footnote)
                            .foregroundColor(.vySecondaryText)
                    }
                }

                VYSectionHeader(title: "Third-Party Components")
                VYCard {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        attributionRow(name: "litehook", license: "MIT License", detail: "Mach-O symbol rebinding and runtime hooking submodule.")
                        Divider().background(Color.vyBorder)
                        attributionRow(name: "libarchive", license: "BSD 2-Clause License", detail: "Archive decompression used for IPA and backup extraction.")
                        Divider().background(Color.vyBorder)
                        attributionRow(name: "swift-asn1", license: "Apache-2.0 License", detail: "ASN.1 / PKCS#12 parsing support for signing certificates.")
                    }
                }
            }
            .padding(VYNEXSpacing.md)
        }
        .background(Color.vyBackground.ignoresSafeArea())
        .navigationTitle("License & Attribution")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func attributionRow(name: String, license: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(name)
                    .font(VYNEXFont.subheadline.weight(.semibold))
                    .foregroundColor(.vyTextPrimary)
                Spacer()
                Text(license)
                    .font(VYNEXFont.caption2)
                    .foregroundColor(.vyPrimary)
            }
            Text(detail)
                .font(VYNEXFont.caption)
                .foregroundColor(.vySecondaryText)
        }
    }
}
