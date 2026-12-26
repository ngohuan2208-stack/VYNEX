//
//  VYNEXDesignSystem.swift
//  VYNEX
//
//  Design system cho VYNEX - iOS Application Virtualization & IPA Runtime
//  Brand identity:
//    Background: #111318
//    Secondary background: #191D26
//    Primary blue: #536DFE
//    White: #FFFFFF
//    Secondary text: #9299A8
//

import SwiftUI

// MARK: - Màu chủ đề VYNEX

extension Color {
    /// Màu nền chính #111318
    static var vyBackground: Color {
        Color(red: 0.067, green: 0.075, blue: 0.094)
    }
    /// Màu nền thứ cấp #191D26
    static var vySurface: Color {
        Color(red: 0.098, green: 0.114, blue: 0.149)
    }
    /// Màu chính #536DFE
    static var vyPrimary: Color {
        Color(red: 0.325, green: 0.427, blue: 0.996)
    }
    /// Màu trắng #FFFFFF
    static var vyWhite: Color {
        Color.white
    }
    /// Màu văn bản thứ cấp #9299A8
    static var vySecondaryText: Color {
        Color(red: 0.573, green: 0.600, blue: 0.659)
    }
}

// MARK: - Typography

enum VYNEXFont {
    static let title = Font.system(size: 34, weight: .bold, design: .default)
    static let title2 = Font.system(size: 28, weight: .bold, design: .default)
    static let headline = Font.system(size: 17, weight: .semibold, design: .default)
    static let subheadline = Font.system(size: 15, weight: .medium, design: .default)
    static let body = Font.system(size: 17, weight: .regular, design: .default)
    static let callout = Font.system(size: 16, weight: .regular, design: .default)
    static let footnote = Font.system(size: 13, weight: .regular, design: .default)
    static let caption = Font.system(size: 12, weight: .regular, design: .default)
    static let caption2 = Font.system(size: 11, weight: .regular, design: .default)
}

// MARK: - Spacing

enum VYNEXSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

// MARK: - Corner radius

enum VYNEXRadius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let circle: CGFloat = 999
}

// MARK: - Components

/// Card nền tối dùng cho dashboard
struct VYCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .padding(VYNEXSpacing.md)
            .background(Color.vySurface)
            .cornerRadius(VYNEXRadius.lg)
    }
}

/// Nút chính VYNEX (màu primary)
struct VYPrimaryButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(VYNEXFont.headline)
                .foregroundColor(.vyWhite)
                .frame(maxWidth: .infinity)
                .padding(VYNEXSpacing.md)
                .background(Color.vyPrimary)
                .cornerRadius(VYNEXRadius.md)
        }
        .buttonStyle(.plain)
    }
}

/// Nút viền (outline)
struct VYOutlineButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(VYNEXFont.headline)
                .foregroundColor(.vyPrimary)
                .frame(maxWidth: .infinity)
                .padding(VYNEXSpacing.md)
                .background(Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: VYNEXRadius.md)
                        .stroke(Color.vyPrimary, lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
    }
}

/// Label thống kê nhỏ (Home dashboard)
struct VYStatCard: View {
    let title: String
    let value: String
    let icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            HStack(spacing: VYNEXSpacing.xs) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.vyPrimary)
                Text(title)
                    .font(VYNEXFont.caption2)
                    .foregroundColor(.vySecondaryText)
            }
            Text(value)
                .font(VYNEXFont.title2)
                .foregroundColor(.vyWhite)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(VYNEXSpacing.md)
        .background(Color.vySurface)
        .cornerRadius(VYNEXRadius.lg)
    }
}

/// Row hiển thị thông tin thiết bị (Device dashboard)
struct VYInfoRow: View {
    let title: String
    let value: String
    var body: some View {
        HStack(spacing: VYNEXSpacing.md) {
            Text(title)
                .font(VYNEXFont.body)
                .foregroundColor(.vySecondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(value)
                .font(VYNEXFont.body)
                .foregroundColor(.vyWhite)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, VYNEXSpacing.xs)
        .padding(.horizontal, VYNEXSpacing.md)
        .background(Color.vySurface)
        .cornerRadius(VYNEXRadius.md)
    }
}

/// Section header
struct VYSectionHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(VYNEXFont.headline)
            .foregroundColor(.vyWhite)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, VYNEXSpacing.md)
    }
}
