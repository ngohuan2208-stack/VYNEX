//
//  VYNEXTabView.swift
//  VYNEX
//
//  Root 5-tab navigation shell preserving LiveContainer startup checks,
//  deep-link routing, multi-window hygiene, and crash report diagnostics.
//

import SwiftUI
import UIKit

struct VYNEXTabView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @ObservedObject private var runtimeService = VYNEXRuntimeService.shared
    @ObservedObject private var deviceService = VYNEXDeviceInfoService.shared
    @StateObject private var downloadHelper = DownloadHelper()

    @AppStorage("VYNEXAppearanceMode") private var appearanceModeRaw: String = VYNEXAppearanceMode.dark.rawValue
    @AppStorage("VYNEXLanguage") private var languageRaw: String = VYNEXLanguage.system.rawValue

    @State private var shouldToggleMainWindowOpen = false
    @State private var startupAlertShow = false
    @State private var crashReportShow = false
    @State private var diagnosticMessage = ""

    private let sceneDisconnectPublisher = NotificationCenter.default.publisher(for: UIScene.didDisconnectNotification)

    private var appearanceMode: VYNEXAppearanceMode {
        VYNEXAppearanceMode(rawValue: appearanceModeRaw) ?? .dark
    }

    private var currentWindowScene: UIWindowScene? {
        SceneDelegate.activeWindowScene ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    }

    var body: some View {
        TabView(selection: $sharedModel.selectedVynexTab) {
            VYNEXHomeView()
                .tabItem {
                    Label(VYNEXTabIdentifier.home.title, systemImage: VYNEXTabIdentifier.home.icon)
                }
                .tag(VYNEXTabIdentifier.home)

            VYNEXLibraryView()
                .tabItem {
                    Label(VYNEXTabIdentifier.library.title, systemImage: VYNEXTabIdentifier.library.icon)
                }
                .tag(VYNEXTabIdentifier.library)

            VYNEXImportView()
                .tabItem {
                    Label(VYNEXTabIdentifier.importTab.title, systemImage: VYNEXTabIdentifier.importTab.icon)
                }
                .tag(VYNEXTabIdentifier.importTab)

            VYNEXDeviceView()
                .tabItem {
                    Label(VYNEXTabIdentifier.device.title, systemImage: VYNEXTabIdentifier.device.icon)
                }
                .tag(VYNEXTabIdentifier.device)

            VYNEXSettingsView()
                .tabItem {
                    Label(VYNEXTabIdentifier.settings.title, systemImage: VYNEXTabIdentifier.settings.icon)
                }
                .tag(VYNEXTabIdentifier.settings)
        }
        .tint(Color.vyPrimary)
        .id(languageRaw)
        .preferredColorScheme(appearanceMode.preferredColorScheme)
        .environmentObject(runtimeService)
        .environmentObject(deviceService)
        .environmentObject(downloadHelper)
        .alert(VYNEXL10n.t("VYNEX Runtime Notice", vi: "Thông báo VYNEX Runtime"), isPresented: $startupAlertShow) {
            Button("OK", role: .cancel) {}
            Button("Copy") {
                UIPasteboard.general.string = diagnosticMessage
            }
        } message: {
            Text(diagnosticMessage)
        }
        .sheet(isPresented: $crashReportShow) {
            NavigationView {
                ScrollView {
                    Text(diagnosticMessage)
                        .font(VYNEXFont.monoFootnote)
                        .foregroundColor(.vyTextPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(VYNEXSpacing.md)
                }
                .background(Color.vyBackground.ignoresSafeArea())
                .navigationTitle(VYNEXL10n.t("Last Launch Error", vi: "Lỗi khởi chạy gần nhất"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Copy") {
                            UIPasteboard.general.string = diagnosticMessage
                        }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            crashReportShow = false
                        }
                    }
                }
            }
        }
        .task {
            closeDuplicatedWindow()
            checkLastLaunchError()
            checkTeamId()
            checkPrivateContainerBookmark()
            deviceService.refreshIfNeeded()
            Task.detached(priority: .background) {
                _ = VYNEXIPAParser.purgeStaleTemporaryFiles()
            }
        }
        .onChange(of: sharedModel.selectedVynexTab) { _ in
            VYHaptics.selection()
        }
        .onReceive(sceneDisconnectPublisher) { notification in
            if let scene1 = currentWindowScene,
               let scene2 = notification.object as? UIWindowScene,
               scene1 == scene2,
               shouldToggleMainWindowOpen {
                DataManager.shared.model.mainWindowOpened = false
            }
        }
        .onOpenURL { url in
            dispatchURL(url: url)
        }
    }

    // MARK: - Deep Link & Lifecycle Preservation

    private func dispatchURL(url: URL) {
        if url.isFileURL {
            sharedModel.selectedVynexTab = .importTab
            sharedModel.deepLink = url
            return
        }
        if url.scheme?.lowercased() == "sidestore" {
            sharedModel.selectedVynexTab = .library
            sharedModel.deepLink = url
            return
        }
        guard let host = url.host?.lowercased() else { return }
        switch host {
        case "vynex-launch", "livecontainer-launch":
            if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let bundleName = comps.queryItems?.first(where: { $0.name == "bundle-name" })?.value,
               let target = (sharedModel.apps + sharedModel.hiddenApps).first(where: {
                   $0.appInfo.relativeBundlePath == bundleName || $0.bundleIdentifier == bundleName
               }) {
                Task {
                    await runtimeService.launch(app: target)
                }
                return
            }
            sharedModel.selectedVynexTab = .library
        case "open-url", "open-web-page":
            sharedModel.selectedVynexTab = .library
        case "install":
            sharedModel.selectedVynexTab = .importTab
        case "certificate":
            sharedModel.selectedVynexTab = .settings
        default:
            return
        }
        sharedModel.deepLink = url
    }

    private func closeDuplicatedWindow() {
        if let session = currentWindowScene?.session, DataManager.shared.model.mainWindowOpened {
            UIApplication.shared.requestSceneSessionDestruction(session, options: nil) { error in
                NSLog("[VYNEX] Scene destruction error: %@", error.localizedDescription)
            }
        } else {
            shouldToggleMainWindowOpen = true
        }
        DataManager.shared.model.mainWindowOpened = true
    }

    private func checkLastLaunchError() {
        var errorStr = UserDefaults.standard.string(forKey: "error")
        if errorStr == nil && UserDefaults.standard.bool(forKey: "SigningInProgress") {
            errorStr = "Signing was interrupted during the previous session. Try re-signing the application from App Details."
            UserDefaults.standard.removeObject(forKey: "SigningInProgress")
        }
        guard let errorStr else { return }
        UserDefaults.standard.removeObject(forKey: "error")
        diagnosticMessage = errorStr
        runtimeService.recordActivity(kind: .error, title: "Runtime launch error", detail: errorStr)
        crashReportShow = true
    }

    private func checkTeamId() {
        guard let currentTeamId = LCSharedUtils.teamIdentifier() else { return }
        if DataManager.shared.model.multiLCStatus == 2,
           let primaryTeamId = Bundle.main.infoDictionary?["PrimaryLiveContainerTeamId"] as? String,
           currentTeamId != primaryTeamId {
            diagnosticMessage = "Team ID mismatch between primary and secondary VYNEX instances."
            startupAlertShow = true
            return
        }
        UserDefaults.standard.set(currentTeamId, forKey: "LCCertificateTeamId")
    }

    private func checkPrivateContainerBookmark() {
        guard sharedModel.multiLCStatus != 2 else { return }
        if LCUtils.appGroupUserDefault.object(forKey: "LCLaunchExtensionPrivateDocBookmark") != nil {
            return
        }
        if let bookmark = LCUtils.bookmark(for: LCPath.docPath) {
            LCUtils.appGroupUserDefault.set(bookmark, forKey: "LCLaunchExtensionPrivateDocBookmark")
        }
    }
}
