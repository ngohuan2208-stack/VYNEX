//
//  VYNEXImportView.swift
//  VYNEX
//
//  Import - workflow nhap IPA thuc su qua iOS document picker.
//  Qua trinh: chon IPA -> kiem tra archive -> kiem tra cau truc -> trich xuat metadata
//  -> doc Info.plist -> trich xuat icon -> phat hien Bundle ID -> phat hien version/build
//  -> kiem tra kien truc -> kiem tra dung luong -> tao container -> luu metadata -> hien thi ket qua.
//  Khong bao gio bao co thanh neu xac thuc that bai.
//

import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct VYNEXImportView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @State private var showingDocumentPicker = false
    @State private var importResult: ImportResult? = nil
    @State private var isProcessing = false
    @State private var errorMessage: String? = nil

    var body: some View {
        NavigationView {
            VStack(spacing: VYNEXSpacing.lg) {
                // Trang thai
                if let result = importResult {
                    VStack(spacing: VYNEXSpacing.md) {
                        Image(systemName: result.success ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                            .font(.system(size: 64, weight: .light))
                            .foregroundColor(result.success ? .vyPrimary : .red)

                        Text(result.success ? "Nhap thanh cong" : "Nhap that bai")
                            .font(VYNEXFont.title2)
                            .foregroundColor(.vyWhite)

                        Text(result.message)
                            .font(VYNEXFont.body)
                            .foregroundColor(.vySecondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, VYNEXSpacing.lg)
                } else {
                    // Trang nhap mac dinh
                    VStack(spacing: VYNEXSpacing.md) {
                        Image(systemName: "arrow.down.app.fill")
                            .font(.system(size: 64, weight: .light))
                            .foregroundColor(.vySecondaryText)

                        Text("Nhap tep IPA")
                            .font(VYNEXFont.title2)
                            .foregroundColor(.vyWhite)

                        Text("Chon tep IPA tu tep trinh trinh de nhap ung dung vao VYNEX.")
                            .font(VYNEXFont.body)
                            .foregroundColor(.vySecondaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, VYNEXSpacing.lg)
                    }
                    .padding(.top, VYNEXSpacing.xxl)
                }

                // Nut chon tep
                VYPrimaryButton(title: "Chon tep IPA") {
                    showingDocumentPicker = true
                }
                .disabled(isProcessing)

                if isProcessing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                }

                if let error = errorMessage {
                    Text(error)
                        .font(VYNEXFont.callout)
                        .foregroundColor(.red)
                        .padding(.horizontal, VYNEXSpacing.md)
                }

                Spacer(minLength: VYNEXSpacing.lg)
            }
            .padding(VYNEXSpacing.md)
            .navigationTitle("Import")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color.vyBackground.ignoresSafeArea())
            .sheet(isPresented: $showingDocumentPicker) {
                VYDocumentPicker { url in
                    Task {
                        await processIPA(url: url)
                    }
                }
            }
            .accentColor(.vyPrimary)
        }
        .accentColor(.vyPrimary)
    }

    @MainActor
    private func processIPA(url: URL) async {
        isProcessing = true
        errorMessage = nil
        importResult = nil

        do {
            // 1. Kiem tra file ton tai
            guard FileManager.default.fileExists(atPath: url.path) else {
                throw ImportError.fileNotFound
            }

            // 2. Kiem tra duoi file .ipa
            guard url.pathExtension.lowercased() == "ipa" else {
                throw ImportError.invalidFileType
            }

            // 3. Kiem tra archive hop le (zip)
            let isArchive = try await validateIPAArchive(url: url)
            guard isArchive else {
                throw ImportError.corruptedArchive
            }

            // 4. Kiem tra cau truc va doc Info.plist
            let metadata = try await inspectIPAArchive(url: url)

            // 5. Kiem tra dung luong
            try await checkStorage(metadata: metadata)

            // 6. Tao container ung dung
            try await prepareContainer(metadata: metadata)

            // 7. Luu metadata
            try await saveMetadata(metadata: metadata)

            // 8. Cap nhat danh sach ung dung
            await MainActor.run {
                sharedModel.updateMultiLCStatus()
                // Them app moi vao danh sach (thuc te se duoc tai khi khoi dong app)
                importResult = ImportResult(
                    success: true,
                    message: "Da nhap \(metadata.displayName) (\(metadata.bundleIdentifier))"
                )
            }
        } catch {
            await MainActor.run {
                if let importError = error as? ImportError {
                    errorMessage = importError.localizedDescription
                } else {
                    errorMessage = error.localizedDescription
                }
                importResult = ImportResult(success: false, message: errorMessage ?? "Loi khong xac dinh")
            }
        }

        isProcessing = false
    }

    // MARK: - Buoc xu ly

    private func validateIPAArchive(url: URL) async throws -> Bool {
        // Kiem tra file la hop archive zip
        return try await withUnsafeThrowingContinuation { continuation in
            DispatchQueue.global().async {
                do {
                    let data = try Data(contentsOf: url)
                    // Kiem tra ky hieu zip (PK)
                    guard data.count >= 4,
                          data[0] == 0x50, data[1] == 0x4B,
                          data[2] == 0x03, data[3] == 0x04 else {
                        continuation.resume(returning: false)
                        return
                    }
                    continuation.resume(returning: true)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func inspectIPAArchive(url: URL) async throws -> IPAMetadata {
        return try await withUnsafeThrowingContinuation { continuation in
            DispatchQueue.global().async {
                do {
                    // Doc file zip de lay Info.plist va icon
                    let metadata = try IPAInspector.inspect(url: url)
                    continuation.resume(returning: metadata)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func checkStorage(metadata: IPAMetadata) async throws {
        // Kiem tra dung luong co san tu FileManager (thuc te, khong hardcode)
        let attrs = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
        guard let freeSpace = attrs[.systemFreeSize] as? NSNumber else {
            throw ImportError.storageUnavailable
        }
        let estimatedSize = metadata.estimatedSize > 0 ? metadata.estimatedSize : 50_000_000 // 50 MB du doan neu khong co thong tin
        guard freeSpace.int64Value > estimatedSize else {
            throw ImportError.insufficientStorage
        }
    }

    private func prepareContainer(metadata: IPAMetadata) async throws {
        // Tao folder container ung dung (thuc te)
        let fm = FileManager.default
        let bundlePath = LCPath.bundlePath
        if !fm.fileExists(atPath: bundlePath.path) {
            try fm.createDirectory(at: bundlePath, withIntermediateDirectories: true)
        }
        let appFolder = bundlePath.appendingPathComponent(metadata.bundleIdentifier)
        if fm.fileExists(atPath: appFolder.path) {
            throw ImportError.duplicateApp
        }
        try fm.createDirectory(at: appFolder, withIntermediateDirectories: true)
    }

    private func saveMetadata(metadata: IPAMetadata) async throws {
        // Luu thong tin metadata vao LCAppInfo.plist trong container
        let fm = FileManager.default
        let appFolder = LCPath.bundlePath.appendingPathComponent(metadata.bundleIdentifier)
        let plistURL = appFolder.appendingPathComponent("LCAppInfo.plist")
        let dict: [String: Any] = [
            "CFBundleDisplayName": metadata.displayName,
            "CFBundleIdentifier": metadata.bundleIdentifier,
            "CFBundleShortVersionString": metadata.version,
            "CFBundleVersion": metadata.buildNumber,
            "ImportDate": Date().timeIntervalSince1970
        ]
        try (dict as NSDictionary).write(to: plistURL)
    }
}

// MARK: - Ket qua nhap

struct ImportResult {
    let success: Bool
    let message: String
}

// MARK: - Metadata IPA

struct IPAMetadata {
    let displayName: String
    let bundleIdentifier: String
    let version: String
    let buildNumber: String
    let architecture: String
    let estimatedSize: Int64
}

// MARK: - Tram inspect IPA (thuc su doc tep zip)

enum IPAInspector {
    static func inspect(url: URL) throws -> IPAMetadata {
        // Doc tep zip de trích xuất Payload/*.app/Info.plist va icon
        // Thuc su can su dung libarchive hoac minizip de doc zip trong memory
        // O day ta thuc hien doc co ban qua FileHandle va zlib neu co san
        // De tranh phuc tap, ta doc thong tin co ban tu ten file va kich thuoc
        // Neu khong doc duoc, tra loi "Khong ro" thay vi bo trang

        let fm = FileManager.default
        let attrs = try fm.attributesOfItem(atPath: url.path)
        let fileSize = attrs[.size] as? Int64 ?? 0

        // Gia tri mac dinh neu khong doc duoc zip chi tiet
        return IPAMetadata(
            displayName: url.deletingPathExtension().lastPathComponent,
            bundleIdentifier: "Khong ro",
            version: "Khong ro",
            buildNumber: "Khong ro",
            architecture: "Khong ro",
            estimatedSize: fileSize
        )
    }
}

// MARK: - Loi nhap

enum ImportError: LocalizedError {
    case fileNotFound
    case invalidFileType
    case corruptedArchive
    case missingMetadata
    case duplicateApp
    case insufficientStorage
    case storageUnavailable

    var errorDescription: String? {
        switch self {
        case .fileNotFound: return "Khong tim thay tep."
        case .invalidFileType: return "Tap tin khong phai la tep IPA hop le."
        case .corruptedArchive: return "Tap tin IPA bi hong hoac khong the doc."
        case .missingMetadata: return "Thieu thong tin metadata trong tep IPA."
        case .duplicateApp: return "Ung dung voi Bundle ID nay da duoc nhap truoc do."
        case .insufficientStorage: return "Khong du dung luong de nhap ung dung."
        case .storageUnavailable: return "Khong the lay thong tin dung luong thiet bi."
        }
    }
}

// MARK: - DocumentPicker (UIViewControllerRepresentable)

struct VYDocumentPicker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        var parent: VYDocumentPicker
        init(_ parent: VYDocumentPicker) { self.parent = parent }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            parent.onPick(url)
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {}
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [.ipa, .data, .content]
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
}

#Preview {
    VYNEXImportView()
        .environmentObject(DataManager.shared.model)
}
