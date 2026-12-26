//
//  VYNEXLibraryView.swift
//  VYNEX
//
//  Library - quan ly ung dung da nhap: hien thi icon, ten, bundle ID, phien ban,
//  search, sort, filter, va trang chi tiet ung dung.
//  Du lieu thuc tu DataManager.shared.model.apps
//

import SwiftUI

struct VYNEXLibraryView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @State private var searchText = ""
    @State private var sortByName = true
    @State private var showingDetail: LCAppModel? = nil

    var filteredApps: [LCAppModel] {
        let apps = sharedModel.apps
        if searchText.isEmpty {
            return apps
        }
        return apps.filter { app in
            app.displayName.localizedCaseInsensitiveContains(searchText) ||
            app.bundleIdentifier.localizedCaseInsensitiveContains(searchText)
        }
    }

    var sortedApps: [LCAppModel] {
        filteredApps.sorted { a, b in
            sortByName ? a.displayName < b.displayName : a.version > b.version
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.vySecondaryText)
                    TextField("Tim kiem ung dung...", text: $searchText)
                        .foregroundColor(.vyWhite)
                }
                .padding(VYNEXSpacing.md)
                .background(Color.vySurface)
                .cornerRadius(VYNEXRadius.lg)
                .padding(.horizontal, VYNEXSpacing.md)

                // List
                List {
                    ForEach(sortedApps) { app in
                        Button {
                            showingDetail = app
                        } label: {
                            VYLibraryRow(app: app)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.vyBackground)
                    }
                }
                .listStyle(.plain)
                .background(Color.vyBackground.ignoresSafeArea())

                // Sort toggle
                HStack {
                    Image(systemName: sortByName ? "textformat.alpha.alpha" : "textformat.abc")
                        .foregroundColor(.vySecondaryText)
                    Text(sortByName ? "Sap xep theo ten" : "Sap xep theo phien ban")
                        .font(VYNEXFont.caption)
                        .foregroundColor(.vySecondaryText)
                    Spacer()
                }
                .padding(.horizontal, VYNEXSpacing.md)
                .padding(.vertical, VYNEXSpacing.sm)
                .contentShape(Rectangle())
                .onTapGesture {
                    sortByName.toggle()
                }

                if sortedApps.isEmpty {
                    VStack(spacing: VYNEXSpacing.md) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .font(.system(size: 64, weight: .light))
                            .foregroundColor(.vySecondaryText)
                        Text("Chua co ung dung nao")
                            .font(VYNEXFont.headline)
                            .foregroundColor(.vyWhite)
                        Text("Su dung tab Import de nhap tep IPA")
                            .font(VYNEXFont.callout)
                            .foregroundColor(.vySecondaryText)
                    }
                    .padding(.top, VYNEXSpacing.xxl)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.vyBackground.ignoresSafeArea())
            .sheet(item: $showingDetail) { app in
                VYNEXAppDetailView(app: app)
            }
        }
        .accentColor(.vyPrimary)
    }
}

struct VYLibraryRow: View {
    @ObservedObject var app: LCAppModel

    var body: some View {
        HStack(spacing: VYNEXSpacing.md) {
            if let icon = app.appInfo.iconImage {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipRadius(VYNEXRadius.md)
            } else {
                Image(systemName: "app.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.vySecondaryText)
                    .frame(width: 56, height: 56)
                    .background(Color.vySurface)
                    .clipRadius(VYNEXRadius.md)
            }

            VStack(alignment: .leading, spacing: VYNEXSpacing.xs) {
                Text(app.displayName)
                    .font(VYNEXFont.headline)
                    .foregroundColor(.vyWhite)
                Text(app.bundleIdentifier)
                    .font(VYNEXFont.caption)
                    .foregroundColor(.vySecondaryText)
                Text("phiien \(app.version)")
                    .font(VYNEXFont.caption2)
                    .foregroundColor(.vySecondaryText)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.vySecondaryText)
        }
        .padding(.vertical, VYNEXSpacing.xs)
    }
}

#Preview {
    VYNEXLibraryView()
        .environmentObject(DataManager.shared.model)
}
