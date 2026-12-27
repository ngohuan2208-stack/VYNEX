//
//  VYNEXAppDetailView.swift
//  VYNEX
//
//  Application details view showing real metadata, measured container sizes,
//  Mach-O architecture & compatibility report, and exclusively functional actions:
//  Launch, Inspect, Manage Data, Backup, Restore, and Remove.
//

import SwiftUI
import UniformTypeIdentifiers

struct VYNEXAppDetailView: View {
    @ObservedObject var app: LCAppModel
    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var runtimeService: VYNEXRuntimeService
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService
    @Environment(\.dismiss) private var dismiss

    @State private var inspectionSummary: VYNEXAppInspectionSummary?
    @State private var compatibilityReport: VYNEXAppCompatibilityReport?
    @State private var isLoadingDetails = true
    @State private var isBusyAction = false

    @State private var showInspectorSheet = false
    @State private var showDataManagerSheet = false
    @State private var showRestorePicker = false
    @State private var backupShareURL: URL?
    @State private var showRemoveConfirmation = false

    @State private var feedbackTitle = ""
    @State private var feedbackMessage = ""
    @State private var showFeedbackAlert = false

    private var currentState: VYNEXRuntimeState {
        runtimeService.state(for: app)
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: VYNEXSpacing.lg) {
                    appHeaderCard
                    actionsCard
                    metadataCard
                    compatibilityCard
                }
                .padding(VYNEXSpacing.md)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.vyBackground.ignoresSafeArea())
            .navigationTitle(VYNEXL10n.t("App Details", vi: "Chi tiết ứng dụng"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.vyPrimary)
                }
            }
            .task {
                await loadDetails()
            }
            .sheet(isPresented: $showInspectorSheet) {
                VYNEXAppInspectorSheet(
                    app: app,
                    summary: inspectionSummary,
                    report: compatibilityReport
                )
            }
            .sheet(isPresented: $showDataManagerSheet) {
                NavigationView {
                    LCAppSettingsView(model: app)
                        .environmentObject(sharedModel)
                        .navigationTitle(VYNEXL10n.t("Container & Data", vi: "Container & Dữ liệu"))
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button("Done") {
                                    showDataManagerSheet = false
                                    Task { await loadDetails() }
                                }
                            }
                        }
                }
            }
            .sheet(isPresented: $showRestorePicker) {
                VYIPADocumentPicker(contentTypes: [.zip]) { url in
                    Task { await performRestore(from: url) }
                }
            }
            .sheet(isPresented: Binding(
                get: { backupShareURL != nil },
                set: { if !$0 { backupShareURL = nil } }
            )) {
                if let backupShareURL {
                    ActivityViewController(activityItems: [backupShareURL])
                }
            }
            .confirmationDialog(
                "Remove \(app.displayName)?",
                isPresented: $showRemoveConfirmation,
                titleVisibility: .visible
            ) {
                Button("Remove App & Keep Data Containers", role: .destructive) {
                    performRemoval(deleteData: false)
                }
                Button("Remove App & Delete All Data", role: .destructive) {
                    performRemoval(deleteData: true)
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(VYNEXL10n.t("Removing the bundle deletes the imported application from VYNEX. You can choose whether to preserve or delete its data containers.", vi: "Gỡ gói sẽ xóa ứng dụng đã nhập khỏi VYNEX. Bạn có thể chọn giữ lại hoặc xóa luôn dữ liệu container của ứng dụng."))
            }
            .alert(feedbackTitle, isPresented: $showFeedbackAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(feedbackMessage)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - Header

    private var appHeaderCard: some View {
        VYCard {
            HStack(spacing: VYNEXSpacing.md) {
                VYAppIconView(image: app.resolvedIcon(), size: 76)
                VStack(alignment: .leading, spacing: 6) {
                    Text(app.displayName)
                        .font(VYNEXFont.title3)
                        .foregroundColor(.vyTextPrimary)
                    Text(app.bundleIdentifier)
                        .font(VYNEXFont.monoCaption)
                        .foregroundColor(.vySecondaryText)
                        .textSelection(.enabled)
                    VStack(alignment: .leading, spacing: 6) {
                        VYStatusBadge(
                            text: currentState.label,
                            systemImage: currentState.symbolName,
                            color: currentState.badgeColor
                        )
                        if let report = compatibilityReport, !report.architectures.isEmpty {
                            VYStatusBadge(
                                text: report.architectures.joined(separator: " / "),
                                color: .vyPrimary
                            )
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - Functional Actions

    private var actionsCard: some View {
        let primaryMode = runtimeService.defaultLaunchMode
        let alternateMode: VYNEXLaunchMode = (primaryMode == .standalone) ? .window : .standalone
        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Actions", vi: "Hành động"))
            VYCard {
                VStack(spacing: VYNEXSpacing.sm) {
                    VYPrimaryButton(
                        title: currentState == .launching
                            ? VYNEXL10n.t("Launching…", vi: "Đang mở…")
                            : (primaryMode == .standalone
                                ? VYNEXL10n.t("Open Full-Screen", vi: "Mở toàn màn hình")
                                : VYNEXL10n.t("Open in Window", vi: "Mở cửa sổ đa nhiệm")),
                        systemImage: primaryMode == .standalone ? "play.fill" : "macwindow.on.rectangle",
                        isLoading: currentState == .launching || app.isSigningInProgress
                    ) {
                        launchWithFeedback(mode: primaryMode)
                    }
                    .disabled(isBusyAction || currentState == .launching)

                    VYOutlineButton(
                        title: alternateMode == .window
                            ? VYNEXL10n.t("Open in Multitask Window", vi: "Mở dạng cửa sổ đa nhiệm")
                            : VYNEXL10n.t("Open Full-Screen (Classic)", vi: "Mở toàn màn hình (Kiểu gốc)"),
                        systemImage: alternateMode.symbolName
                    ) {
                        launchWithFeedback(mode: alternateMode)
                    }
                    .disabled(isBusyAction || currentState == .launching)

                    HStack(spacing: VYNEXSpacing.sm) {
                        VYOutlineButton(title: VYNEXL10n.t("Inspect", vi: "Kiểm tra"), systemImage: "doc.text.magnifyingglass") {
                            showInspectorSheet = true
                        }
                        VYOutlineButton(title: VYNEXL10n.t("Data", vi: "Dữ liệu"), systemImage: "externaldrive.badge.gearshape") {
                            showDataManagerSheet = true
                        }
                    }

                    HStack(spacing: VYNEXSpacing.sm) {
                        VYOutlineButton(title: VYNEXL10n.t("Backup", vi: "Sao lưu"), systemImage: "archivebox") {
                            Task { await performBackup() }
                        }
                        .disabled(isBusyAction)

                        VYOutlineButton(title: VYNEXL10n.t("Restore", vi: "Khôi phục"), systemImage: "arrow.counterclockwise") {
                            showRestorePicker = true
                        }
                        .disabled(isBusyAction)
                    }

                    VYOutlineButton(title: VYNEXL10n.t("Remove", vi: "Gỡ ứng dụng"), systemImage: "trash", tint: .vyDanger) {
                        showRemoveConfirmation = true
                    }
                    .disabled(isBusyAction)
                }
            }
        }
    }

    private func launchWithFeedback(mode: VYNEXLaunchMode) {
        Task {
            await runtimeService.launch(app: app, mode: mode)
            if case .failed(let msg) = runtimeService.state(for: app) {
                presentFeedback(title: VYNEXL10n.t("Launch Failed", vi: "Không thể mở ứng dụng"), message: msg)
            } else if case .unsupported(let msg) = runtimeService.state(for: app) {
                presentFeedback(title: VYNEXL10n.t("Unsupported", vi: "Không hỗ trợ"), message: msg)
            }
        }
    }

    // MARK: - Metadata

    private var metadataCard: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Application Metadata", vi: "Thông tin ứng dụng"))
            VYCard {
                VStack(spacing: 2) {
                    VYInfoRow(title: "Name", value: app.displayName)
                    VYInfoRow(title: "Bundle ID", value: app.bundleIdentifier, isMonospaced: true)
                    VYInfoRow(title: "Version", value: app.version)
                    VYInfoRow(title: "Build Number", value: app.buildNumber)
                    VYInfoRow(
                        title: "Architecture",
                        value: isLoadingDetails ? "Inspecting…" : (compatibilityReport?.architectures.joined(separator: ", ").nilIfEmpty ?? "Unavailable"),
                        isMonospaced: true
                    )
                    VYInfoRow(
                        title: "Import Date",
                        value: app.appInfo.installationDate?.formatted(date: .abbreviated, time: .shortened) ?? "Unavailable"
                    )
                    VYInfoRow(
                        title: "Bundle Size",
                        value: isLoadingDetails ? "Calculating…" : VYNEXStorageCalculator.formatBytes(inspectionSummary?.bundleSizeBytes)
                    )
                    VYInfoRow(
                        title: "Container Size",
                        value: isLoadingDetails ? "Calculating…" : VYNEXStorageCalculator.formatBytes(inspectionSummary?.containersSizeBytes)
                    )
                    VYInfoRow(
                        title: "Runtime Compatibility",
                        value: compatibilityReport?.status.label ?? currentState.label
                    )
                    VYInfoRow(
                        title: "Last Launch",
                        value: app.appInfo.lastLaunched?.formatted(date: .abbreviated, time: .shortened) ?? "Never"
                    )
                }
            }
        }
    }

    // MARK: - Compatibility Notes

    private var compatibilityCard: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Compatibility Assessment", vi: "Đánh giá tương thích"))
            VYCard {
                if let report = compatibilityReport {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        VYInfoRow(title: "FairPlay Encrypted", value: report.isEncrypted ? "Yes" : "No")
                        VYInfoRow(title: "Code Signed", value: report.isCodeSigned ? "Yes" : "No / Unsigned")
                        VYInfoRow(title: "App Extensions", value: "\(report.extensionCount)")
                        Divider().background(Color.vyBorder)
                        ForEach(report.notes, id: \.self) { note in
                            HStack(alignment: .top, spacing: 6) {
                                Image(systemName: "info.circle")
                                    .foregroundColor(.vyPrimary)
                                    .font(.system(size: 13))
                                Text(note)
                                    .font(VYNEXFont.caption)
                                    .foregroundColor(.vySecondaryText)
                            }
                        }
                    }
                } else {
                    HStack(spacing: VYNEXSpacing.sm) {
                        ProgressView()
                        Text(VYNEXL10n.t("Inspecting Mach-O headers and bundle capabilities…", vi: "Đang kiểm tra Mach-O và quyền của gói ứng dụng…"))
                            .font(VYNEXFont.footnote)
                            .foregroundColor(.vySecondaryText)
                    }
                }
            }
        }
    }

    // MARK: - Operations

    private func loadDetails() async {
        isLoadingDetails = true
        let appInfo = app.appInfo
        async let summaryTask = VYNEXContainerManager.inspectAppStorageAndMetadata(app: app)
        async let reportTask = Task.detached(priority: .utility) {
            VYNEXRuntimeService.inspectCompatibility(for: appInfo)
        }.value

        let (summary, report) = await (summaryTask, reportTask)
        self.inspectionSummary = summary
        self.compatibilityReport = report
        self.isLoadingDetails = false
    }

    private func performBackup() async {
        isBusyAction = true
        defer { isBusyAction = false }
        do {
            let zipURL = try await VYNEXContainerManager.createContainerBackup(for: app)
            runtimeService.recordActivity(
                kind: .backup,
                title: "Backed up \(app.displayName)",
                detail: zipURL.lastPathComponent
            )
            backupShareURL = zipURL
        } catch {
            presentFeedback(title: "Backup Failed", message: error.localizedDescription)
        }
    }

    private func performRestore(from url: URL) async {
        isBusyAction = true
        defer { isBusyAction = false }
        do {
            try await VYNEXContainerManager.restoreContainerBackup(from: url, for: app)
            runtimeService.recordActivity(
                kind: .restored,
                title: "Restored \(app.displayName)",
                detail: url.lastPathComponent
            )
            await loadDetails()
            deviceService.refreshAll()
            presentFeedback(title: "Restore Complete", message: "Container data was restored from \(url.lastPathComponent).")
        } catch {
            presentFeedback(title: "Restore Failed", message: error.localizedDescription)
        }
    }

    private func performRemoval(deleteData: Bool) {
        do {
            try VYNEXContainerManager.removeApplication(
                app: app,
                deleteDataContainers: deleteData,
                sharedModel: sharedModel
            )
            deviceService.refreshAll()
            dismiss()
        } catch {
            presentFeedback(title: "Remove Failed", message: error.localizedDescription)
        }
    }

    private func presentFeedback(title: String, message: String) {
        feedbackTitle = title
        feedbackMessage = message
        showFeedbackAlert = true
    }
}

// MARK: - Bundle Inspector Sheet

private struct VYNEXAppInspectorSheet: View {
    let app: LCAppModel
    let summary: VYNEXAppInspectionSummary?
    let report: VYNEXAppCompatibilityReport?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: VYNEXSpacing.md) {
                    VYCard {
                        VStack(spacing: 2) {
                            VYInfoRow(title: "Bundle Folder", value: app.appInfo.relativeBundlePath ?? "Unavailable", isMonospaced: true)
                            VYInfoRow(title: "Executable", value: summary?.executableName ?? "Unavailable", isMonospaced: true)
                            VYInfoRow(title: "Minimum iOS", value: summary?.minimumOSVersion ?? app.minimumOSVersion)
                            VYInfoRow(title: "Frameworks", value: "\(summary?.frameworkCount ?? 0)")
                            VYInfoRow(title: "PlugIns (.appex)", value: "\(summary?.pluginCount ?? 0)")
                            VYInfoRow(title: "URL Schemes", value: (summary?.urlSchemes.isEmpty ?? true) ? "None" : summary!.urlSchemes.joined(separator: ", "), isMonospaced: true)
                        }
                    }

                    VYSectionHeader(title: VYNEXL10n.t("Executable Entitlements", vi: "Entitlements của tệp thực thi"))
                    VYCard {
                        if let xml = summary?.entitlementsPreview, !xml.isEmpty {
                            Text(xml)
                                .font(VYNEXFont.monoCaption)
                                .foregroundColor(.vyTextPrimary)
                                .textSelection(.enabled)
                        } else {
                            Text(VYNEXL10n.t("No embedded entitlements XML detected on the executable.", vi: "Không phát hiện XML entitlements nhúng trong tệp thực thi."))
                                .font(VYNEXFont.footnote)
                                .foregroundColor(.vySecondaryText)
                        }
                    }
                }
                .padding(VYNEXSpacing.md)
            }
            .background(Color.vyBackground.ignoresSafeArea())
            .navigationTitle(VYNEXL10n.t("Bundle Inspector", vi: "Kiểm tra Bundle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(.vyPrimary)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
