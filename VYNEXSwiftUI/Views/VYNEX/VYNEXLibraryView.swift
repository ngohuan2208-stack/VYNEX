//
//  VYNEXLibraryView.swift
//  VYNEX
//
//  Application management interface with real search, sorting, filtering,
//  multi-version awareness, compatibility badges, and detail navigation.
//

import SwiftUI

enum VYNEXLibrarySortOption: String, CaseIterable, Identifiable {
    case nameAsc = "Name (A–Z)"
    case nameDesc = "Name (Z–A)"
    case versionDesc = "Version"
    case lastLaunched = "Recently Launched"
    case recentlyImported = "Recently Imported"

    var id: String { rawValue }
}

enum VYNEXLibraryFilterOption: String, CaseIterable, Identifiable {
    case all = "All"
    case ready = "Ready"
    case bit64 = "64-bit"
    case bit32 = "32-bit"
    case jitRequired = "JIT"
    case shared = "Shared"

    var id: String { rawValue }
}

struct VYNEXLibraryView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var runtimeService: VYNEXRuntimeService
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService

    @State private var searchText = ""
    @State private var sortOption: VYNEXLibrarySortOption = .nameAsc
    @State private var filterOption: VYNEXLibraryFilterOption = .all
    @State private var selectedApp: LCAppModel?

    private var duplicateBundleIDs: Set<String> {
        var counts: [String: Int] = [:]
        for app in sharedModel.apps {
            counts[app.bundleIdentifier, default: 0] += 1
        }
        return Set(counts.filter { $0.value > 1 }.keys)
    }

    private var displayedApps: [LCAppModel] {
        var result = sharedModel.apps

        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            result = result.filter { app in
                app.displayName.localizedCaseInsensitiveContains(query) ||
                app.bundleIdentifier.localizedCaseInsensitiveContains(query) ||
                (app.appInfo.relativeBundlePath?.localizedCaseInsensitiveContains(query) ?? false)
            }
        }

        switch filterOption {
        case .all:
            break
        case .ready:
            result = result.filter {
                let s = runtimeService.state(for: $0)
                return s == .ready || s == .running || s == .stopped
            }
        case .bit64:
            result = result.filter { !$0.uiIs32bit }
        case .bit32:
            result = result.filter { $0.uiIs32bit }
        case .jitRequired:
            result = result.filter { $0.uiIsJITNeeded }
        case .shared:
            result = result.filter { $0.uiIsShared }
        }

        switch sortOption {
        case .nameAsc:
            result.sort { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
        case .nameDesc:
            result.sort { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedDescending }
        case .versionDesc:
            result.sort { $0.version.compare($1.version, options: .numeric) == .orderedDescending }
        case .lastLaunched:
            result.sort { ($0.appInfo.lastLaunched ?? .distantPast) > ($1.appInfo.lastLaunched ?? .distantPast) }
        case .recentlyImported:
            result.sort { ($0.appInfo.installationDate ?? .distantPast) > ($1.appInfo.installationDate ?? .distantPast) }
        }

        return result
    }

    var body: some View {
        let apps = displayedApps
        let duplicates = duplicateBundleIDs
        return NavigationView {
            VStack(spacing: 0) {
                searchAndFilterBar

                if apps.isEmpty {
                    emptyStateView
                } else {
                    ScrollView {
                        LazyVStack(spacing: VYNEXSpacing.sm) {
                            ForEach(apps) { app in
                                VYLibraryAppCard(
                                    app: app,
                                    state: runtimeService.state(for: app),
                                    hasMultipleCopies: duplicates.contains(app.bundleIdentifier),
                                    onSelect: { selectedApp = app },
                                    onLaunch: { mode in
                                        Task { await runtimeService.launch(app: app, mode: mode) }
                                    }
                                )
                            }
                        }
                        .padding(VYNEXSpacing.md)
                        .frame(maxWidth: 960)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .background(Color.vyBackground.ignoresSafeArea())
            .navigationTitle(VYNEXL10n.t("Library", vi: "Thư viện"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Picker("Sort By", selection: $sortOption) {
                            ForEach(VYNEXLibrarySortOption.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                    } label: {
                        Label("Sort", systemImage: "arrow.up.arrow.down.circle")
                            .foregroundColor(.vyPrimary)
                    }
                }
            }
            .sheet(item: $selectedApp) { app in
                VYNEXAppDetailView(app: app)
                    .environmentObject(sharedModel)
                    .environmentObject(runtimeService)
                    .environmentObject(deviceService)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var searchAndFilterBar: some View {
        VStack(spacing: VYNEXSpacing.sm) {
            HStack(spacing: VYNEXSpacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.vySecondaryText)
                TextField(VYNEXL10n.t("Search apps…", vi: "Tìm ứng dụng…"), text: $searchText)
                    .foregroundColor(.vyTextPrimary)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.vySecondaryText)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.vySurface)
            .clipShape(RoundedRectangle(cornerRadius: VYNEXRadius.md, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: VYNEXRadius.md, style: .continuous)
                    .stroke(Color.vyBorder, lineWidth: 1)
            )
            .padding(.horizontal, VYNEXSpacing.md)
            .padding(.top, VYNEXSpacing.sm)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: VYNEXSpacing.xs) {
                    ForEach(VYNEXLibraryFilterOption.allCases) { option in
                        let selected = filterOption == option
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                filterOption = option
                            }
                        } label: {
                            Text(option.rawValue)
                                .font(VYNEXFont.caption.weight(.semibold))
                                .foregroundColor(selected ? .white : .vySecondaryText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(selected ? Color.vyPrimary : Color.vySurface)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(selected ? Color.clear : Color.vyBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, VYNEXSpacing.md)
                .padding(.bottom, VYNEXSpacing.sm)
            }
        }
        .background(Color.vyBackground)
    }

    private var emptyStateView: some View {
        VStack(spacing: VYNEXSpacing.md) {
            Spacer()
            Image(systemName: sharedModel.apps.isEmpty ? "square.stack.3d.up" : "magnifyingglass")
                .font(.system(size: 46, weight: .light))
                .foregroundColor(.vySecondaryText)
            Text(sharedModel.apps.isEmpty ? "Library Is Empty" : "No Matching Applications")
                .font(VYNEXFont.title3)
                .foregroundColor(.vyTextPrimary)
            Text(
                sharedModel.apps.isEmpty
                    ? "Import an .ipa archive from the Import tab to manage and launch it here."
                    : "Adjust your search query or active filter to view imported apps."
            )
            .font(VYNEXFont.callout)
            .foregroundColor(.vySecondaryText)
            .multilineTextAlignment(.center)
            .padding(.horizontal, VYNEXSpacing.xl)

            if sharedModel.apps.isEmpty {
                VYPrimaryButton(title: "Go to Import", systemImage: "square.and.arrow.down") {
                    sharedModel.selectedVynexTab = .importTab
                }
                .frame(maxWidth: 240)
            } else {
                VYOutlineButton(title: "Reset Filters", systemImage: "arrow.counterclockwise") {
                    searchText = ""
                    filterOption = .all
                }
                .frame(maxWidth: 200)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

private struct VYLibraryAppCard: View {
    @ObservedObject var app: LCAppModel
    let state: VYNEXRuntimeState
    let hasMultipleCopies: Bool
    let onSelect: () -> Void
    let onLaunch: (VYNEXLaunchMode?) -> Void

    var body: some View {
        VYCard {
            HStack(spacing: VYNEXSpacing.md) {
                Button(action: onSelect) {
                    HStack(spacing: VYNEXSpacing.md) {
                        VYAppIconView(image: app.resolvedIcon(), size: 52)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.displayName)
                                .font(VYNEXFont.headline)
                                .foregroundColor(.vyTextPrimary)
                                .lineLimit(1)

                            Text("v\(app.version) • \(app.bundleIdentifier)")
                                .font(VYNEXFont.caption)
                                .foregroundColor(.vySecondaryText)
                                .lineLimit(1)

                            HStack(spacing: VYNEXSpacing.xs) {
                                VYStatusBadge(text: state.label, color: state.badgeColor)
                                if app.uiIsShared {
                                    VYStatusBadge(text: "Shared", color: .vyPrimary)
                                }
                                if app.uiIs32bit {
                                    VYStatusBadge(text: "32-bit", color: .vyWarning)
                                }
                            }
                            .padding(.top, 2)

                            if hasMultipleCopies, let relPath = app.appInfo.relativeBundlePath {
                                Text(relPath)
                                    .font(VYNEXFont.caption2)
                                    .foregroundColor(.vyPrimary)
                                    .lineLimit(1)
                            }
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
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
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
                    Button(action: onSelect) {
                        Label(VYNEXL10n.t("Details", vi: "Chi tiết"), systemImage: "info.circle")
                    }
                }
            }
        }
    }
}
