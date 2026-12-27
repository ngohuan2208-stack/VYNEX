//
//  VYNEXSettingsView.swift
//  VYNEX
//
//  Redesigned Settings integrating VYNEX configuration, appearance,
//  in-app Vietnamese/English language switcher, signing & JIT-Less diagnostics,
//  storage/data management, advanced runtime settings, author profile, and AGPL-3.0 attribution.
//

import SwiftUI

struct VYNEXSettingsView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var runtimeService: VYNEXRuntimeService
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService

    @AppStorage("VYNEXAppearanceMode") private var appearanceModeRaw: String = VYNEXAppearanceMode.dark.rawValue
    @AppStorage("VYNEXLanguage") private var languageRaw: String = VYNEXLanguage.system.rawValue
    @AppStorage(VYNEXRuntimeService.launchModeDefaultsKey) private var launchModeRaw: String = VYNEXLaunchMode.standalone.rawValue
    @AppStorage("LCDontSignApp", store: LCUtils.appGroupUserDefault) private var dontSignApp = false
    @AppStorage("LCSwitchAppWithoutAsking") private var silentSwitchApp = false
    @AppStorage("LCOpenWebPageWithoutAsking") private var silentOpenWebPage = false

    @State private var showClearActivityConfirmation = false
    @State private var showAdvancedRuntimeSettings = false
    @State private var cacheCleanedMessage: String?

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
                // Appearance & Language
                Section(VYNEXL10n.t("Appearance & Language", vi: "Giao diện & Ngôn ngữ")) {
                    Picker(VYNEXL10n.t("Theme", vi: "Chế độ màu"), selection: $appearanceModeRaw) {
                        ForEach(VYNEXAppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode.rawValue)
                        }
                    }

                    Picker(VYNEXL10n.t("Language", vi: "Ngôn ngữ"), selection: $languageRaw) {
                        ForEach(VYNEXLanguage.allCases) { lang in
                            Text(lang.label).tag(lang.rawValue)
                        }
                    }
                }

                // Runtime & Signing
                Section {
                    Picker(VYNEXL10n.t("Launch Mode", vi: "Chế độ mở ứng dụng"), selection: $launchModeRaw) {
                        ForEach(VYNEXLaunchMode.allCases) { mode in
                            Label(mode.label, systemImage: mode.symbolName).tag(mode.rawValue)
                        }
                    }
                    .onChange(of: launchModeRaw) { newValue in
                        let isWindow = (newValue == VYNEXLaunchMode.window.rawValue)
                        LCUtils.appGroupUserDefault.set(isWindow, forKey: "LCLaunchInMultitaskMode")
                    }

                    HStack {
                        Text(VYNEXL10n.t("Runtime Mode", vi: "Chế độ Runtime"))
                        Spacer()
                        Text(runtimeService.runtimeModeSummary)
                            .font(VYNEXFont.caption)
                            .foregroundColor(.vySecondaryText)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text(VYNEXL10n.t("JIT-Less Certificate", vi: "Chứng chỉ JIT-Less"))
                        Spacer()
                        VYStatusBadge(
                            text: runtimeService.isJITLessConfigured
                                ? VYNEXL10n.t("Configured", vi: "Đã cấu hình")
                                : VYNEXL10n.t("Not Configured", vi: "Chưa cấu hình"),
                            color: runtimeService.isJITLessConfigured ? .vySuccess : .vyWarning
                        )
                    }

                    NavigationLink {
                        LCJITLessDiagnoseView()
                    } label: {
                        Label(
                            VYNEXL10n.t("JIT-Less Diagnostics & Entitlements", vi: "Chẩn đoán JIT-Less & Entitlements"),
                            systemImage: "stethoscope"
                        )
                    }

                    Button {
                        showAdvancedRuntimeSettings = true
                    } label: {
                        Label(
                            VYNEXL10n.t("Advanced Runtime & Certificate Settings", vi: "Cài đặt Runtime & Chứng chỉ nâng cao"),
                            systemImage: "slider.horizontal.3"
                        )
                    }

                    if #available(iOS 16.1, *) {
                        NavigationLink {
                            LCMultitaskSettingView()
                        } label: {
                            Label(
                                VYNEXL10n.t("Multitask Window Settings", vi: "Cài đặt cửa sổ đa nhiệm"),
                                systemImage: "macwindow.on.rectangle"
                            )
                        }
                    }
                } header: {
                    Text(VYNEXL10n.t("Runtime & Signing", vi: "Runtime & Ký ứng dụng"))
                } footer: {
                    Text(VYNEXL10n.t(
                        "Full-Screen launches apps directly like classic LiveContainer.",
                        vi: "Toàn màn hình mở thẳng ứng dụng như LiveContainer gốc."
                    ))
                }

                // Behavior
                Section(VYNEXL10n.t("Runtime Behavior", vi: "Hành vi Runtime")) {
                    Toggle(VYNEXL10n.t("Skip Automatic App Re-Signing", vi: "Không tự động ký lại ứng dụng mới"), isOn: $dontSignApp)
                    Toggle(VYNEXL10n.t("Switch Apps Without Confirmation", vi: "Chuyển ứng dụng không cần hỏi lại"), isOn: $silentSwitchApp)
                    Toggle(VYNEXL10n.t("Open URLs Without Prompt", vi: "Mở liên kết không cần xác nhận"), isOn: $silentOpenWebPage)
                }

                // Storage & Data
                Section(VYNEXL10n.t("Storage & Container Data", vi: "Dung lượng & Dữ liệu Container")) {
                    if sharedModel.multiLCStatus != 2 {
                        NavigationLink {
                            LCStorageManagementView()
                                .environmentObject(sharedModel)
                        } label: {
                            Label(VYNEXL10n.t("Storage Management", vi: "Quản lý dung lượng"), systemImage: "externaldrive.fill")
                        }
                    }

                    NavigationLink {
                        LCDataManagementView()
                            .environmentObject(sharedModel)
                    } label: {
                        Label(VYNEXL10n.t("Container Data Management", vi: "Quản lý dữ liệu Container"), systemImage: "folder.fill.badge.gearshape")
                    }

                    Button {
                        VYHaptics.light()
                        VYNEXRuntimeService.clearIconCache()
                        Task.detached(priority: .userInitiated) {
                            let freed = VYNEXIPAParser.purgeStaleTemporaryFiles(olderThan: 0)
                            let formatted = VYNEXStorageCalculator.formatBytes(freed)
                            await MainActor.run {
                                cacheCleanedMessage = VYNEXL10n.t(
                                    "Cleared icon cache & \(formatted) of temporary files.",
                                    vi: "Đã xả cache icon & dọn \(formatted) tệp tạm."
                                )
                                deviceService.refreshAll()
                            }
                        }
                    } label: {
                        Label(VYNEXL10n.t("Clear Temp Cache & Free RAM", vi: "Dọn bộ nhớ tạm & Giải phóng RAM"), systemImage: "sparkles")
                    }

                    if let cacheCleanedMessage {
                        Text(cacheCleanedMessage)
                            .font(VYNEXFont.caption)
                            .foregroundColor(.vySuccess)
                    }

                    Button(role: .destructive) {
                        showClearActivityConfirmation = true
                    } label: {
                        Label(VYNEXL10n.t("Clear Recent Activity Log", vi: "Xóa nhật ký hoạt động gần đây"), systemImage: "clock.arrow.circlepath")
                    }
                    .disabled(runtimeService.recentActivities.isEmpty)
                }

                // About & Licensing
                Section(VYNEXL10n.t("About & Licensing", vi: "Giới thiệu & Giấy phép")) {
                    NavigationLink {
                        VYNEXAboutView(
                            appVersion: appVersion,
                            appBuild: appBuild,
                            bundleIdentifier: bundleIdentifier
                        )
                    } label: {
                        Label(VYNEXL10n.t("About VYNEX & Developer", vi: "Về VYNEX & Tác giả"), systemImage: "info.circle.fill")
                    }

                    NavigationLink {
                        VYNEXLicenseAttributionView()
                    } label: {
                        Label(VYNEXL10n.t("Open-Source License & Attribution", vi: "Giấy phép mã nguồn mở & Ghi nguồn"), systemImage: "doc.plaintext.fill")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(VYNEXL10n.t("Settings", vi: "Cài đặt"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAdvancedRuntimeSettings) {
                LCSettingsView()
                    .environmentObject(sharedModel)
            }
            .confirmationDialog(
                VYNEXL10n.t("Clear recent activity log?", vi: "Xóa toàn bộ nhật ký hoạt động gần đây?"),
                isPresented: $showClearActivityConfirmation,
                titleVisibility: .visible
            ) {
                Button(VYNEXL10n.t("Clear Activity Log", vi: "Xóa nhật ký"), role: .destructive) {
                    runtimeService.clearActivities()
                }
                Button(VYNEXL10n.t("Cancel", vi: "Hủy"), role: .cancel) {}
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - About VYNEX & Developer View

struct VYNEXAboutView: View {
    let appVersion: String
    let appBuild: String
    let bundleIdentifier: String

    private let repoURL = URL(string: "https://github.com/ngohuan2208-stack/VYNEX")
    private let githubProfileURL = URL(string: "https://github.com/wioos28")
    private let tiktokURL = URL(string: "https://www.tiktok.com/@wioos28")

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
                        Text(VYNEXL10n.t(
                            "iOS Application Virtualization & IPA Runtime",
                            vi: "Ảo hóa ứng dụng iOS & Runtime chạy IPA"
                        ))
                        .font(VYNEXFont.caption)
                        .foregroundColor(.vySecondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, VYNEXSpacing.sm)
                }

                VYSectionHeader(title: VYNEXL10n.t("Developer & Repository", vi: "Tác giả & Kho mã nguồn"))
                VYCard {
                    VStack(spacing: 4) {
                        VYInfoRow(title: VYNEXL10n.t("Developer", vi: "Nhà phát triển"), value: "Huân Ngô (WStudio)")
                        VYInfoRow(title: VYNEXL10n.t("License", vi: "Giấy phép"), value: "GNU AGPL-3.0")

                        Divider().background(Color.vyBorder).padding(.vertical, 6)

                        if let repoURL {
                            Link(destination: repoURL) {
                                linkRow(
                                    icon: "chevron.left.forwardslash.chevron.right",
                                    title: VYNEXL10n.t("VYNEX GitHub Repository", vi: "Kho mã nguồn VYNEX"),
                                    subtitle: "github.com/ngohuan2208-stack/VYNEX"
                                )
                            }
                        }

                        if let githubProfileURL {
                            Link(destination: githubProfileURL) {
                                linkRow(
                                    icon: "person.crop.circle.fill",
                                    title: "GitHub (@wioos28)",
                                    subtitle: "github.com/wioos28"
                                )
                            }
                        }

                        if let tiktokURL {
                            Link(destination: tiktokURL) {
                                linkRow(
                                    icon: "play.rectangle.fill",
                                    title: "TikTok (@wioos28)",
                                    subtitle: "tiktok.com/@wioos28"
                                )
                            }
                        }
                    }
                }

                VYSectionHeader(title: VYNEXL10n.t("Product Identity", vi: "Thông tin ứng dụng"))
                VYCard {
                    VStack(spacing: 2) {
                        VYInfoRow(title: VYNEXL10n.t("Display Name", vi: "Tên hiển thị"), value: "VYNEX")
                        VYInfoRow(title: "Bundle Identifier", value: bundleIdentifier, isMonospaced: true)
                        VYInfoRow(title: VYNEXL10n.t("Version", vi: "Phiên bản"), value: appVersion)
                        VYInfoRow(title: VYNEXL10n.t("Build", vi: "Bản dựng"), value: appBuild, isMonospaced: true)
                        VYInfoRow(title: "URL Scheme", value: LCUtils.appUrlScheme() ?? "vynex", isMonospaced: true)
                    }
                }

                VYSectionHeader(title: VYNEXL10n.t("Technical Scope", vi: "Phạm vi kỹ thuật"))
                VYCard {
                    Text(VYNEXL10n.t(
                        "Native SwiftUI IPA runtime, libarchive extraction, container backup/restore, and live iOS diagnostics.",
                        vi: "Runtime chạy IPA SwiftUI thuần, giải nén libarchive, sao lưu container và chẩn đoán thiết bị trực tiếp."
                    ))
                    .font(VYNEXFont.footnote)
                    .foregroundColor(.vySecondaryText)
                }
            }
            .padding(VYNEXSpacing.md)
        }
        .background(Color.vyBackground.ignoresSafeArea())
        .navigationTitle(VYNEXL10n.t("About VYNEX", vi: "Về VYNEX"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func linkRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: VYNEXSpacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.vyPrimary)
                .frame(width: 28, height: 28)
                .background(Color.vyPrimary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(VYNEXFont.subheadline.weight(.semibold))
                    .foregroundColor(.vyTextPrimary)
                Text(subtitle)
                    .font(VYNEXFont.monoCaption)
                    .foregroundColor(.vySecondaryText)
            }
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.vySecondaryText)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Open-Source License & Attribution View

struct VYNEXLicenseAttributionView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VYNEXSpacing.md) {
                VYSectionHeader(title: VYNEXL10n.t("Open-Source License", vi: "Giấy phép mã nguồn mở"))
                VYCard {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        Text("GNU AGPL-3.0")
                            .font(VYNEXFont.headline)
                            .foregroundColor(.vyTextPrimary)
                        Text(VYNEXL10n.t(
                            "VYNEX (Copyright © 2026 Huân Ngô) is open-source software licensed under GNU AGPL-3.0. Its runtime engine is derived from the open-source LiveContainer project by Duy Tran (khanhduytran0) and contributors. All mandatory copyright notices and license obligations are preserved in LICENSE and NOTICE.",
                            vi: "VYNEX (Copyright © 2026 Huân Ngô) là phần mềm mã nguồn mở phát hành theo GNU AGPL-3.0. Phần lõi runtime được phát triển kế thừa từ dự án mã nguồn mở LiveContainer của Duy Tran (khanhduytran0) và các cộng tác viên. Mọi thông báo bản quyền và nghĩa vụ giấy phép bắt buộc được bảo toàn đầy đủ trong LICENSE và NOTICE."
                        ))
                        .font(VYNEXFont.footnote)
                        .foregroundColor(.vySecondaryText)
                    }
                }

                VYSectionHeader(title: VYNEXL10n.t("Third-Party Components", vi: "Thành phần bên thứ ba"))
                VYCard {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        attributionRow(name: "litehook", license: "MIT License", detail: VYNEXL10n.t("Mach-O symbol rebinding and runtime hooking submodule.", vi: "Submodule hỗ trợ rebind symbol Mach-O và hook trong runtime."))
                        Divider().background(Color.vyBorder)
                        attributionRow(name: "libarchive", license: "BSD 2-Clause", detail: VYNEXL10n.t("Archive decompression used for IPA and backup extraction.", vi: "Thư viện giải nén gói IPA và bản sao lưu container."))
                        Divider().background(Color.vyBorder)
                        attributionRow(name: "swift-asn1", license: "Apache-2.0", detail: VYNEXL10n.t("ASN.1 / PKCS#12 parsing support for signing certificates.", vi: "Hỗ trợ phân tích ASN.1 / PKCS#12 cho chứng chỉ ký."))
                    }
                }
            }
            .padding(VYNEXSpacing.md)
        }
        .background(Color.vyBackground.ignoresSafeArea())
        .navigationTitle(VYNEXL10n.t("License & Attribution", vi: "Giấy phép & Ghi nguồn"))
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
