//
//  VYNEXDesignSystem.swift
//  VYNEX
//
//  Coherent native iOS design system for VYNEX.
//  Brand palette (dark appearance exact hex):
//    Background:           #111318
//    Secondary background: #191D26
//    Primary blue:         #536DFE
//    Primary text (dark):  #FFFFFF
//    Secondary text:       #9299A8
//  Supports both Light and Dark appearances cleanly.
//

import SwiftUI
import UIKit

// MARK: - Appearance Mode

// MARK: - In-App Language (Vietnamese & English)

enum VYNEXLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case vi = "vi"
    case en = "en"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return VYNEXL10n.t("System Default", vi: "Theo hệ thống")
        case .vi: return "Tiếng Việt"
        case .en: return "English"
        }
    }
}

enum VYNEXL10n {
    static var isVietnamese: Bool {
        let saved = UserDefaults.standard.string(forKey: "VYNEXLanguage") ?? VYNEXLanguage.system.rawValue
        switch saved {
        case VYNEXLanguage.vi.rawValue: return true
        case VYNEXLanguage.en.rawValue: return false
        default: return Locale.preferredLanguages.first?.lowercased().hasPrefix("vi") == true
        }
    }

    static func t(_ en: String, vi: String) -> String {
        isVietnamese ? vi : en
    }
}

enum VYNEXAppearanceMode: String, CaseIterable, Identifiable {
    case dark = "dark"
    case system = "system"
    case light = "light"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dark: return VYNEXL10n.t("Dark (VYNEX Default)", vi: "Tối (Mặc định VYNEX)")
        case .system: return VYNEXL10n.t("Match System", vi: "Theo hệ thống")
        case .light: return VYNEXL10n.t("Light", vi: "Sáng")
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .system: return nil
        case .light: return .light
        }
    }
}

// MARK: - Brand Color Tokens

extension Color {
    private static func dynamic(dark: UIColor, light: UIColor) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .light ? light : dark
        })
    }

    /// Primary background (#111318 in Dark, #F4F6FA in Light)
    static var vyBackground: Color {
        dynamic(
            dark: UIColor(red: 0x11 / 255.0, green: 0x13 / 255.0, blue: 0x18 / 255.0, alpha: 1.0),
            light: UIColor(red: 0xF4 / 255.0, green: 0xF6 / 255.0, blue: 0xFA / 255.0, alpha: 1.0)
        )
    }

    /// Secondary surface / card (#191D26 in Dark, #FFFFFF in Light)
    static var vySurface: Color {
        dynamic(
            dark: UIColor(red: 0x19 / 255.0, green: 0x1D / 255.0, blue: 0x26 / 255.0, alpha: 1.0),
            light: UIColor.white
        )
    }

    /// Elevated subtle surface for nested rows and inputs
    static var vyElevatedSurface: Color {
        dynamic(
            dark: UIColor(red: 0x21 / 255.0, green: 0x26 / 255.0, blue: 0x33 / 255.0, alpha: 1.0),
            light: UIColor(red: 0xEB / 255.0, green: 0xEF / 255.0, blue: 0xF6 / 255.0, alpha: 1.0)
        )
    }

    /// Subtle hairline border
    static var vyBorder: Color {
        dynamic(
            dark: UIColor.white.withAlphaComponent(0.08),
            light: UIColor.black.withAlphaComponent(0.08)
        )
    }

    /// Primary brand accent (#536DFE)
    static var vyPrimary: Color {
        Color(red: 0x53 / 255.0, green: 0x6D / 255.0, blue: 0xFE / 255.0)
    }

    /// Primary foreground ink (#FFFFFF in Dark, #111318 in Light)
    static var vyTextPrimary: Color {
        dynamic(
            dark: UIColor.white,
            light: UIColor(red: 0x11 / 255.0, green: 0x13 / 255.0, blue: 0x18 / 255.0, alpha: 1.0)
        )
    }

    /// Secondary text (#9299A8 in Dark, #5A6275 in Light)
    static var vySecondaryText: Color {
        dynamic(
            dark: UIColor(red: 0x92 / 255.0, green: 0x99 / 255.0, blue: 0xA8 / 255.0, alpha: 1.0),
            light: UIColor(red: 0x5A / 255.0, green: 0x62 / 255.0, blue: 0x75 / 255.0, alpha: 1.0)
        )
    }

    /// Semantic status colors
    static var vySuccess: Color { Color(red: 0.18, green: 0.80, blue: 0.44) }
    static var vyWarning: Color { Color(red: 0.96, green: 0.68, blue: 0.18) }
    static var vyDanger: Color { Color(red: 0.94, green: 0.32, blue: 0.32) }
    static var vyWhite: Color { Color.white }
}

// MARK: - Accessible Typography

enum VYNEXFont {
    static let largeTitle = Font.system(.largeTitle, design: .default).weight(.bold)
    static let title = Font.system(.title, design: .default).weight(.bold)
    static let title2 = Font.system(.title2, design: .default).weight(.bold)
    static let title3 = Font.system(.title3, design: .default).weight(.semibold)
    static let headline = Font.system(.headline, design: .default)
    static let subheadline = Font.system(.subheadline, design: .default).weight(.medium)
    static let body = Font.system(.body, design: .default)
    static let callout = Font.system(.callout, design: .default)
    static let footnote = Font.system(.footnote, design: .default)
    static let caption = Font.system(.caption, design: .default)
    static let caption2 = Font.system(.caption2, design: .default)
    static let monoCaption = Font.system(.caption, design: .monospaced)
    static let monoFootnote = Font.system(.footnote, design: .monospaced)
}

// MARK: - Spacing & Radii

enum VYNEXSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
}

enum VYNEXRadius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 22
}

// MARK: - Native Haptics

enum VYHaptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// MARK: - Core UI Components

struct VYScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct VYCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(VYNEXSpacing.md)
            .background(Color.vySurface)
            .clipShape(RoundedRectangle(cornerRadius: VYNEXRadius.lg, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VYNEXRadius.lg, style: .continuous)
                    .stroke(Color.vyBorder, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.14), radius: 10, x: 0, y: 4)
    }
}

struct VYPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            VYHaptics.light()
            action()
        } label: {
            HStack(spacing: VYNEXSpacing.sm) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(VYNEXFont.headline)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, VYNEXSpacing.md)
            .background(
                LinearGradient(
                    colors: [Color.vyPrimary, Color(red: 0x6E / 255.0, green: 0x83 / 255.0, blue: 0xFF / 255.0)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: VYNEXRadius.md, style: .continuous))
            .shadow(color: Color.vyPrimary.opacity(0.28), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(VYScaleButtonStyle())
    }
}

struct VYOutlineButton: View {
    let title: String
    var systemImage: String? = nil
    var tint: Color = .vyPrimary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: VYNEXSpacing.xs) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(VYNEXFont.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .padding(.horizontal, VYNEXSpacing.sm)
            .background(tint.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: VYNEXRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VYNEXRadius.md, style: .continuous)
                    .stroke(tint.opacity(0.35), lineWidth: 1)
            )
        }
        .buttonStyle(VYScaleButtonStyle())
    }
}

struct VYStatCard: View {
    let title: String
    let value: String
    let icon: String
    var accent: Color = .vyPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            HStack(spacing: VYNEXSpacing.xs) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(accent)
                Text(title)
                    .font(VYNEXFont.caption)
                    .foregroundColor(.vySecondaryText)
                    .lineLimit(1)
            }
            Text(value)
                .font(VYNEXFont.title3)
                .foregroundColor(.vyTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(VYNEXSpacing.md)
        .background(Color.vySurface)
        .clipShape(RoundedRectangle(cornerRadius: VYNEXRadius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: VYNEXRadius.lg, style: .continuous)
                .stroke(Color.vyBorder, lineWidth: 1)
        )
    }
}

struct VYInfoRow: View {
    let title: String
    let value: String
    var isMonospaced: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: VYNEXSpacing.md) {
            Text(title)
                .font(VYNEXFont.subheadline)
                .foregroundColor(.vySecondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: VYNEXSpacing.sm)
            Text(value)
                .font(isMonospaced ? VYNEXFont.monoFootnote : VYNEXFont.subheadline)
                .foregroundColor(.vyTextPrimary)
                .multilineTextAlignment(.trailing)
                .lineLimit(3)
                .minimumScaleFactor(0.85)
                .textSelection(.enabled)
        }
        .padding(.vertical, 6)
    }
}

struct VYSectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(VYNEXFont.headline)
                .foregroundColor(.vyTextPrimary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(VYNEXFont.caption)
                    .foregroundColor(.vySecondaryText)
            }
        }
        .padding(.horizontal, 2)
    }
}

struct VYStatusBadge: View {
    let text: String
    var systemImage: String? = nil
    var color: Color = .vyPrimary

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
            }
            Text(text)
                .font(VYNEXFont.caption2.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundColor(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.14))
        .clipShape(Capsule())
        .fixedSize(horizontal: true, vertical: true)
    }
}

struct VYProgressBar: View {
    let fraction: Double
    var tint: Color = .vyPrimary

    private var clampedFraction: Double {
        min(1.0, max(0.0, fraction))
    }

    var body: some View {
        Color.clear
            .frame(height: 8)
            .overlay(
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.vyElevatedSurface)
                        Capsule()
                            .fill(tint)
                            .frame(width: clampedFraction > 0 ? max(8, geo.size.width * CGFloat(clampedFraction)) : 0)
                            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: clampedFraction)
                    }
                }
            )
            .clipShape(Capsule())
    }
}

struct VYAppIconView: View {
    let image: UIImage?
    var size: CGFloat = 52

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipped()
            } else {
                ZStack {
                    Color.vyElevatedSurface
                    Image(systemName: "app.fill")
                        .font(.system(size: size * 0.42, weight: .medium))
                        .foregroundColor(.vySecondaryText)
                }
                .frame(width: size, height: size)
            }
        }
        .frame(width: size, height: size)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .stroke(Color.vyBorder, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
    }
}

extension VYNEXRuntimeState {
    var badgeColor: Color {
        switch self {
        case .notImported: return .vySecondaryText
        case .ready: return .vySuccess
        case .launching: return .vyPrimary
        case .running: return .vyPrimary
        case .stopped: return .vySecondaryText
        case .failed: return .vyDanger
        case .unsupported: return .vyWarning
        }
    }
}


// MARK: - Donut / Pie Chart Component

struct VYDonutSegment: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let formattedValue: String
    let color: Color
}

struct VYDonutChart: View {
    let segments: [VYDonutSegment]
    let centerTitle: String
    let centerSubtitle: String
    var diameter: CGFloat = 136
    var lineWidth: CGFloat = 18

    @State private var appeared = false

    private var total: Double {
        let sum = segments.reduce(0.0) { $0 + max(0, $1.value) }
        return sum > 0 ? sum : 1
    }

    private func sliceRange(at index: Int) -> (start: CGFloat, end: CGFloat) {
        var start: Double = 0
        for i in 0..<index {
            start += max(0, segments[i].value) / total
        }
        let span = max(0, segments[index].value) / total
        return (CGFloat(start), CGFloat(min(1.0, start + span)))
    }

    var body: some View {
        HStack(alignment: .center, spacing: VYNEXSpacing.md) {
            ZStack {
                Circle()
                    .stroke(Color.vyElevatedSurface, lineWidth: lineWidth)

                ForEach(Array(segments.enumerated()), id: \.element.id) { index, seg in
                    let range = sliceRange(at: index)
                    if range.end > range.start {
                        Circle()
                            .trim(
                                from: appeared ? range.start : 0,
                                to: appeared ? max(range.start, range.end - 0.004) : 0
                            )
                            .stroke(seg.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(response: 0.65, dampingFraction: 0.82), value: appeared)
                    }
                }

                VStack(spacing: 2) {
                    Text(centerTitle)
                        .font(VYNEXFont.title3.weight(.bold))
                        .foregroundColor(.vyTextPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(centerSubtitle)
                        .font(VYNEXFont.caption2)
                        .foregroundColor(.vySecondaryText)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
            }
            .frame(width: diameter, height: diameter)
            .padding(lineWidth / 2)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(segments) { seg in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(seg.color)
                            .frame(width: 9, height: 9)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(seg.label)
                                .font(VYNEXFont.caption)
                                .foregroundColor(.vySecondaryText)
                                .lineLimit(1)
                            Text(seg.formattedValue)
                                .font(VYNEXFont.footnote.weight(.semibold))
                                .foregroundColor(.vyTextPrimary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear {
            if !appeared { appeared = true }
        }
    }
}
