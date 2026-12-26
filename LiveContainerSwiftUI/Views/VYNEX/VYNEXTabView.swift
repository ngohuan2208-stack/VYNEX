//
//  VYNEXTabView.swift
//  VYNEX
//
//  Container 5 tab chinh cua VYNEX: Home, Library, Import, Device, Settings
//

import SwiftUI

struct VYNEXTabView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @State private var selectedTab: VYNEXTabIdentifier = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            // 1. Home
            VYNEXHomeView()
                .tabItem {
                    Label(VYNEXTabIdentifier.home.title, systemImage: VYNEXTabIdentifier.home.icon)
                }
                .tag(VYNEXTabIdentifier.home)

            // 2. Library
            VYNEXLibraryView()
                .tabItem {
                    Label(VYNEXTabIdentifier.library.title, systemImage: VYNEXTabIdentifier.library.icon)
                }
                .tag(VYNEXTabIdentifier.library)

            // 3. Import
            VYNEXImportView()
                .tabItem {
                    Label(VYNEXTabIdentifier.importTab.title, systemImage: VYNEXTabIdentifier.importTab.icon)
                }
                .tag(VYNEXTabIdentifier.importTab)

            // 4. Device
            VYNEXDeviceView()
                .tabItem {
                    Label(VYNEXTabIdentifier.device.title, systemImage: VYNEXTabIdentifier.device.icon)
                }
                .tag(VYNEXTabIdentifier.device)

            // 5. Settings
            VYNEXSettingsView()
                .tabItem {
                    Label(VYNEXTabIdentifier.settings.title, systemImage: VYNEXTabIdentifier.settings.icon)
                }
                .tag(VYNEXTabIdentifier.settings)
        }
        .tint(Color.vyPrimary)
        .environmentObject(sharedModel)
    }
}

#Preview {
    VYNEXTabView()
        .environmentObject(DataManager.shared.model)
}
