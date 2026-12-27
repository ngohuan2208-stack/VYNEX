//
//  VYNEXImportView.swift
//  VYNEX
//
//  Real IPA import pipeline using native UIDocumentPickerViewController,
//  ZIP header verification, libarchive extraction, Info.plist & Mach-O
//  inspection, real storage check, duplicate handling, and container install.
//

import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct VYNEXImportView: View {
    @EnvironmentObject var sharedModel: SharedModel
    @EnvironmentObject var runtimeService: VYNEXRuntimeService
    @EnvironmentObject var deviceService: VYNEXDeviceInfoService

    @State private var showingDocumentPicker = false
    @State private var isProcessing = false
    @State private var progressValue: Double = 0
    @State private var progressStatus: String = ""
    @State private var activeTask: Task<Void, Never>?

    @State private var stagedIPA: VYNEXStagedIPA?
    @State private var duplicateMatches: [LCAppModel] = []
    @State private var completedImport: VYNEXImportCompletion?
    @State private var errorMessage: String?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: VYNEXSpacing.lg) {
                    pickerHeaderCard

                    if isProcessing {
                        progressCard
                    }

                    if let errorMessage {
                        errorCard(message: errorMessage)
                    }

                    if let staged = stagedIPA {
                        stagedPreviewCard(staged: staged)
                    }

                    if let completed = completedImport {
                        completionCard(result: completed)
                    }

                    workflowChecklistCard
                }
                .padding(VYNEXSpacing.md)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            }
            .background(Color.vyBackground.ignoresSafeArea())
            .navigationTitle(VYNEXL10n.t("Import", vi: "Nhập IPA"))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingDocumentPicker) {
                VYIPADocumentPicker { url in
                    startInspection(url: url)
                }
            }
            .onChange(of: sharedModel.deepLink) { link in
                guard sharedModel.selectedVynexTab == .importTab,
                      let link, link.isFileURL else { return }
                sharedModel.deepLink = nil
                startInspection(url: link)
            }
            .onDisappear {
                if !isProcessing {
                    VYNEXIPAParser.cleanupStaging(stagedIPA)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - Picker Header

    private var pickerHeaderCard: some View {
        VYCard {
            VStack(spacing: VYNEXSpacing.md) {
                Image(systemName: "arrow.down.doc.fill")
                    .font(.system(size: 42, weight: .light))
                    .foregroundColor(.vyPrimary)

                VStack(spacing: 4) {
                    Text(VYNEXL10n.t("Import IPA Package", vi: "Nhập gói ứng dụng IPA"))
                        .font(VYNEXFont.title3)
                        .foregroundColor(.vyTextPrimary)
                    Text(VYNEXL10n.t("Select a decrypted .ipa or .tipa archive from Files to validate its structure, inspect executable metadata, and install into an isolated VYNEX container.", vi: "Chọn tệp .ipa hoặc .tipa đã giải mã từ Tệp để kiểm tra cấu trúc, đọc metadata và cài vào container cô lập của VYNEX."))
                        .font(VYNEXFont.footnote)
                        .foregroundColor(.vySecondaryText)
                        .multilineTextAlignment(.center)
                }

                VYPrimaryButton(
                    title: isProcessing ? "Inspecting Archive…" : "Select IPA File",
                    systemImage: "folder.badge.plus",
                    isLoading: isProcessing
                ) {
                    showingDocumentPicker = true
                }
                .disabled(isProcessing)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Live Progress

    private var progressCard: some View {
        VYCard {
            VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                HStack {
                    Text(progressStatus.isEmpty ? "Processing…" : progressStatus)
                        .font(VYNEXFont.subheadline)
                        .foregroundColor(.vyTextPrimary)
                    Spacer()
                    Text("\(Int(progressValue * 100))%")
                        .font(VYNEXFont.monoCaption)
                        .foregroundColor(.vyPrimary)
                }
                VYProgressBar(fraction: progressValue)
                Button("Cancel Operation") {
                    activeTask?.cancel()
                    activeTask = nil
                    isProcessing = false
                    VYNEXIPAParser.cleanupStaging(stagedIPA)
                    stagedIPA = nil
                    errorMessage = VYNEXImportError.cancelled.localizedDescription
                }
                .font(VYNEXFont.footnote.weight(.semibold))
                .foregroundColor(.vyDanger)
            }
        }
    }

    // MARK: - Error Card

    private func errorCard(message: String) -> some View {
        VYCard {
            HStack(alignment: .top, spacing: VYNEXSpacing.sm) {
                Image(systemName: "xmark.octagon.fill")
                    .foregroundColor(.vyDanger)
                    .font(.system(size: 20))
                VStack(alignment: .leading, spacing: 4) {
                    Text(VYNEXL10n.t("Validation / Import Failed", vi: "Kiểm định / Nhập IPA thất bại"))
                        .font(VYNEXFont.headline)
                        .foregroundColor(.vyDanger)
                    Text(message)
                        .font(VYNEXFont.footnote)
                        .foregroundColor(.vyTextPrimary)
                }
            }
        }
    }

    // MARK: - Staged IPA Metadata Preview

    private func stagedPreviewCard(staged: VYNEXStagedIPA) -> some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Extracted Package Metadata", vi: "Thông tin gói IPA"))
            VYCard {
                VStack(alignment: .leading, spacing: VYNEXSpacing.md) {
                    HStack(spacing: VYNEXSpacing.md) {
                        VYAppIconView(image: staged.iconImage, size: 60)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(staged.displayName)
                                .font(VYNEXFont.title3)
                                .foregroundColor(.vyTextPrimary)
                            Text(staged.bundleIdentifier)
                                .font(VYNEXFont.monoCaption)
                                .foregroundColor(.vySecondaryText)
                            Text("Version \(staged.version) (Build \(staged.buildNumber))")
                                .font(VYNEXFont.caption)
                                .foregroundColor(.vySecondaryText)
                        }
                    }

                    Divider().background(Color.vyBorder)

                    VStack(spacing: 2) {
                        VYInfoRow(title: "Architectures", value: staged.architectures.isEmpty ? "Unavailable" : staged.architectures.joined(separator: ", "), isMonospaced: true)
                        VYInfoRow(title: "Minimum iOS", value: staged.minimumOSVersion)
                        VYInfoRow(title: "FairPlay Encrypted", value: staged.isEncrypted ? "Yes (Unsupported)" : "No")
                        VYInfoRow(title: "Archive Size", value: VYNEXStorageCalculator.formatBytes(staged.archiveSizeBytes))
                        VYInfoRow(title: "Extracted Bundle", value: VYNEXStorageCalculator.formatBytes(staged.extractedSizeBytes))
                        VYInfoRow(title: "Available Storage", value: VYNEXStorageCalculator.formatBytes(staged.availableStorageBytes))
                    }

                    if !staged.warnings.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(staged.warnings, id: \.self) { warning in
                                HStack(alignment: .top, spacing: 6) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundColor(.vyWarning)
                                        .font(.system(size: 13))
                                    Text(warning)
                                        .font(VYNEXFont.caption)
                                        .foregroundColor(.vyWarning)
                                }
                            }
                        }
                        .padding(VYNEXSpacing.sm)
                        .background(Color.vyWarning.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: VYNEXRadius.sm, style: .continuous))
                    }

                    if !duplicateMatches.isEmpty {
                        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                            Text(VYNEXL10n.t("Duplicate Bundle ID Detected", vi: "Phát hiện trùng Bundle ID"))
                                .font(VYNEXFont.subheadline.weight(.semibold))
                                .foregroundColor(.vyWarning)
                            Text("'\(staged.bundleIdentifier)' is already imported (\(duplicateMatches.count) existing copy). Choose how to proceed:")
                                .font(VYNEXFont.caption)
                                .foregroundColor(.vySecondaryText)

                            if let firstExisting = duplicateMatches.first {
                                VYPrimaryButton(title: "Replace Existing (\(firstExisting.appInfo.relativeBundlePath ?? firstExisting.displayName))", systemImage: "arrow.triangle.2.circlepath") {
                                    commitStaged(staged: staged, resolution: .replace(firstExisting))
                                }
                            }
                            VYOutlineButton(title: "Install as Additional Copy", systemImage: "plus.square.on.square") {
                                commitStaged(staged: staged, resolution: .installAsNewCopy)
                            }
                            VYOutlineButton(title: "Discard", systemImage: "xmark", tint: .vyDanger) {
                                discardStaged()
                            }
                        }
                    } else {
                        HStack(spacing: VYNEXSpacing.sm) {
                            VYOutlineButton(title: "Discard", systemImage: "xmark", tint: .vySecondaryText) {
                                discardStaged()
                            }
                            VYPrimaryButton(title: "Install into VYNEX", systemImage: "checkmark.circle.fill") {
                                commitStaged(staged: staged, resolution: nil)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Completion Card

    private func completionCard(result: VYNEXImportCompletion) -> some View {
        VYCard {
            VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
                HStack(spacing: VYNEXSpacing.sm) {
                    Image(systemName: result.signingWarning == nil ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(result.signingWarning == nil ? .vySuccess : .vyWarning)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(VYNEXL10n.t("Import Complete", vi: "Nhập IPA hoàn tất"))
                            .font(VYNEXFont.headline)
                            .foregroundColor(.vyTextPrimary)
                        Text("\(result.appModel.displayName) (\(result.appModel.bundleIdentifier))")
                            .font(VYNEXFont.caption)
                            .foregroundColor(.vySecondaryText)
                    }
                }

                if let warning = result.signingWarning {
                    Text(warning)
                        .font(VYNEXFont.caption)
                        .foregroundColor(.vyWarning)
                }

                VYOutlineButton(title: "View in Library", systemImage: "square.grid.2x2") {
                    sharedModel.selectedVynexTab = .library
                }
            }
        }
    }

    // MARK: - Pipeline Checklist

    private var workflowChecklistCard: some View {
        VStack(alignment: .leading, spacing: VYNEXSpacing.sm) {
            VYSectionHeader(title: VYNEXL10n.t("Validation Pipeline", vi: "Quy trình kiểm định"))
            VYCard {
                VStack(alignment: .leading, spacing: 6) {
                    pipelineStep(1, "Verify file type and ZIP/IPA archive header")
                    pipelineStep(2, "Check real available device storage before unpacking")
                    pipelineStep(3, "Extract Payload/*.app into isolated temporary staging")
                    pipelineStep(4, "Parse Info.plist metadata and extract bundle icon")
                    pipelineStep(5, "Inspect Mach-O CPU architectures and FairPlay status")
                    pipelineStep(6, "Detect duplicates, install container, and save metadata")
                }
            }
        }
    }

    private func pipelineStep(_ number: Int, _ text: String) -> some View {
        HStack(spacing: VYNEXSpacing.sm) {
            Text("\(number)")
                .font(VYNEXFont.caption2.weight(.bold))
                .foregroundColor(.vyPrimary)
                .frame(width: 20, height: 20)
                .background(Color.vyPrimary.opacity(0.15))
                .clipShape(Circle())
            Text(text)
                .font(VYNEXFont.footnote)
                .foregroundColor(.vySecondaryText)
        }
    }

    // MARK: - Actions

    private func startInspection(url: URL) {
        activeTask?.cancel()
        VYNEXIPAParser.cleanupStaging(stagedIPA)
        stagedIPA = nil
        duplicateMatches = []
        completedImport = nil
        errorMessage = nil
        isProcessing = true
        progressValue = 0.02
        progressStatus = "Starting IPA inspection…"

        activeTask = Task {
            do {
                let staged = try await VYNEXIPAParser.stageAndInspect(ipaURL: url) { progress, status in
                    Task { @MainActor in
                        self.progressValue = progress
                        self.progressStatus = status
                    }
                }
                guard !Task.isCancelled else {
                    VYNEXIPAParser.cleanupStaging(staged)
                    return
                }
                let matches = (sharedModel.apps + sharedModel.hiddenApps).filter {
                    $0.bundleIdentifier == staged.bundleIdentifier
                }
                self.stagedIPA = staged
                self.duplicateMatches = matches
                self.isProcessing = false
            } catch {
                self.isProcessing = false
                if error is CancellationError {
                    self.errorMessage = VYNEXImportError.cancelled.localizedDescription
                } else {
                    self.errorMessage = error.localizedDescription
                    runtimeService.recordActivity(
                        kind: .error,
                        title: "IPA inspection failed",
                        detail: error.localizedDescription
                    )
                }
            }
        }
    }

    private func commitStaged(staged: VYNEXStagedIPA, resolution: VYNEXDuplicateResolution?) {
        isProcessing = true
        errorMessage = nil
        progressValue = 0.1
        progressStatus = "Installing application…"

        activeTask = Task {
            do {
                let result = try await VYNEXIPAParser.commitImport(
                    staged: staged,
                    duplicateResolution: resolution,
                    sharedModel: sharedModel
                ) { progress, status in
                    self.progressValue = progress
                    self.progressStatus = status
                }
                self.stagedIPA = nil
                self.duplicateMatches = []
                self.completedImport = result
                self.isProcessing = false
                deviceService.refreshAll()
            } catch {
                self.isProcessing = false
                self.errorMessage = error.localizedDescription
                runtimeService.recordActivity(
                    kind: .error,
                    title: "IPA installation failed",
                    detail: error.localizedDescription
                )
            }
        }
    }

    private func discardStaged() {
        VYNEXIPAParser.cleanupStaging(stagedIPA)
        stagedIPA = nil
        duplicateMatches = []
    }
}

// MARK: - Native iOS Document Picker

struct VYIPADocumentPicker: UIViewControllerRepresentable {
    var contentTypes: [UTType] = [.ipa, .tipa]
    var onPick: (URL) -> Void

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void
        init(onPick: @escaping (URL) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            onPick(url)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
}
