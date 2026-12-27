//
//  VYNEXDeviceView.swift
//  VYNEX
//
//  Device Information Center:
//  - Lightweight interactive iPhone/iPad vector illustration (honestly labeled illustrative)
//  - Real device identity (public utsname / sysctl / UIDevice / UIScreen APIs)
//  - Real asynchronous filesystem storage dashboard
//  - Real physical RAM vs VYNEX process memory & GCD memory pressure monitor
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

                    deviceIdentitySection
                    storageDashboardSection
                    memoryDashboardSection
                    systemDashboardSection

                    Text("This project is inspired by and built on the core source of LiveContainer.")
                        .font(VYNEXFont.caption2)
                        .foregroundColor(.vySecondaryText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    VYPrimaryButton(
                        title: deviceService.isRefreshingStorage ? "Refreshing Telemetry…" : "Refresh Device Telemetry",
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
            .navigationTitle("Device")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        deviceService.refreshAll()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.vyPrimary)
                    }
                    .accessibilityLabel("Refresh device telemetry")
                }
            }
            .onAppear {
                deviceService.refreshIfNeeded()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - Device Information

    private var deviceIdentitySection: some View {
        let info = deviceService.deviceIdentity
        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: "Device Information")
            VYCard {
                VStack(spacing: 2) {
                    VYInfoRow(title: "Device Model", value: info.modelName)
                    VYInfoRow(title: "Hardware Identifier", value: info.hardwareIdentifier, isMonospaced: true)
                    VYInfoRow(title: "iOS Version", value: info.iOSVersion)
                    VYInfoRow(title: "OS Build Number", value: info.osBuildNumber, isMonospaced: true)
                    VYInfoRow(title: "Screen Dimensions", value: "\(info.screenPoints) (\(info.screenPixels))")
                    VYInfoRow(title: "Screen Scale", value: info.screenScale)
                    VYInfoRow(title: "Device Architecture", value: info.architecture, isMonospaced: true)
                    VYInfoRow(title: "VYNEX Version", value: info.appVersion)
                    VYInfoRow(title: "VYNEX Build", value: info.appBuild, isMonospaced: true)
                }
            }
        }
    }

    // MARK: - Storage Dashboard

    private var storageDashboardSection: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(
                title: "Storage Dashboard",
                trailing: deviceService.storageSnapshot?.usagePercentageText ?? "Measuring…"
            )
            VYCard {
                if let storage = deviceService.storageSnapshot {
                    VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                        VYProgressBar(
                            fraction: storage.usageFraction ?? 0,
                            tint: (storage.usageFraction ?? 0) > 0.9 ? .vyDanger : .vyPrimary
                        )
                        VStack(spacing: 2) {
                            VYInfoRow(title: "Total Capacity", value: VYNEXStorageCalculator.formatBytes(storage.totalBytes))
                            VYInfoRow(title: "Used Capacity", value: VYNEXStorageCalculator.formatBytes(storage.usedBytes))
                            VYInfoRow(title: "Available Capacity", value: VYNEXStorageCalculator.formatBytes(storage.availableBytes))
                            VYInfoRow(title: "Usage Percentage", value: storage.usagePercentageText)
                            Divider().background(Color.vyBorder).padding(.vertical, 4)
                            VYInfoRow(title: "VYNEX App Storage", value: VYNEXStorageCalculator.formatBytes(storage.vynexSandboxBytes))
                            VYInfoRow(title: "Imported IPA Bundles", value: VYNEXStorageCalculator.formatBytes(storage.importedAppsBytes))
                            VYInfoRow(title: "Library Storage Estimate", value: VYNEXStorageCalculator.formatBytes(storage.libraryDirectoryBytes))
                        }
                    }
                } else {
                    HStack(spacing: VYNEXSpacing.sm) {
                        ProgressView()
                        Text("Calculating real filesystem storage…")
                            .font(VYNEXFont.footnote)
                            .foregroundColor(.vySecondaryText)
                    }
                }
            }
        }
    }

    // MARK: - Memory Dashboard

    private var memoryDashboardSection: some View {
        let mem = deviceService.memorySnapshot
        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: "Memory Dashboard", trailing: mem.memoryPressureLabel)
            VYCard {
                VStack(alignment: .leading, spacing: 2) {
                    VYProgressBar(
                        fraction: mem.physicalMemoryBytes > 0
                            ? min(1, Double(mem.processFootprintBytes ?? 0) / Double(mem.physicalMemoryBytes)) : 0,
                        tint: .vyPrimary
                    )
                    .padding(.bottom, 6)
                    VYInfoRow(
                        title: "Device Physical RAM",
                        value: VYNEXStorageCalculator.formatMemoryBytes(mem.physicalMemoryBytes)
                    )
                    VYInfoRow(
                        title: "VYNEX Process Footprint",
                        value: VYNEXStorageCalculator.formatMemoryBytes(mem.processFootprintBytes)
                    )
                    VYInfoRow(
                        title: "VYNEX Resident Memory",
                        value: VYNEXStorageCalculator.formatMemoryBytes(mem.processResidentBytes)
                    )
                    VYInfoRow(title: "Memory Pressure", value: mem.memoryPressureLabel)
                    VYInfoRow(title: "Thermal State", value: mem.thermalStateLabel)
                    VYInfoRow(
                        title: "Resource Warnings",
                        value: mem.resourceWarnings.isEmpty ? "None" : "\(mem.resourceWarnings.count) active"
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

                    Text("Note: iOS sandbox restrictions separate total device physical RAM from this process's own memory footprint; system-wide active/free RAM breakdown is not exposed via public APIs.")
                        .font(VYNEXFont.caption2)
                        .foregroundColor(.vySecondaryText)
                        .padding(.top, 6)
                }
            }
        }
    }

    // MARK: - System Dashboard

    private var systemDashboardSection: some View {
        let sys = deviceService.systemSnapshot
        return VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: "System Dashboard", trailing: sys.diagnosticStatus)
            VYCard {
                VStack(alignment: .leading, spacing: 2) {
                    VYInfoRow(title: "Operating System", value: sys.operatingSystem)
                    VYInfoRow(title: "System Version", value: sys.systemVersion)
                    VYInfoRow(title: "Build Number", value: sys.buildNumber, isMonospaced: true)
                    VYInfoRow(title: "Runtime Mode", value: sys.runtimeMode)
                    VYInfoRow(title: "JIT Availability", value: sys.jitAvailability)
                    VYInfoRow(
                        title: "Last Refresh",
                        value: sys.lastRefresh.formatted(date: .abbreviated, time: .standard)
                    )
                    VYInfoRow(title: "Diagnostic Status", value: sys.diagnosticStatus)
                }
            }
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
                // Dedicated bounded stage prevents 3D perspective from overlapping text below
                ZStack {
                    ZStack {
                        // Subtle side hardware buttons (illustrative)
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

                        // Metallic chassis frame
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
                            .shadow(color: Color.vyPrimary.opacity(0.16), radius: 14, y: 6)

                        if showBack {
                            backPanel
                        } else {
                            // Screen glass area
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
                        .degrees(showBack ? 0 : 180),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.55
                    )
                    .rotation3DEffect(
                        .degrees(isAngled ? 12 : 0),
                        axis: (x: 0.15, y: 1, z: 0),
                        perspective: 0.6
                    )
                    .animation(.spring(response: 0.55, dampingFraction: 0.78), value: showBack)
                    .animation(.spring(response: 0.45, dampingFraction: 0.82), value: isAngled)
                }
                .frame(maxWidth: .infinity)
                .frame(height: frameHeight + 26)
                .contentShape(Rectangle())
                .onTapGesture {
                    isAngled.toggle()
                }

                VStack(spacing: 6) {
                    Text(identity.modelName)
                        .font(VYNEXFont.headline)
                        .foregroundColor(.vyTextPrimary)
                        .multilineTextAlignment(.center)
                    Text("\(identity.hardwareIdentifier) • iOS \(identity.iOSVersion) (\(identity.osBuildNumber))")
                        .font(VYNEXFont.monoCaption)
                        .foregroundColor(.vySecondaryText)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 16) {
                        Button {
                            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                                showBack.toggle()
                            }
                        } label: {
                            Label(showBack ? "Show Front" : "Show Back", systemImage: "iphone.gen3")
                                .font(VYNEXFont.caption.weight(.semibold))
                                .foregroundColor(.vyPrimary)
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                                isAngled.toggle()
                            }
                        } label: {
                            Label(isAngled ? "Reset Angle" : "3D Tilt", systemImage: "rotate.3d")
                                .font(VYNEXFont.caption.weight(.semibold))
                                .foregroundColor(.vyPrimary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 2)
                    Text("Illustrative device model (not an Apple CAD asset).")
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

    private var isProModel: Bool {
        identity.modelName.contains("Pro")
    }

    private var backColor: Color {
        if isProModel { return Color(red: 0.55, green: 0.53, blue: 0.50) }
        return Color(red: 0.30, green: 0.36, blue: 0.48)
    }

    private func lens(_ d: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color(red: 0.06, green: 0.06, blue: 0.08))
                .frame(width: d, height: d)
                .overlay(
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.45), Color.white.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                )
            Circle()
                .fill(Color.black)
                .frame(width: d * 0.68, height: d * 0.68)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.vyPrimary.opacity(0.42), Color(red: 0.05, green: 0.1, blue: 0.25).opacity(0.8), .black],
                        center: .topLeading,
                        startRadius: 1,
                        endRadius: d * 0.35
                    )
                )
                .frame(width: d * 0.46, height: d * 0.46)
            Circle()
                .fill(Color.white.opacity(0.55))
                .frame(width: d * 0.13, height: d * 0.13)
                .offset(x: -d * 0.1, y: -d * 0.1)
        }
    }

    private var cameraFlashAndMic: some View {
        VStack(spacing: 5) {
            Circle()
                .fill(Color(red: 1.0, green: 0.94, blue: 0.78))
                .frame(width: 9, height: 9)
                .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 0.75))
            if isProModel {
                Circle()
                    .fill(Color.black.opacity(0.85))
                    .frame(width: 9, height: 9)
                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 0.75))
            } else {
                Circle()
                    .fill(Color.black.opacity(0.75))
                    .frame(width: 3.5, height: 3.5)
            }
        }
    }

    /// Back of the device (illustrative), shown for the current device only.
    private var backPanel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: innerCorner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [backColor.opacity(0.95), backColor.opacity(0.68), backColor.opacity(0.82)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: frameWidth - 8, height: frameHeight - 8)
                .overlay(
                    RoundedRectangle(cornerRadius: innerCorner, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.28), Color.clear, Color.white.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            // Subtle glass sheen diagonal highlight
            RoundedRectangle(cornerRadius: innerCorner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.12), Color.clear, Color.clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )
                .frame(width: frameWidth - 8, height: frameHeight - 8)

            VStack {
                HStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(backColor.opacity(0.85))
                        .frame(
                            width: lensCount == 3 ? 68 : (lensCount == 2 ? 60 : 44),
                            height: lensCount == 3 ? 68 : (lensCount == 2 ? 60 : 38)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(Color.black.opacity(0.22))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(Color.white.opacity(0.22), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.35), radius: 5, x: 0, y: 2)
                        .overlay(
                            Group {
                                if lensCount == 3 {
                                    HStack(spacing: 4) {
                                        VStack(spacing: 6) {
                                            lens(25)
                                            lens(25)
                                        }
                                        VStack(spacing: 6) {
                                            cameraFlashAndMic
                                            lens(25)
                                        }
                                    }
                                } else if lensCount == 2 {
                                    HStack(spacing: 6) {
                                        VStack(spacing: 5) {
                                            lens(23)
                                            lens(23)
                                        }
                                        cameraFlashAndMic
                                    }
                                } else {
                                    HStack(spacing: 6) {
                                        lens(22)
                                        cameraFlashAndMic
                                    }
                                }
                            }
                        )
                    Spacer()
                }
                .padding(.leading, 12)
                .padding(.top, 12)
                Spacer()
                Image(systemName: "apple.logo")
                    .font(.system(size: 28))
                    .foregroundColor(.white.opacity(0.82))
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                Spacer()
                Text(identity.modelName)
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.68))
                    .padding(.bottom, 10)
            }
            .frame(width: frameWidth - 8, height: frameHeight - 8)
        }
    }

    @ViewBuilder
    private var screenContent: some View {
        VStack(spacing: 0) {
            // Top bezel cutout cleanly contained inside screen bounds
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
                    VStack(spacing: 4) {
                        VYProgressBar(fraction: fraction, tint: .vyPrimary)
                            .frame(width: frameWidth - 44)
                        Text("\(Int(fraction * 100))% Storage")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(Color(red: 0x92 / 255.0, green: 0x99 / 255.0, blue: 0xA8 / 255.0))
                            .lineLimit(1)
                    }
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 8)

            Spacer(minLength: 8)

            Capsule()
                .fill(Color.white.opacity(0.35))
                .frame(width: 44, height: 3.5)
                .padding(.bottom, 7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
