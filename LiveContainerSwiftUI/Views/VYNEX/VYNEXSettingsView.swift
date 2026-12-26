//
//  VYNEXSettingsView.swift
//  VYNEX
//
//  Settings - cau hinh ung dung va runtime.
//  Chi hien thi cac cau hinh thuc su, khong bo trang.
//

import SwiftUI

struct VYNEXSettingsView: View {
    @EnvironmentObject var sharedModel: SharedModel

    var body: some View {
        NavigationView {
            List {
                // Thong tin ung dung
                Section("VYNEX") {
                    HStack {
                        Text("Ten ung dung")
                        Spacer()
                        Text("VYNEX")
                            .foregroundColor(.vySecondaryText)
                    }
                    HStack {
                        Text("Bundle ID")
                        Spacer()
                        Text("com.vynex.app")
                            .font(.caption2)
                            .foregroundColor(.vySecondaryText)
                    }
                    HStack {
                        Text("Phiien")
                        Spacer()
                        Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Khong ro")
                            .foregroundColor(.vySecondaryText)
                    }
                }

                // Runtime
                Section("Chuong trinh chay") {
                    HStack {
                        Text("Che do chay")
                        Spacer()
                        Text(#if targetEnvironment(simulator) "Simulator" #else "Thiet bi thuc" #endif)
                            .foregroundColor(.vySecondaryText)
                    }
                    HStack {
                        Text("JIT")
                        Spacer()
                        Text("Phat hien tu runtime")
                            .foregroundColor(.vySecondaryText)
                    }
                    HStack {
                        Text("URL scheme chinh")
                        Spacer()
                        Text("vynex")
                            .font(.caption2)
                            .foregroundColor(.vySecondaryText)
                    }
                }

                // Du lieu ung dung
                Section("Du lieu ung dung") {
                    NavigationLink("Quan ly container") {
                        Text("Quan ly container (sap bo sung)")
                            .foregroundColor(.vySecondaryText)
                    }
                    NavigationLink("Sao luu & khoi phuc") {
                        Text("Sao luu & khoi phuc (sap bo sung)")
                            .foregroundColor(.vySecondaryText)
                    }
                }

                // Ve VYNEX
                Section("Ve") {
                    Button {
                        // Mo About
                    } label: {
                        Text("Ve VYNEX")
                    }
                    Button {
                        // Open source
                    } label: {
                        Text("Nguon mo & giay phep")
                    }
                }

                // Cai bao mat
                Section("Bao mat") {
                    Toggle("Yeu cau xac thuc de mo khoa", isOn: .constant(false))
                    Toggle("An ung dung", isOn: .constant(false))
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.vyBackground.ignoresSafeArea())
            .accentColor(.vyPrimary)
        }
        .accentColor(.vyPrimary)
    }
}

#Preview {
    VYNEXSettingsView()
        .environmentObject(DataManager.shared.model)
}
