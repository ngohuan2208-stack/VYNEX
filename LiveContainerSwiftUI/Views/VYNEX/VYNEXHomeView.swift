//
//  VYNEXHomeView.swift
//  VYNEX
//
//  Home dashboard hien thi thong tin thuc tu DataManager
//

import SwiftUI

struct VYNEXHomeView: View {
    @EnvironmentObject var sharedModel: SharedModel

    var appCount: Int {
        sharedModel.apps.count
    }

    var recentApps: [LCAppModel] {
        Array(sharedModel.apps.suffix(3).reversed())
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: VYNEXSpacing.lg) {
                    // VYNEX branding
                    VStack(spacing: VYNEXSpacing.md) {
                        Image("VXLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 88, height: 88)
                            .clipRadius(VYNEXRadius.md)

                        Text("VYNEX")
                            .font(VYNEXFont.title)
                            .foregroundColor(.vyWhite)

                        Text("Run Beyond Limits.")
                            .font(VYNEXFont.subheadline)
                            .foregroundColor(.vySecondaryText)
                    }
                    .padding(.top, VYNEXSpacing.lg)

                    // Thong ke
                    VStack(spacing: VYNEXSpacing.md) {
                        HStack(spacing: VYNEXSpacing.md) {
                            VYStatCard(title: "Ung dung da nhap", value: "\(appCount)", icon: "app.fill")
                            VYStatCard(title: "Co san", value: "\(appCount)", icon: "checkmark.circle.fill")
                        }
                        HStack(spacing: VYNEXSpacing.md) {
                            VYStatCard(title: "Gan day su dung", value: "\(recentApps.count)", icon: "clock.fill")
                            VYStatCard(title: "Trang thai", value: appCount > 0 ? "San sang" : "Chua co ung dung", icon: appCount > 0 ? "checkmark.seal.fill" : "exclamationmark.circle.fill")
                        }
                    }

                    // Ung dung gan su dung
                    VYSectionHeader(title: "Ung dung gan day su dung")
                    if recentApps.isEmpty {
                        VYCard {
                            Text("Chua co ung dung nao duoc nhap.")
                                .font(VYNEXFont.body)
                                .foregroundColor(.vySecondaryText)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(VYNEXSpacing.lg)
                        }
                    } else {
                        LazyVStack(spacing: VYNEXSpacing.sm) {
                            ForEach(recentApps) { app in
                                VYRecentAppRow(app: app)
                            }
                        }
                    }

                    // Nhap nhanh
                    VYSectionHeader(title: "Nhap nhanh")
                    VYCard {
                        VYPrimaryButton(title: "Chon tep IPA de nhap") {
                            sharedModel.selectedTab = .importTab
                        }
                    }

                    // Thong bao chuan doan
                    VYSectionHeader(title: "Chuan doan")
                    VYCard {
                        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                            HStack {
                                Image(systemName: "info.circle.fill")
                                    .foregroundColor(.vyPrimary)
                                Text("VYNEX da san sang chay.")
                                    .font(VYNEXFont.body)
                                    .foregroundColor(.vyWhite)
                            }
                            HStack {
                                Image(systemName: "externaldrive.fill")
                                    .foregroundColor(.vySecondaryText)
                                Text("Dung luong thiet bat duoc tinh tu he thong thuc te.")
                                    .font(VYNEXFont.callout)
                                    .foregroundColor(.vySecondaryText)
                            }
                        }
                    }

                    Spacer(minLength: VYNEXSpacing.lg)
                }
                .padding(VYNEXSpacing.md)
            }
            .navigationTitle("VYNEX")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.vyBackground.ignoresSafeArea())
        }
        .accentColor(.vyPrimary)
    }
}

/// Row ung dung gan su dung
struct VYRecentAppRow: View {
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

            if app.isAppRunning {
                Text("Dang chay")
                    .font(VYNEXFont.caption2)
                    .foregroundColor(.vyPrimary)
                    .padding(.horizontal, VYNEXSpacing.sm)
                    .padding(.vertical, VYNEXSpacing.xs)
                    .background(Color.vyPrimary.opacity(0.15))
                    .cornerRadius(VYNEXRadius.sm)
            }
        }
        .padding(VYNEXSpacing.sm)
        .background(Color.vySurface.opacity(0.5))
        .cornerRadius(VYNEXRadius.md)
    }
}

#Preview {
    VYNEXHomeView()
        .environmentObject(DataManager.shared.model)
}
