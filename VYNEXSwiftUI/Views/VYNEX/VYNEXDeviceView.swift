//
//  VYNEXDeviceView.swift
//  VYNEX
//
//  Device Information Center:
//  - Interactive iPhone/iPad vector visualization (honestly labeled illustrative)
//  - Quick telemetry strip (Storage, RAM, Diagnostics)
//  - Real device identity (public utsname / sysctl / UIDevice / UIWindowScene APIs)
//  - Real asynchronous filesystem storage dashboard with Donut/Pie chart
//  - Real physical RAM vs VYNEX process memory & GCD memory pressure monitor with Donut/Pie chart
//  - Real OS, runtime mode, JIT availability, and diagnostic dashboard
//

import SwiftUI

struct VYNEXDeviceView: View {
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: VYNEXSpacing.lg) {
                    VYDeviceVisualizationCard(
                        identity: deviceService.deviceIdentity,
                        storage: deviceService.storageSnapshot
                    )

                    quickSummaryStrip
                    storageDashboardSection
                    memoryDashboardSection
                    deviceIdentitySection
                    systemDashboardSection

                    VYPrimaryButton(
                        title: deviceService.isRefreshingStorage
                            ? VYNEXL10n.t("Refreshing Telemetry…", vi: "Đang làm mới thông số…")
                            : VYNEXL10n.t("Refresh Device Telemetry", vi: "Làm mới thông số thiết bị"),
                        systemImage: "arrow.clockwise",
                        isLoading: deviceService.isRefreshingStorage
                    ) {
                        deviceService.refreshAll()
                    }
                }
                .padding(VYNEXSpacing.md)
                .frame(maxWidth: 860)
                .frame(maxWidth: .infinity)
            }
            .background(Color.vyBackground.ignoresSafeArea())
            .navigationTitle(VYNEXL10n.t("Device", vi: "Thiết bị"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        deviceService.refreshAll()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.vyPrimary)
                    }
                    .accessibilityLabel(VYNEXL10n.t("Refresh device telemetry", vi: "Làm mới thông số thiết bị"))
                }
            }
            .onAppear {
                deviceService.refreshIfNeeded()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - Quick Telemetry Strip

    private var quickSummaryStrip: some View {
        let storageText = deviceService.storageSnapshot?.usagePercentageText ?? "—"
        let ramText = VYNEXStorageCalculator.formatMemoryBytes(deviceService.memorySnapshot.physicalMemoryBytes)
        let pressure = deviceService.memorySnapshot.memoryPressureLabel
        let pressureColor: Color = pressure == "Critical" ? .vyDanger : (pressure == "Warning" ? .vyWarning : .vySuccess)

        return HStack(spacing: VYNEXSpacing.sm) {
            VYStatCard(
                title: VYNEXL10n.t("Storage", vi: "Bộ nhớ"),
                value: storageText,
                icon: "internaldrive.fill",
                accent: (deviceService.storageSnapshot?.usageFraction ?? 0) > 0.9 ? .vyDanger : .vyPrimary
            )
            VYStatCard(
                title: VYNEXL10n.t("RAM", vi: "RAM"),
                value: ramText,
                icon: "memorychip.fill",
                accent: .vyPrimary
            )
            VYStatCard(
                title: VYNEXL10n.t("Pressure", vi: "Áp lực"),
                value: localizedPressure(pressure),
                icon: "waveform.path.ecg",
                accent: pressureColor
            )
        }
    }

    // MARK: - Storage Dashboard (with Donut / Pie Chart)

    private var storageDashboardSection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: VYNEXL10n.t("Storage Overview", vi: "Tổng quan dung lượng"),
                trailing: deviceService.storageSnapshot?.usagePercentageText ?? VYNEXL10n.t("Measuring…", vi: "Đang đo…")
            )
            VYCard {
                if let storage = deviceService.storageSnapshot {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.md) {
                        VYDonutChart(
                            segments: storageChartSegments(for: storage),
                            centerTitle: storage.usagePercentageText,
                            centerSubtitle: VYNEXL10n.t("Used", vi: "Đã dùng")
                        )

                        Divider().background(Color.vyBorder)

                        VStack(spacing: 2) {
                            VYInfoRow(title: VYNEXL10n.t("Total Capacity", vi: "Tổng dung lượng"), value: VYNEXStorageCalculator.formatBytes(storage.totalBytes))
                            VYInfoRow(title: VYNEXL10n.t("Used Capacity", vi: "Đã sử dụng"), value: VYNEXStorageCalculator.formatBytes(storage.usedBytes))
                            VYInfoRow(title: VYNEXL10n.t("Available Capacity", vi: "Còn trống"), value: VYNEXStorageCalculator.formatBytes(storage.availableBytes))
                            Divider().background(Color.vyBorder).padding(.vertical, 4)
                            VYInfoRow(title: VYNEXL10n.t("VYNEX Sandbox", vi: "Dữ liệu VYNEX"), value: VYNEXStorageCalculator.formatBytes(storage.vynexSandboxBytes))
                            VYInfoRow(title: VYNEXL10n.t("Imported IPA Bundles", vi: "Ứng dụng IPA đã nhập"), value: VYNEXStorageCalculator.formatBytes(storage.importedAppsBytes))
                            VYInfoRow(title: VYNEXL10n.t("Library Directory", vi: "Thư mục Library"), value: VYNEXStorageCalculator.formatBytes(storage.libraryDirectoryBytes))
                        }
                    }
                } else {
                    HStack(spacing: VYNEXSpacing.sm) {
                        ProgressView()
                        Text(VYNEXL10n.t("Calculating real filesystem storage…", vi: "Đang tính toán dung lượng thực tế…"))
                            .font(VYNEXFont.footnote)
                            .foregroundColor(.vySecondaryText)
                    }
                }
            }
        }
    }

    private func storageChartSegments(for storage: VYNEXStorageSnapshot) -> [VYDonutSegment] {
        let systemOther = Double(storage.systemAndOtherUsedBytes)
        let ipaBytes = Double(storage.importedAppsBytes)
        let vynexOther = Double(storage.vynexOtherBytes)
        let freeBytes = Double(storage.availableBytes ?? 0)

        return [
            VYDonutSegment(
                label: VYNEXL10n.t("System & Other", vi: "Hệ thống & Khác"),
                value: systemOther,
                formattedValue: VYNEXStorageCalculator.formatBytes(storage.systemAndOtherUsedBytes),
                color: .vyPrimary
            ),
            VYDonutSegment(
                label: VYNEXL10n.t("VYNEX Apps (IPA)", vi: "Ứng dụng VYNEX"),
                value: ipaBytes,
                formattedValue: VYNEXStorageCalculator.formatBytes(storage.importedAppsBytes),
                color: .vyWarning
            ),
            VYDonutSegment(
                label: VYNEXL10n.t("VYNEX Data", vi: "Dữ liệu VYNEX"),
                value: vynexOther,
                formattedValue: VYNEXStorageCalculator.formatBytes(storage.vynexOtherBytes),
                color: Color(red: 0.62, green: 0.45, blue: 0.98)
            ),
            VYDonutSegment(
                label: VYNEXL10n.t("Available", vi: "Còn trống"),
                value: freeBytes,
                formattedValue: VYNEXStorageCalculator.formatBytes(storage.availableBytes),
                color: .vySuccess
            )
        ]
    }

    // MARK: - Memory Dashboard (with Donut / Pie Chart)

    private var memoryDashboardSection: some View {
        let mem = deviceService.memorySnapshot
        let footprint = mem.processFootprintBytes ?? 0
        let remaining = mem.physicalMemoryBytes > footprint ? (mem.physicalMemoryBytes - footprint) : 0
        let footprintPct = mem.physicalMemoryBytes > 0
            ? String(format: "%.1f%%", (Double(footprint) / Double(mem.physicalMemoryBytes)) * 100.0)
            : "—"

        let segments: [VYDonutSegment] = [
            VYDonutSegment(
                label: VYNEXL10n.t("VYNEX Process", vi: "Tiến trình VYNEX"),
                value: Double(max(footprint, 1)),
                formattedValue: VYNEXStorageCalculator.formatMemoryBytes(mem.processFootprintBytes),
                color: .vyPrimary
            ),
            VYDonutSegment(
                label: VYNEXL10n.t("Other Physical RAM", vi: "RAM vật lý còn lại"),
                value: Double(remaining),
                formattedValue: VYNEXStorageCalculator.formatMemoryBytes(remaining),
                color: .vySuccess.opacity(0.75)
            )
        ]

        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: VYNEXL10n.t("Memory & Thermal", vi: "Bộ nhớ RAM & Nhiệt độ"),
                trailing: localizedPressure(mem.memoryPressureLabel)
            )
            VYCard {
                VStack(alignment: .leading, spacing: VYNEXSpacing.md) {
                    VYDonutChart(
                        segments: segments,
                        centerTitle: footprintPct,
                        centerSubtitle: "VYNEX"
                    )

                    Divider().background(Color.vyBorder)

                    VStack(alignment: .leading, spacing: 2) {
                        VYInfoRow(
                            title: VYNEXL10n.t("Device Physical RAM", vi: "Tổng RAM vật lý"),
                            value: VYNEXStorageCalculator.formatMemoryBytes(mem.physicalMemoryBytes)
                        )
                        VYInfoRow(
                            title: VYNEXL10n.t("VYNEX Process Footprint", vi: "Bộ nhớ tiến trình VYNEX"),
                            value: VYNEXStorageCalculator.formatMemoryBytes(mem.processFootprintBytes)
                        )
                        VYInfoRow(
                            title: VYNEXL10n.t("VYNEX Resident Memory", vi: "RAM thường trú VYNEX"),
                            value: VYNEXStorageCalculator.formatMemoryBytes(mem.processResidentBytes)
                        )
                        VYInfoRow(title: VYNEXL10n.t("Memory Pressure", vi: "Áp lực bộ nhớ"), value: localizedPressure(mem.memoryPressureLabel))
                        VYInfoRow(title: VYNEXL10n.t("Thermal State", vi: "Trạng thái nhiệt"), value: localizedThermal(mem.thermalStateLabel))
                        VYInfoRow(
                            title: VYNEXL10n.t("Resource Warnings", vi: "Cảnh báo tài nguyên"),
                            value: mem.resourceWarnings.isEmpty
                                ? VYNEXL10n.t("None", vi: "Không có")
                                : VYNEXL10n.t("\(mem.resourceWarnings.count) active", vi: "\(mem.resourceWarnings.count) cảnh báo")
                        )

                        if !mem.resourceWarnings.isEmpty {
                            Divider().background(Color.vyBorder).padding(.vertical, 4)
                            ForEach(mem.resourceWarnings, id: \.self) { warning in
                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.vyWarning)
                                        .font(.system(size: 13))
                                    Text(warning)
                                        .font(VYNEXFont.caption)
                                        .foregroundColor(.vyWarning)
                                }
                            }
                        }

                        Text(VYNEXL10n.t(
                            "Note: iOS sandbox separates total physical RAM from this process's footprint; system-wide active/free RAM breakdown is not exposed via public APIs.",
                            vi: "Lưu ý: Sandbox của iOS chỉ cho phép đọc tổng RAM vật lý và mức sử dụng của tiến trình VYNEX; RAM chi tiết toàn hệ thống không mở qua public API."
                        ))
                        .font(VYNEXFont.caption2)
                        .foregroundColor(.vySecondaryText)
                        .padding(.top, 6)
                    }
                }
            }
        }
    }

    // MARK: - Device Information

    private var deviceIdentitySection: some View {
        let info = deviceService.deviceIdentity
        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Device Information", vi: "Thông tin thiết bị"))
            VYCard {
                VStack(spacing: 2) {
                    VYInfoRow(title: VYNEXL10n.t("Device Model", vi: "Mẫu thiết bị"), value: info.modelName)
                    VYInfoRow(title: VYNEXL10n.t("Hardware Identifier", vi: "Mã phần cứng"), value: info.hardwareIdentifier, isMonospaced: true)
                    VYInfoRow(title: VYNEXL10n.t("iOS Version", vi: "Phiên bản iOS"), value: info.iOSVersion)
                    VYInfoRow(title: VYNEXL10n.t("OS Build Number", vi: "Mã bản dựng OS"), value: info.osBuildNumber, isMonospaced: true)
                    VYInfoRow(title: VYNEXL10n.t("Screen Dimensions", vi: "Kích thước màn hình"), value: "\(info.screenPoints) (\(info.screenPixels))")
                    VYInfoRow(title: VYNEXL10n.t("Screen Scale", vi: "Mật độ điểm ảnh"), value: info.screenScale)
                    VYInfoRow(title: VYNEXL10n.t("Architecture", vi: "Kiến trúc CPU"), value: info.architecture, isMonospaced: true)
                    VYInfoRow(title: VYNEXL10n.t("VYNEX Version", vi: "Phiên bản VYNEX"), value: info.appVersion)
                    VYInfoRow(title: VYNEXL10n.t("VYNEX Build", vi: "Bản dựng VYNEX"), value: info.appBuild, isMonospaced: true)
                }
            }
        }
    }

    // MARK: - System Dashboard

    private var systemDashboardSection: some View {
        let sys = deviceService.systemSnapshot
        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: VYNEXL10n.t("System & Runtime", vi: "Hệ thống & Runtime"),
                trailing: localizedDiagnostic(sys.diagnosticStatus)
            )
            VYCard {
                VStack(alignment: .leading, spacing: 2) {
                    VYInfoRow(title: VYNEXL10n.t("Operating System", vi: "Hệ điều hành"), value: sys.operatingSystem)
                    VYInfoRow(title: VYNEXL10n.t("System Version", vi: "Phiên bản hệ thống"), value: sys.systemVersion)
                    VYInfoRow(title: VYNEXL10n.t("Build Number", vi: "Mã bản dựng"), value: sys.buildNumber, isMonospaced: true)
                    VYInfoRow(title: VYNEXL10n.t("Runtime Mode", vi: "Chế độ Runtime"), value: sys.runtimeMode)
                    VYInfoRow(title: VYNEXL10n.t("JIT Availability", vi: "Trạng thái JIT"), value: sys.jitAvailability)
                    VYInfoRow(
                        title: VYNEXL10n.t("Last Refresh", vi: "Cập nhật gần nhất"),
                        value: sys.lastRefresh.formatted(date: .abbreviated, time: .standard)
                    )
                    VYInfoRow(title: VYNEXL10n.t("Diagnostic Status", vi: "Chẩn đoán"), value: localizedDiagnostic(sys.diagnosticStatus))
                }
            }
        }
    }

    private func localizedPressure(_ label: String) -> String {
        switch label {
        case "Normal": return VYNEXL10n.t("Normal", vi: "Ổn định")
        case "Warning": return VYNEXL10n.t("Warning", vi: "Cao")
        case "Critical": return VYNEXL10n.t("Critical", vi: "Nguy cấp")
        default: return label
        }
    }

    private func localizedThermal(_ label: String) -> String {
        switch label {
        case "Nominal": return VYNEXL10n.t("Nominal", vi: "Mát")
        case "Fair": return VYNEXL10n.t("Fair", vi: "Ấm")
        case "Serious": return VYNEXL10n.t("Serious", vi: "Nóng")
        case "Critical": return VYNEXL10n.t("Critical", vi: "Quá nhiệt")
        default: return label
        }
    }

    private func localizedDiagnostic(_ label: String) -> String {
        switch label {
        case "Healthy": return VYNEXL10n.t("Healthy", vi: "Hoạt động tốt")
        case "Attention Recommended": return VYNEXL10n.t("Attention Recommended", vi: "Cần chú ý")
        case "Simulator Mode": return VYNEXL10n.t("Simulator Mode", vi: "Chế độ Simulator")
        default: return label
        }
    }
}

// MARK: - Lightweight Interactive Device Visualization

private struct VYDeviceVisualizationCard: View {
    let identity: VYNEXDeviceIdentitySnapshot
    let storage: VYNEXStorageSnapshot?

    @State private var isAngled = false
    @State private var showBack = true

    private var frameWidth: CGFloat { identity.isPad ? 184 : 148 }
    private var frameHeight: CGFloat { identity.isPad ? 244 : 292 }
    private var outerCorner: CGFloat { identity.isPad ? 20 : 30 }
    private var innerCorner: CGFloat { identity.isPad ? 14 : 24 }

    var body: some View {
        VYCard {
            VStack(spacing: VYNEXSpacing.md) {
                ZStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.vySecondaryText.opacity(0.45))
                            .frame(width: 3, height: 34)
                            .offset(x: frameWidth / 2 + 1.5, y: -24)

                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.vySecondaryText.opacity(0.45))
                            .frame(width: 3, height: 22)
                            .offset(x: -(frameWidth / 2 + 1.5), y: -38)

                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.vySecondaryText.opacity(0.45))
                            .frame(width: 3, height: 22)
                            .offset(x: -(frameWidth / 2 + 1.5), y: -8)

                        RoundedRectangle(cornerRadius: outerCorner, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.16, green: 0.19, blue: 0.25),
                                        Color(red: 0.08, green: 0.09, blue: 0.12)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: frameWidth, height: frameHeight)
                            .overlay(
                                RoundedRectangle(cornerRadius: outerCorner, style: .continuous)
                                    .stroke(Color.white.opacity(0.18), lineWidth: 1.5)
                            )
                            .shadow(color: Color.vyPrimary.opacity(0.18), radius: 14, y: 6)

                        if showBack {
                            backPanel
                        } else {
                            RoundedRectangle(cornerRadius: innerCorner, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0x11 / 255.0, green: 0x13 / 255.0, blue: 0x18 / 255.0),
                                            Color(red: 0x19 / 255.0, green: 0x1D / 255.0, blue: 0x26 / 255.0)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: frameWidth - 12, height: frameHeight - 12)
                                .overlay(screenContent)
                                .clipShape(RoundedRectangle(cornerRadius: innerCorner, style: .continuous))
                        }
                    }
                    .compositingGroup()
                    .rotation3DEffect(
                        .degrees(isAngled ? 10 : 0),
                        axis: (x: 0.15, y: 1, z: 0),
                        perspective: 0.6
                    )
                    .animation(.spring(response: 0.45, dampingFraction: 0.82), value: isAngled)
                }
                .frame(maxWidth: .infinity)
                .frame(height: frameHeight + 22)
                .contentShape(Rectangle())
                .onTapGesture {
                    isAngled.toggle()
                }

                VStack(spacing: 8) {
                    Text(identity.modelName)
                        .font(VYNEXFont.title3)
                        .foregroundColor(.vyTextPrimary)
                        .multilineTextAlignment(.center)
                    Text("\(identity.hardwareIdentifier) • iOS \(identity.iOSVersion) (\(identity.osBuildNumber))")
                        .font(VYNEXFont.monoCaption)
                        .foregroundColor(.vySecondaryText)
                        .multilineTextAlignment(.center)

                    HStack(spacing: VYNEXSpacing.sm) {
                        VYOutlineButton(
                            title: showBack
                                ? VYNEXL10n.t("Show Front", vi: "Mặt trước")
                                : VYNEXL10n.t("Show Back", vi: "Mặt sau"),
                            systemImage: "iphone.gen3"
                        ) {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                showBack.toggle()
                            }
                        }
                        VYOutlineButton(
                            title: isAngled
                                ? VYNEXL10n.t("Reset Angle", vi: "Góc thẳng")
                                : VYNEXL10n.t("3D Angle", vi: "Góc 3D"),
                            systemImage: "rotate.3d"
                        ) {
                            isAngled.toggle()
                        }
                    }
                    .padding(.top, 2)

                    Text(VYNEXL10n.t(
                        "Illustrative device model (not an Apple CAD asset).",
                        vi: "Mô hình thiết bị minh họa (không phải tệp CAD của Apple)."
                    ))
                    .font(VYNEXFont.caption2)
                    .foregroundColor(.vySecondaryText)
                    .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, VYNEXSpacing.xs)
        }
    }

    private var lensCount: Int {
        let name = identity.modelName
        if name.contains("Pro") { return 3 }
        let id = identity.hardwareIdentifier
        if id.hasPrefix("iPhone"),
           let major = Int(id.dropFirst(6).prefix(while: { $0.isNumber })) {
            return major >= 12 ? 2 : 1
        }
        return 1
    }

    private var backColor: Color {
        let n = identity.modelName
        if n.contains("Pro") { return Color(red: 0.55, green: 0.53, blue: 0.50) }
        return Color(red: 0.30, green: 0.36, blue: 0.48)
    }

    private func lens(_ d: CGFloat) -> some View {
        Circle().fill(Color.black)
            .frame(width: d, height: d)
            .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 2))
            .overlay(Circle().fill(Color.vyPrimary.opacity(0.25)).frame(width: d * 0.4, height: d * 0.4))
    }

    private var backPanel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: innerCorner, style: .continuous)
                .fill(LinearGradient(colors: [backColor.opacity(0.95), backColor.opacity(0.65)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: frameWidth - 8, height: frameHeight - 8)
            VStack {
                HStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.black.opacity(0.28))
                        .frame(width: lensCount == 3 ? 66 : (lensCount == 2 ? 58 : 36),
                               height: lensCount == 3 ? 66 : (lensCount == 2 ? 58 : 36))
                        .overlay(
                            Group {
                                if lensCount == 3 {
                                    VStack(spacing: 4) {
                                        HStack(spacing: 4) { lens(24); lens(24) }
                                        lens(24)
                                    }
                                } else if lensCount == 2 {
                                    VStack(spacing: 4) { lens(24); lens(24) }
                                } else { lens(24) }
                            }
                        )
                    Spacer()
                }
                .padding(.leading, 12).padding(.top, 12)
                Spacer()
                Image(systemName: "apple.logo")
                    .font(.system(size: 26))
                    .foregroundColor(.white.opacity(0.8))
                Spacer()
                Text(identity.modelName)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.bottom, 10)
            }
            .frame(width: frameWidth - 8, height: frameHeight - 8)
        }
    }

    @ViewBuilder
    private var screenContent: some View {
        VStack(spacing: 0) {
            Group {
                switch identity.cutoutStyle {
                case .dynamicIsland:
                    Capsule()
                        .fill(Color.black)
                        .frame(width: 42, height: 12)
                        .padding(.top, 9)
                case .notch:
                    Capsule()
                        .fill(Color.black)
                        .frame(width: 58, height: 13)
                        .padding(.top, 5)
                case .classic:
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 5, height: 5)
                        .padding(.top, 8)
                }
            }
            .frame(height: 22)

            Spacer(minLength: 8)

            VStack(spacing: 6) {
                Image("VXLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Text("VYNEX")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(identity.architecture)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(Color.vyPrimary)
                    .lineLimit(1)

                if let fraction = storage?.usageFraction {
                    VStack(spacing: 3) {
                        VYProgressBar(fraction: fraction, tint: .vyPrimary)
                            .frame(width: frameWidth - 44)
                        Text(VYNEXL10n.t("\(Int(fraction * 100))% storage", vi: "\(Int(fraction * 100))% bộ nhớ"))
                            .font(.system(size: 9))
                            .foregroundColor(.vySecondaryText)
                            .lineLimit(1)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 12)

            Spacer(minLength: 8)

            Capsule()
                .fill(Color.white.opacity(0.35))
                .frame(width: 46, height: 3.5)
                .padding(.bottom, 8)
        }
    }
}
