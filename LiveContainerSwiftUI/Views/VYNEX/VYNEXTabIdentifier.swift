//
//  VYNEXTabIdentifier.swift
//  VYNEX
//

import Foundation

/// 5 tab chinh chua cua VYNEX
public enum VYNEXTabIdentifier: Hashable, CaseIterable {
    case home
    case library
    case importTab
    case device
    case settings

    public var title: String {
        switch self {
        case .home: return "Home"
        case .library: return "Library"
        case .importTab: return "Import"
        case .device: return "Device"
        case .settings: return "Settings"
        }
    }

    public var icon: String {
        switch self {
        case .home: return "house.fill"
        case .library: return "square.stack.3d.up.fill"
        case .importTab: return "arrow.down.app.fill"
        case .device: return "iphone"
        case .settings: return "gearshape.fill"
        }
    }
}
