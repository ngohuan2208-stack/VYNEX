//
//  VYNEXTabIdentifier.swift
//  VYNEX
//
//  Five primary navigation tabs for VYNEX:
//  Home, Library, Import, Device, Settings.
//

import Foundation

public enum VYNEXTabIdentifier: String, CaseIterable, Identifiable, Hashable {
    case home
    case library
    case importTab
    case device
    case settings

    public var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return VYNEXL10n.t("Home", vi: "Trang chủ")
        case .library: return VYNEXL10n.t("Library", vi: "Thư viện")
        case .importTab: return VYNEXL10n.t("Import", vi: "Nhập IPA")
        case .device: return VYNEXL10n.t("Device", vi: "Thiết bị")
        case .settings: return VYNEXL10n.t("Settings", vi: "Cài đặt")
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .library: return "square.grid.2x2.fill"
        case .importTab: return "square.and.arrow.down.fill"
        case .device: return "iphone"
        case .settings: return "gearshape.fill"
        }
    }
}
