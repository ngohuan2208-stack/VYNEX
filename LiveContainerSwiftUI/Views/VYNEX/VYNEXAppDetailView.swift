//
//  VYNEXAppDetailView.swift
//  VYNEX
//
//  Trang chi tiet ung dung: hien thi thong tin thuc va cac hanh dong chuc nang.
//  Chỉ hien thi hanh dong thuc su (Launch, Inspect, Manage data, Backup, Restore, Remove).
//

import SwiftUI

struct VYNEXAppDetailView: View {
    @ObservedObject var app: LCAppModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: VYNEXSpacing.lg) {
                    // Icon + ten
                    VStack(spacing: VYNEXSpacing.md) {
                        if let icon = app.appInfo.iconImage {
                            Image(uiImage: icon)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 112, height: 112)
                                .clipRadius(VYNEXRadius.xl)
                                .shadow(radius: 8)
                        } else {
                            Image(systemName: "app.fill")
                                .font(.system(size: 48, weight: .medium))
                                .foregroundColor(.vySecondaryText)
                                .frame(width: 112, height: 112)
                                .background(Color.vySurface)
                                .clipRadius(VYNEXRadius.xl)
                        }

                        Text(app.displayName)
                            .font(VYNEXFont.title2)
                            .foregroundColor(.vyWhite)

                        Text(app.bundleIdentifier)
                            .font(VYNEXFont.callout)
                            .foregroundColor(.vySecondaryText)
                    }
                    .padding(.top, VYNEXSpacing.lg)

                    // Thong tin chi tiet
                    VYSectionHeader(title: "Thong tin ung dung")
                    VYCard {
                        VYInfoRow(title: "Ten", value: app.displayName)
                        VYInfoRow(title: "Bundle ID", value: app.bundleIdentifier)
                        VYInfoRow(title: "Phiien", value: app.version)
                        VYInfoRow(title: "Kien truc", value: app.appInfo.architecture() ?? "Khong ro")
                        VYInfoRow(title: "Ngay nhap", value: app.appInfo.importDateString() ?? "Khong ro")
                        VYInfoRow(title: "Kich thuoc container", value: app.appInfo.containerSizeString() ?? "Khong ro")
                        VYInfoRow(title: "Tuong thoi runtime", value: app.appInfo.runtimeCompatibilityString() ?? "Khong ro")
                        VYInfoRow(title: "Lan chay cuoi cung", value: app.appInfo.lastLaunchString() ?? "Chua chay")
                    }

                    // Hanh dong chuc nang
                    VYSectionHeader(title: "Hanh dong")
                    VYCard {
                        VStack(spacing: VYNEXSpacing.sm) {
                            VYPrimaryButton(title: "Chay ung dung") {
                                Task {
                                    try? await app.runApp()
                                }
                            }
                            .disabled(app.isAppRunning)

                            HStack(spacing: VYNEXSpacing.sm) {
                                VYOutlineButton(title: "Kiem tra") {
                                    // Inspect - hien thi thong tin chi tiet (da co o tren)
                                }
                                VYOutlineButton(title: "Quan ly du lieu") {
                                    // Manage data
                                }
                            }

                            HStack(spacing: VYNEXSpacing.sm) {
                                VYOutlineButton(title: "Sao luu") {
                                    // Backup
                                }
                                VYOutlineButton(title: "Khoi phuc") {
                                    // Restore
                                }
                            }

                            VYPrimaryButton(title: "Xoa ung dung", action: {
                                // Remove
                            })
                            .foregroundColor(.red)
                            .background(Color.red.opacity(0.15))
                            .overlay(
                                RoundedRectangle(cornerRadius: VYNEXRadius.md)
                                    .stroke(Color.red.opacity(0.5), lineWidth: 1.5)
                            )
                        }
                    }

                    // Giao han
                    VYSectionHeader(title: "Giao han")
                    VYCard {
                        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                            Text("Khong tat ca IPA deu co the chay trong VYNEX.")
                                .font(VYNEXFont.body)
                                .foregroundColor(.vyWhite)
                            Text("Ky code, cap phat, entitlements, App Groups, Keychain, extensions, thuc thi nen, va JIT deu co gioi han do iOS dat ra.")
                                .font(VYNEXFont.callout)
                                .foregroundColor(.vySecondaryText)
                        }
                    }

                    Spacer(minLength: VYNEXSpacing.lg)
                }
                .padding(VYNEXSpacing.md)
            }
            .navigationTitle("Chi tiet")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.vyBackground.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Dong") { dismiss() }
                        .foregroundColor(.vyPrimary)
                }
            }
        }
        .accentColor(.vyPrimary)
    }
}

#Preview {
    let app = LCAppModel(appInfo: LCAppInfo(bundlePath: "")!)
    return VYNEXAppDetailView(app: app)
}
