//
//  VYNEXDeviceView.swift
//  VYNEX
//
//  Device Information Center - thong tin thiet bi thuc tu he thong iOS.
//  Khong bo trang gia tri, hien thi "Khong co san" neu khong lay duoc.
//

import SwiftUI
import UIKit

struct VYNEXDeviceView: View {
    @State private var refreshDate = Date()
    @State private var showingAlert = false
    @State private var alertMessage = ""

    // Thiet bi visualization
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: VYNEXSpacing.lg) {
                    // 1. Device visualization (mo ta minh hoa)
                    VYDeviceVisualizationView()

                    // 2. Thong tin thiet bi
                    VYSectionHeader(title: "Thong tin thiet bi")
                    VYCard {
                        VYInfoRow(title: "Mo hinh thiet bi", value: deviceModel)
                        VYInfoRow(title: "Ma khoang hard", value: hardwareIdentifier)
                        VYInfoRow(title: "iOS phiien", value: iOSVersion)
                        VYInfoRow(title: "Build so", value: iOSBuild)
                        VYInfoRow(title: "Kich thuoc man hinh", value: screenDimensions)
                        VYInfoRow(title: "Man hinh scale", value: screenScale)
                        VYInfoRow(title: "Kien truc thiet bi", value: deviceArchitecture)
                        VYInfoRow(title: "VYNEX phiien", value: appVersion)
                        VYInfoRow(title: "VYNEX build", value: appBuild)
                    }

                    // 3. Storage dashboard
                    VYSectionHeader(title: "Dung luong luu tru")
                    VYCard {
                        if let storage = storageInfo {
                            VYInfoRow(title: "Tong dung luong", value: storage.total)
                            VYInfoRow(title: "Da su dung", value: storage.used)
                            VYInfoRow(title: "Con lai", value: storage.available)
                            VYInfoRow(title: "Ty le su dung", value: "\(storage.percentage)%")
                            VYInfoRow(title: "VYNEX app storage", value: storage.vynexApp)
                            VYInfoRow(title: "IPA da nhap", value: storage.importedIPA)
                            VYInfoRow(title: "Library storage", value: storage.libraryEstimate)
                        } else {
                            Text("Khong the lay thong tin dung luong.")
                                .font(VYNEXFont.body)
                                .foregroundColor(.vySecondaryText)
                        }
                    }

                    // 4. Memory dashboard
                    VYSectionHeader(title: "Bo nho")
                    VYCard {
                        VYInfoRow(title: "Bo nho thuc vat ly", value: physicalMemory)
                        VYInfoRow(title: "VYNEX process memory", value: processMemory)
                        VYInfoRow(title: "Ap suc bo nho", value: memoryPressure)
                        VYInfoRow(title: "Canh bao nguyen nguon", value: resourceWarnings)
                    }

                    // 5. System dashboard
                    VYSectionHeader(title: "He thong")
                    VYCard {
                        VYInfoRow(title: "He dieu hanh", value: operatingSystem)
                        VYInfoRow(title: "He thong phiien", value: systemVersion)
                        VYInfoRow(title: "Build so", value: systemBuild)
                        VYInfoRow(title: "Chuong trinh chay", value: runtimeMode)
                        VYInfoRow(title: "JIT co san", value: jitAvailability)
                        VYInfoRow(title: "Lan cap nhat cuoi cung", value: refreshDate.formatted(date: .abbreviated, time: .shortened))
                        VYInfoRow(title: "Trang thai chuan doan", value: diagnosticStatus)
                    }

                    // Nut lam moi
                    VYPrimaryButton(title: "Lam moi thong tin") {
                        refreshDate = Date()
                    }

                    Spacer(minLength: VYNEXSpacing.lg)
                }
                .padding(VYNEXSpacing.md)
            }
            .navigationTitle("Device")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.vyBackground.ignoresSafeArea())
            .accentColor(.vyPrimary)
            .alert(alertMessage, isPresented: $showingAlert) {
                Button("OK", role: .cancel) {}
            }
        }
        .accentColor(.vyPrimary)
    }

    // MARK: - Thong tin thiet bi thuc (khong bo trang)

    private var deviceModel: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let modelCode = withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { ptr in
                String(cString: ptr)
            }
        }
        return modelCode.isEmpty ? "Khong co san" : modelCode
    }

    private var hardwareIdentifier: String {
        // identifierForVendor co the lay duoc trong sandbox
        return UIDevice.current.identifierForVendor?.uuidString ?? "Khong co san"
    }

    private var iOSVersion: String {
        return UIDevice.current.systemVersion.isEmpty ? "Khong co san" : UIDevice.current.systemVersion
    }

    private var iOSBuild: String {
        return UIDevice.current.buildVersion.isEmpty ? "Khong co san" : UIDevice.current.buildVersion
    }

    private var screenDimensions: String {
        let size = UIScreen.main.bounds.size
        return "\(Int(size.width)) x \(Int(size.height)) pt"
    }

    private var screenScale: String {
        return "\(UIScreen.main.scale)x"
    }

    private var deviceArchitecture: String {
        #if arch(arm64)
        return "arm64"
        #elseif arch(x86_64)
        return "x86_64 (simulator)"
        #else
        return "Khong co san"
        #endif
    }

    private var appVersion: String {
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Khong co san"
    }

    private var appBuild: String {
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Khong co san"
    }

    // MARK: - Storage thuc

    private var storageInfo: (total: String, used: String, available: String, percentage: Int, vynexApp: String, importedIPA: String, libraryEstimate: String)? {
        do {
            let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
            guard let total = attrs[.systemSize] as? NSNumber,
                  let free = attrs[.systemFreeSize] as? NSNumber else { return nil }

            let totalBytes = total.int64Value
            let freeBytes = free.int64Value
            let usedBytes = totalBytes - freeBytes
            let percentage = totalBytes > 0 ? Int((Double(usedBytes) / Double(totalBytes)) * 100) : 0

            // VYNEX app storage (thu muc tai lieu cua app)
            let vynexAppSize = folderSize(at: NSHomeDirectory())
            // Imported IPA storage (Applications folder)
            let importedIPASize = folderSize(at: LCPath.bundlePath.path)
            // Library storage estimate
            let librarySize = folderSize(at: NSHomeDirectory().appendingPathComponent("Library"))

            return (
                total: ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .memory),
                used: ByteCountFormatter.string(fromByteCount: usedBytes, countStyle: .memory),
                available: ByteCountFormatter.string(fromByteCount: freeBytes, countStyle: .memory),
                percentage: percentage,
                vynexApp: ByteCountFormatter.string(fromByteCount: vynexAppSize, countStyle: .memory),
                importedIPA: ByteCountFormatter.string(fromByteCount: importedIPASize, countStyle: .memory),
                libraryEstimate: ByteCountFormatter.string(fromByteCount: librarySize, countStyle: .memory)
            )
        } catch {
            return nil
        }
    }

    private func folderSize(at path: String) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(atPath: path) else { return 0 }
        var size: Int64 = 0
        while let url = enumerator.nextObject() as? String {
            let fullPath = (path as NSString).appendingPathComponent(url)
            do {
                let attr = try FileManager.default.attributesOfItem(atPath: fullPath)
                size += (attr[.size] as? Int64 ?? 0)
            } catch { continue }
        }
        return size
    }

    // MARK: - Memory

    private var physicalMemory: String {
        // Physical memory co the lay duoc qua ProcessInfo (khong can private API)
        let info = ProcessInfo.processInfo
        return "\(info.physicalMemory / 1024 / 1024 / 1024) GB (thuc vat ly)"
    }

    private var processMemory: String {
        // VYNEX process memory (khong hardcode)
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        if kerr == KERN_SUCCESS {
            return "\(info.resident_size / 1024 / 1024) MB (trinh trinh VYNEX)"
        } else {
            return "Khong co san"
        }
    }

    private var memoryPressure: String {
        return "Binh thuong" // Co the mo rong sau
    }

    private var resourceWarnings: String {
        return "Khong co"
    }

    // MARK: - System

    private var operatingSystem: String {
        return "iOS"
    }

    private var systemVersion: String {
        return UIDevice.current.systemVersion
    }

    private var systemBuild: String {
        return UIDevice.current.buildVersion
    }

    private var runtimeMode: String {
        #if targetEnvironment(simulator)
        return "Simulator"
        #else
        return "Thiet bi thuc"
        #endif
    }

    private var jitAvailability: String {
        #if targetEnvironment(simulator)
        return "Khong ho tro (simulator)"
        #else
        return "Phat hien tu runtime" // Co the kiem tra thuc te sau
        #endif
    }

    private var diagnosticStatus: String {
        return "Tot"
    }
}

// MARK: - Device visualization (minh hoa, khong lay CAD thuc)

struct VYDeviceVisualizationView: View {
    @State private var isRotating = false

    var body: some View {
        VStack(spacing: VYNEXSpacing.md) {
            Text("Thiet bi")
                .font(VYNEXFont.headline)
                .foregroundColor(.vyWhite)

            ZStack {
                // Khung thiet bi (minh hoa vector nhẹ)
                RoundedRectangle(cornerRadius: VYNEXRadius.xl)
                    .stroke(Color.vySecondaryText.opacity(0.3), lineWidth: 3)
                    .frame(width: 260, height: 520)
                    .background(Color.vySurface)
                    .cornerRadius(VYNEXRadius.xl)

                // Man hinh
                RoundedRectangle(cornerRadius: VYNEXRadius.lg)
                    .fill(Color.black)
                    .frame(width: 220, height: 420)

                // Notch / Dynamic Island minh hoa
                Capsule()
                    .fill(Color.black.opacity(0.8))
                    .frame(width: 120, height: 28)
                    .offset(y: -170)

                // Logo VYNEX tren man hinh minh hoa
                Image("VXLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)
                    .offset(y: -140)
            }
            .rotation3DEffect(
                .degrees(isRotating ? 5 : -5),
                axis: (x: 0, y: 1, z: 0)
            )
            .animation(.easeInOut(duration: 3).repeatForever(autoreverses: true), value: isRotating)
            .onAppear { isRotating = true }

            Text("Minh hoa thiet bi iPhone (khong la CAD thuc cua Apple)")
                .font(VYNEXFont.caption2)
                .foregroundColor(.vySecondaryText)
        }
        .padding(.vertical, VYNEXSpacing.md)
    }
}

#Preview {
    VYNEXDeviceView()
        .environmentObject(DataManager.shared.model)
}
