//
//  VYNEXHomeView.swift
//  VYNEX
//
//  Executive technical dashboard displaying real application metrics,
//  runtime readiness, measured storage summary, recent activity,
//  and live diagnostic notifications.
//

import SwiftUI

struct VYNEXHomeView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var runtimeService: VYNEXRuntimeService
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var selectedApp: LCAppModel?

    private var gridColumns: [GridItem] {
        let count = horizontalSizeClass == .regular ? 4 : 2
        return Array(repeating: GridItem(.flexible(), spacing: VYNEXSpacing.sm), count: count)
    }

    private var readyAppsCount: Int {
        sharedModel.apps.filter { app in
            let state = runtimeService.state(for: app)
            return state == .ready || state == .running || state == .stopped
        }.count
    }

    private var recentlyUsedApps: [LCAppModel] {
        let launched = sharedModel.apps.filter { $0.appInfo.lastLaunched != nil }
            .sorted { ($0.appInfo.lastLaunched ?? .distantPast) > ($1.appInfo.lastLaunched ?? .distantPast) }
        if !launched.isEmpty {
            return Array(launched.prefix(4))
        }
        return Array(sharedModel.apps.sorted {
            ($0.appInfo.installationDate ?? .distantPast) > ($1.appInfo.installationDate ?? .distantPast)
        }.prefix(4))
    }

    private var runtimeShortLabel: String {
        if runtimeService.isSimulator { return "Simulator" }
        if VYNEXRuntimeService.isJITCurrentlyEnabled() { return "JIT Active" }
        return runtimeService.isJITLessConfigured ? "JIT-Less" : "JIT Needed"
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: VYNEXSpacing.lg) {
                    brandHeaderCard
                    metricsGrid
                    storageSummarySection
                    quickActionsSection
                    recentAppsSection
                    recentActivitySection
                    diagnosticsSection
                }
                .padding(VYNEXSpacing.md)
                .frame(maxWidth: 960)
                .frame(maxWidth: .infinity)
            }
            .background(Color.vyBackground.ignoresSafeArea())
            .navigationTitle(VYNEXL10n.t("Home", vi: "Trang chủ"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        deviceService.refreshAll()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.vyPrimary)
                    }
                    .accessibilityLabel("Refresh dashboard")
                }
            }
            .sheet(item: $selectedApp) { app in
                VYNEXAppDetailView(app: app)
                    .environmentObject(sharedModel)
                    .environmentObject(runtimeService)
                    .environmentObject(deviceService)
            }
            .onAppear {
                deviceService.refreshIfNeeded()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - Brand Header

    private var brandHeaderCard: some View {
        VYCard {
            HStack(alignment: .center, spacing: VYNEXSpacing.md) {
                Image("VXLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58, height: 58)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.vyBorder, lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .center, spacing: VYNEXSpacing.sm) {
                        Text("VYNEX")
                            .font(VYNEXFont.title2)
                            .foregroundColor(.vyTextPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        VYStatusBadge(
                            text: runtimeShortLabel,
                            systemImage: runtimeService.isSimulator ? "desktopcomputer" : "bolt.fill",
                            color: runtimeService.isSimulator ? .vyWarning : .vyPrimary
                        )
                    }
                    Text("Run Beyond Limits.")
                        .font(VYNEXFont.subheadline)
                        .foregroundColor(.vySecondaryText)
                        .lineLimit(1)
                    Text(VYNEXL10n.t("iOS Application Virtualization & IPA Runtime", vi: "Ảo hóa ứng dụng iOS & Runtime chạy IPA"))
                        .font(VYNEXFont.caption)
                        .foregroundColor(.vySecondaryText)
                        .lineLimit(2)
                }
                .layoutPriority(1)
            }
        }
    }

    // MARK: - Real Metrics Grid

    private var metricsGrid: some View {
        LazyVGrid(columns: gridColumns, spacing: VYNEXSpacing.sm) {
            VYStatCard(
                title: VYNEXL10n.t("Imported", vi: "Đã cài"),
                value: "\(sharedModel.apps.count)",
                icon: "square.stack.3d.up.fill",
                accent: .vyPrimary
            )
            VYStatCard(
                title: VYNEXL10n.t("Available", vi: "Sẵn sàng"),
                value: "\(readyAppsCount)",
                icon: "checkmark.circle.fill",
                accent: .vySuccess
            )
            VYStatCard(
                title: VYNEXL10n.t("Recent", vi: "Gần đây"),
                value: "\(sharedModel.apps.filter { $0.appInfo.lastLaunched != nil }.count)",
                icon: "clock.fill",
                accent: .vyPrimary
            )
            VYStatCard(
                title: "Runtime",
                value: runtimeShortLabel,
                icon: "cpu.fill",
                accent: runtimeService.isSimulator ? .vyWarning : .vySuccess
            )
        }
    }

    // MARK: - Device Storage Summary

    private var storageSummarySection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: VYNEXL10n.t("Device Storage", vi: "Dung lượng thiết bị"),
                trailing: deviceService.storageSnapshot?.usagePercentageText ?? "Measuring…"
            )
            VYCard {
                if let storage = deviceService.storageSnapshot {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        VYProgressBar(
                            fraction: storage.usageFraction ?? 0,
                            tint: (storage.usageFraction ?? 0) > 0.9 ? .vyDanger : .vyPrimary
                        )
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(VYNEXL10n.t("Available", vi: "Còn trống"))
                                    .font(VYNEXFont.caption)
                                    .foregroundColor(.vySecondaryText)
                                Text(VYNEXStorageCalculator.formatBytes(storage.availableBytes))
                                    .font(VYNEXFont.headline)
                                    .foregroundColor(.vyTextPrimary)
                            }
                            Spacer()
                            VStack(alignment: .center, spacing: 2) {
                                Text(VYNEXL10n.t("VYNEX Data", vi: "Dữ liệu VYNEX"))
                                    .font(VYNEXFont.caption)
                                    .foregroundColor(.vySecondaryText)
                                Text(VYNEXStorageCalculator.formatBytes(storage.vynexSandboxBytes))
                                    .font(VYNEXFont.headline)
                                    .foregroundColor(.vyPrimary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(VYNEXL10n.t("Total", vi: "Tổng cộng"))
                                    .font(VYNEXFont.caption)
                                    .foregroundColor(.vySecondaryText)
                                Text(VYNEXStorageCalculator.formatBytes(storage.totalBytes))
                                    .font(VYNEXFont.headline)
                                    .foregroundColor(.vyTextPrimary)
                            }
                        }
                    }
                } else {
                    HStack(spacing: VYNEXSpacing.sm) {
                        ProgressView()
                        Text(VYNEXL10n.t("Measuring filesystem storage…", vi: "Đang đo dung lượng thực tế…"))
                            .font(VYNEXFont.subheadline)
                            .foregroundColor(.vySecondaryText)
                    }
                }
            }
        }
    }

    // MARK: - Quick Import

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Quick Actions", vi: "Thao tác nhanh"))
            VYCard {
                VStack(spacing: VYNEXSpacing.sm) {
                    VYPrimaryButton(title: VYNEXL10n.t("Import IPA", vi: "Nhập gói IPA"), systemImage: "square.and.arrow.down") {
                        sharedModel.selectedVynexTab = .importTab
                    }
                    HStack(spacing: VYNEXSpacing.sm) {
                        VYOutlineButton(title: VYNEXL10n.t("Open Library", vi: "Mở thư viện"), systemImage: "square.grid.2x2") {
                            sharedModel.selectedVynexTab = .library
                        }
                        VYOutlineButton(title: VYNEXL10n.t("Device Info", vi: "Thiết bị"), systemImage: "iphone") {
                            sharedModel.selectedVynexTab = .device
                        }
                    }
                }
            }
        }
    }

    // MARK: - Recently Used Applications

    private var recentAppsSection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: VYNEXL10n.t("Recent Apps", vi: "Ứng dụng gần đây"),
                trailing: sharedModel.apps.isEmpty ? nil : "\(sharedModel.apps.count) total"
            )
            if recentlyUsedApps.isEmpty {
                VYCard {
                    VStack(spacing: VYNEXSpacing.sm) {
                        Image(systemName: "tray")
                            .font(.system(size: 28))
                            .foregroundColor(.vySecondaryText)
                        Text(VYNEXL10n.t("No imported applications yet", vi: "Chưa có ứng dụng nào được nhập"))
                            .font(VYNEXFont.headline)
                            .foregroundColor(.vyTextPrimary)
                        Text(VYNEXL10n.t("Use the Import tab to validate and install a decrypted .ipa package.", vi: "Vào mục Nhập IPA để kiểm định và cài đặt tệp .ipa đã giải mã."))
                            .font(VYNEXFont.footnote)
                            .foregroundColor(.vySecondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, VYNEXSpacing.sm)
                }
            } else {
                VStack(spacing: VYNEXSpacing.sm) {
                    ForEach(recentlyUsedApps) { app in
                        VYHomeAppRow(
                            app: app,
                            state: runtimeService.state(for: app),
                            onSelect: { selectedApp = app },
                            onLaunch: { mode in
                                Task { await runtimeService.launch(app: app, mode: mode) }
                            }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Recent Activities

    private var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Recent Activity", vi: "Hoạt động gần đây"))
            VYCard {
                if runtimeService.recentActivities.isEmpty {
                    Text(VYNEXL10n.t("No runtime or import events recorded yet.", vi: "Chưa có hoạt động runtime hay nhập IPA nào."))
                        .font(VYNEXFont.footnote)
                        .foregroundColor(.vySecondaryText)
                } else {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        ForEach(runtimeService.recentActivities.prefix(5)) { event in
                            HStack(alignment: .top, spacing: VYNEXSpacing.sm) {
                                Image(systemName: activityIcon(for: event.kind))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(activityColor(for: event.kind))
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.title)
                                        .font(VYNEXFont.subheadline)
                                        .foregroundColor(.vyTextPrimary)
                                    Text(event.detail)
                                        .font(VYNEXFont.caption)
                                        .foregroundColor(.vySecondaryText)
                                        .lineLimit(2)
                                }
                                Spacer()
                                Text(event.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(VYNEXFont.caption2)
                                    .foregroundColor(.vySecondaryText)
                            }
                            if event.id != runtimeService.recentActivities.prefix(5).last?.id {
                                Divider().background(Color.vyBorder)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Diagnostics

    private var diagnosticsSection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: VYNEXL10n.t("Diagnostics", vi: "Chẩn đoán"),
                trailing: deviceService.systemSnapshot.diagnosticStatus
            )
            VYCard {
                VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                    if let err = runtimeService.lastRuntimeError {
                        diagnosticRow(icon: "exclamationmark.triangle.fill", color: .vyDanger, text: err)
                    }
                    if deviceService.systemSnapshot.diagnosticNotes.isEmpty && runtimeService.lastRuntimeError == nil {
                        diagnosticRow(
                            icon: "checkmark.shield.fill",
                            color: .vySuccess,
                            text: "Runtime environment is healthy (\(deviceService.systemSnapshot.runtimeMode))."
                        )
                    } else {
                        ForEach(deviceService.systemSnapshot.diagnosticNotes, id: \.self) { note in
                            diagnosticRow(icon: "info.circle.fill", color: .vyPrimary, text: note)
                        }
                    }
                }
            }
        }
    }

    private func diagnosticRow(icon: String, color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: VYNEXSpacing.sm) {
            Image(systemName: icon)
                .foregroundColor(color)
                .font(.system(size: 15))
            Text(text)
                .font(VYNEXFont.footnote)
                .foregroundColor(.vySecondaryText)
        }
    }

    private func activityIcon(for kind: VYNEXActivityEvent.Kind) -> String {
        switch kind {
        case .imported: return "square.and.arrow.down.fill"
        case .launched: return "play.fill"
        case .backup: return "archivebox.fill"
        case .restored: return "arrow.counterclockwise.circle.fill"
        case .removed: return "trash.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }

    private func activityColor(for kind: VYNEXActivityEvent.Kind) -> Color {
        switch kind {
        case .imported: return .vyPrimary
        case .launched: return .vySuccess
        case .backup, .restored: return .vyPrimary
        case .removed: return .vyWarning
        case .error: return .vyDanger
        }
    }
}

private struct VYHomeAppRow: View {
    @ObservedObject var app: LCAppModel
    let state: VYNEXRuntimeState
    let onSelect: () -> Void
    let onLaunch: (VYNEXLaunchMode?) -> Void

    var body: some View {
        VYCard {
            HStack(spacing: VYNEXSpacing.md) {
                Button(action: onSelect) {
                    HStack(spacing: VYNEXSpacing.md) {
                        VYAppIconView(image: app.resolvedIcon(), size: 48)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.displayName)
                                .font(VYNEXFont.headline)
                                .foregroundColor(.vyTextPrimary)
                                .lineLimit(1)
                            Text("v\(app.version) • \(state.label)")
                                .font(VYNEXFont.caption)
                                .foregroundColor(.vySecondaryText)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    onLaunch(nil)
                } label: {
                    Image(systemName: state == .launching ? "hourglass" : "play.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.vyPrimary)
                        .clipShape(Circle())
                }
                .buttonStyle(VYScaleButtonStyle())
                .disabled(state == .launching)
                .contextMenu {
                    Button {
                        onLaunch(.standalone)
                    } label: {
                        Label(VYNEXL10n.t("Open Full-Screen", vi: "Mở toàn màn hình"), systemImage: "rectangle.inset.filled")
                    }
                    Button {
                        onLaunch(.window)
                    } label: {
                        Label(VYNEXL10n.t("Open in Window", vi: "Mở cửa sổ đa nhiệm"), systemImage: "macwindow.on.rectangle")
                    }
                }
            }
        }
    }
}
