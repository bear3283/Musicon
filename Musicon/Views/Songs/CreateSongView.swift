//
//  CreateSongView.swift
//  Musicon
//
//  Extracted from SongListView.swift
//  Create new song form with sections, sheet music, and metadata
//

import SwiftUI
import SwiftData
import PhotosUI
import PDFKit

struct CreateSongView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var key = "C"
    @State private var tempo = 100
    @State private var timeSignature = "4/4"
    @State private var youtubeLink = ""

    // 곡 구조
    @State private var sections: [TempSection] = []
    @State private var isEditingStructure = false

    // 악보
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var sheetMusicImages: [Data] = []
    @State private var showFileImporter = false
    @State private var isLoadingImages = false
    @State private var isLoadingFiles = false
    @State private var showingImageLimitError = false

    // 메모
    @State private var notes = ""
    @FocusState private var isNotesFocused: Bool

    @State private var showingValidationError = false
    @State private var validationErrorMessage = ""

    // 태그 & 폴더 (Phase 1-2)
    @State private var selectedTags: [Tag] = []
    @State private var selectedFolder: Folder?
    @State private var showingTagSelection = false
    @State private var showingFolderSelection = false

    // SwiftData 쿼리
    @Query private var sectionDefaults: [SectionDefault]
    @Query private var customSections: [CustomSectionType]
    @Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]

    let keys = [
        "C", "C#", "Db", "D", "D#", "Eb", "E", "F", "F#", "Gb", "G", "G#", "Ab", "A", "A#", "Bb", "B"
    ]
    let tempoOptions = Array(stride(from: 40, through: 200, by: 1))
    let timeSignatures = ["4/4", "3/4", "6/8", "2/4", "5/4", "7/8", "12/8"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    // 기본 정보
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text(LocalizedString.musicBasicInfo.localized)
                            .font(.titleMedium)

                        TextField(LocalizedString.songTitlePlaceholder.localized, text: $title)
                            .textFieldStyle(.roundedBorder)
                            .accessibilityLabel(LocalizedString.a11ySongTitle.localized)
                            .accessibilityHint(LocalizedString.a11ySongTitleHint.localized)
                    }

                    Divider()

                    // 음악 정보
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text(LocalizedString.musicInfo.localized)
                            .font(.titleMedium)

                        HStack(spacing: 0) {
                            VStack(spacing: Spacing.xs) {
                                Text(LocalizedString.musicKey.localized)
                                    .font(.labelSmall)
                                    .foregroundStyle(.secondary)

                                Picker(LocalizedString.musicKey.localized, selection: $key) {
                                    ForEach(keys, id: \.self) { keyOption in
                                        Text(keyOption).tag(keyOption)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .labelsHidden()
                                .accessibilityLabel(LocalizedString.a11ySongInfoKey.localized)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: Spacing.xs) {
                                Text(LocalizedString.musicTempo.localized)
                                    .font(.labelSmall)
                                    .foregroundStyle(.secondary)

                                Picker(LocalizedString.musicTempo.localized, selection: $tempo) {
                                    ForEach(tempoOptions, id: \.self) { bpm in
                                        Text("\(bpm)").tag(bpm)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .labelsHidden()
                                .accessibilityLabel(LocalizedString.a11ySongInfoTempo.localized)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: Spacing.xs) {
                                Text(LocalizedString.musicTimeSignature.localized)
                                    .font(.labelSmall)
                                    .foregroundStyle(.secondary)

                                Picker(LocalizedString.musicTimeSignature.localized, selection: $timeSignature) {
                                    ForEach(timeSignatures, id: \.self) { signature in
                                        Text(signature).tag(signature)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .labelsHidden()
                                .accessibilityLabel(LocalizedString.a11ySongInfoTimeSignature.localized)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .frame(height: 120)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                    }

                    Divider()

                    // YouTube 링크
                    VStack(alignment: .leading, spacing: Spacing.md) {
                        Text(LocalizedString.songYoutubeLink.localized)
                            .font(.titleMedium)

                        TextField(LocalizedString.songYoutubePlaceholder.localized, text: $youtubeLink)
                            .keyboardType(.URL)
                            .autocapitalization(.none)
                            .textFieldStyle(.roundedBorder)
                    }

                    Divider()

                    // 태그 & 폴더 섹션
                    tagAndFolderSection

                    Divider()

                    // 곡 구조
                    CreateSongStructureSection(sections: $sections, isEditing: $isEditingStructure)

                    Divider()

                    // 악보
                    sheetMusicSection

                    Divider()

                    // 메모
                    notesSection
                }
                .padding()
            }
            .navigationTitle(LocalizedString.songsAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSong()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.textTertiary : Color.accentGold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityHint(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? LocalizedString.a11ySetlistItemAddDisabled.localized : LocalizedString.a11ySetlistItemAddEnabled.localized)
                }
            }
            .alert(LocalizedString.alertValidationTitle.localized, isPresented: $showingValidationError) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
            } message: {
                Text(validationErrorMessage)
            }
            .sheet(isPresented: $showingTagSelection) {
                TagSelectionSheet(selectedTags: $selectedTags)
            }
            .sheet(isPresented: $showingFolderSelection) {
                FolderSelectionSheet(selectedFolder: $selectedFolder)
            }
        }
    }

    // MARK: - Tag & Folder Section

    var tagAndFolderSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.songClassify.localized)
                .font(.titleMedium)

            // 태그 선택
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text(LocalizedString.songTagLabel.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                Button {
                    showingTagSelection = true
                } label: {
                    HStack {
                        if selectedTags.isEmpty {
                            Text(LocalizedString.songTagAdd.localized)
                                .font(.bodyMedium)
                                .foregroundStyle(Color.textTertiary)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(selectedTags) { tag in
                                        TagChip(tag: tag, showRemoveButton: false)
                                    }
                                }
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .padding(Spacing.md)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
                .buttonStyle(.plain)
            }

            // 폴더 선택
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text(LocalizedString.folderSelectFolder.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                Button {
                    showingFolderSelection = true
                } label: {
                    HStack {
                        if let folder = selectedFolder {
                            HStack(spacing: 6) {
                                Image(systemName: folder.iconName)
                                    .font(.caption)
                                    .foregroundStyle(Color(hex: folder.colorHex) ?? Color.accentGold)
                                Text(folder.name)
                                    .font(.bodyMedium)
                                    .foregroundStyle(Color.textPrimary)
                            }
                        } else {
                            Text(LocalizedString.folderNoParent.localized)
                                .font(.bodyMedium)
                                .foregroundStyle(Color.textTertiary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .padding(Spacing.md)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Section Views

    var sheetMusicSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.songSheetMusic.localized)
                .font(.titleMedium)

            if sheetMusicImages.isEmpty {
                VStack(spacing: Spacing.md) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.songSheetMusicEmpty.localized)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.lg)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.md) {
                        ForEach(Array(sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                            if let uiImage = UIImage(data: imageData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: DeviceType.isIPad ? 600 : 400)
                                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                                    .overlay(alignment: .topTrailing) {
                                        Button {
                                            sheetMusicImages.remove(at: index)
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(.white)
                                                .background(
                                                    Circle()
                                                        .fill(.red)
                                                        .frame(width: 20, height: 20)
                                                )
                                        }
                                        .padding(8)
                                    }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }

            // 악보 추가 버튼들
            HStack(spacing: Spacing.md) {
                // 사진 라이브러리 버튼
                PhotosPicker(
                    selection: $selectedItems,
                    maxSelectionCount: 10,
                    matching: .images
                ) {
                    HStack {
                        if isLoadingImages {
                            ProgressView()
                                .progressViewStyle(.circular)
                            Text(LocalizedString.songSheetMusicLoading.localized)
                        } else {
                            Image(systemName: "photo")
                            Text(LocalizedString.photoSelectFrom.localized)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentGold.opacity(0.1))
                    .foregroundStyle(Color.accentGold)
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
                .disabled(isLoadingImages)
                .buttonStyle(.plain)
                .accessibilityLabel(isLoadingImages ? LocalizedString.songSheetMusicLoading.localized : LocalizedString.photoSelectFrom.localized)
                .accessibilityHint(isLoadingImages ? LocalizedString.songSheetMusicLoadingHint.localized : LocalizedString.songSheetMusicPhotoHint.localized)

                // 파일 선택 버튼 (이미지 + PDF 지원)
                Button {
                    showFileImporter = true
                } label: {
                    HStack {
                        if isLoadingFiles {
                            ProgressView()
                                .progressViewStyle(.circular)
                            Text(LocalizedString.songSheetMusicLoading.localized)
                        } else {
                            Image(systemName: "doc")
                            Text(LocalizedString.photoFileSelect.localized)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentGold.opacity(0.1))
                    .foregroundStyle(Color.accentGold)
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
                .disabled(isLoadingFiles)
                .accessibilityLabel(isLoadingFiles ? LocalizedString.songSheetMusicLoading.localized : LocalizedString.photoFileSelect.localized)
                .accessibilityHint(LocalizedString.songSheetMusicFileHint.localized)
            }
        }
        .onChange(of: selectedItems) { _, newItems in
            if !newItems.isEmpty {
                Task {
                    await loadImagesFromPhotos(from: newItems)
                }
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.image, .pdf],
            allowsMultipleSelection: true
        ) { result in
            Task {
                await loadImagesFromFiles(result: result)
            }
        }
        .alert(LocalizedString.alertImageLimitTitle.localized, isPresented: $showingImageLimitError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertImageLimitMessage.localized)
        }
    }

    var notesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.songNotes.localized)
                .font(.titleMedium)

            TextEditor(text: $notes)
                .frame(minHeight: 100)
                .padding(Spacing.sm)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                .overlay(
                    RoundedRectangle(cornerRadius: CornerRadius.small)
                        .stroke(Color(.systemGray4), lineWidth: 0.5)
                )
                .focused($isNotesFocused)
        }
    }

    // MARK: - Functions

    private func loadImagesFromFiles(result: Result<[URL], Error>) async {
        guard let urls = try? result.get() else { return }

        await MainActor.run {
            isLoadingFiles = true
        }

        for url in urls {
            let currentCount = await MainActor.run { sheetMusicImages.count }
            if currentCount >= 10 {
                await MainActor.run { showingImageLimitError = true }
                break
            }

            // startAccessingSecurityScopedResource: returns false when no scope needed — proceed anyway
            let needsScope = url.startAccessingSecurityScopedResource()

            if url.pathExtension.lowercased() == "pdf" {
                let pdfImages = convertPDFToImages(url: url)
                for imageData in pdfImages {
                    let count = await MainActor.run { sheetMusicImages.count }
                    if count >= 10 {
                        await MainActor.run { showingImageLimitError = true }
                        break
                    }
                    await MainActor.run { sheetMusicImages.append(imageData) }
                }
            } else {
                if let data = try? Data(contentsOf: url) {
                    await MainActor.run { sheetMusicImages.append(data) }
                }
            }

            if needsScope { url.stopAccessingSecurityScopedResource() }
        }

        await MainActor.run {
            isLoadingFiles = false
        }
    }

    private func convertPDFToImages(url: URL) -> [Data] {
        guard let document = PDFDocument(url: url) else { return [] }
        var images: [Data] = []
        let scale: CGFloat = 2.0

        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            let pageRect = page.bounds(for: .mediaBox)
            let scaledSize = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)
            let renderer = UIGraphicsImageRenderer(size: scaledSize)
            let image = renderer.image { ctx in
                UIColor.white.setFill()
                ctx.fill(CGRect(origin: .zero, size: scaledSize))
                ctx.cgContext.translateBy(x: 0, y: scaledSize.height)
                ctx.cgContext.scaleBy(x: scale, y: -scale)
                page.draw(with: .mediaBox, to: ctx.cgContext)
            }
            if let jpegData = image.jpegData(compressionQuality: 0.85) {
                images.append(jpegData)
            }
        }
        return images
    }

    private func loadImagesFromPhotos(from items: [PhotosPickerItem]) async {
        await MainActor.run {
            isLoadingImages = true
        }

        for item in items {
            if sheetMusicImages.count >= 10 {
                await MainActor.run {
                    showingImageLimitError = true
                }
                break
            }

            if let data = try? await item.loadTransferable(type: Data.self) {
                await MainActor.run {
                    sheetMusicImages.append(data)
                }
            }
        }

        await MainActor.run {
            selectedItems = []
            isLoadingImages = false
        }
    }

    private func addSong() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            validationErrorMessage = LocalizedString.alertValidationEmptyTitle.localized
            showingValidationError = true
            return
        }

        let trimmedLink = youtubeLink.trimmingCharacters(in: .whitespacesAndNewlines)

        let song = Song(
            title: trimmedTitle,
            tempo: tempo,
            key: key,
            timeSignature: timeSignature,
            youtubeLink: trimmedLink.isEmpty ? nil : trimmedLink
        )

        // 섹션 추가
        let sortedSections = sections.sorted { $0.order < $1.order }
        if !sortedSections.isEmpty {
            if song.sections == nil {
                song.sections = []
            }

            for tempSection in sortedSections {
                let section = SongSection(
                    type: tempSection.type,
                    order: tempSection.order,
                    customLabel: tempSection.customLabel,
                    customName: tempSection.customName
                )
                section.song = song
                song.sections?.append(section)
                modelContext.insert(section)
            }
        }

        // 악보 추가
        song.sheetMusicImages = sheetMusicImages

        // 메모 추가
        if !notes.isEmpty {
            song.notes = notes
        }

        // 태그 추가 (Phase 1)
        if !selectedTags.isEmpty {
            song.tags = selectedTags
            for tag in selectedTags {
                tag.updateUsageCount()
            }
        }

        // 폴더 추가 (Phase 2)
        song.folder = selectedFolder

        do {
            try song.validate()
            modelContext.insert(song)
            dismiss()
        } catch let error as ValidationError {
            validationErrorMessage = error.errorDescription ?? LocalizedString.alertValidationUnknown.localized
            showingValidationError = true
        } catch {
            validationErrorMessage = LocalizedString.alertValidationUnknown.localized
            showingValidationError = true
        }
    }
}

// MARK: - Create Section View

struct CreateSectionView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var sections: [TempSection]

    @State private var customName: String = ""
    @State private var customLabel: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.sectionCustomName.localized) {
                    TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                        .autocapitalization(.none)
                }

                Section {
                    TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionLabel.localized)
                } footer: {
                    Text(LocalizedString.sectionLabelInputFooter.localized)
                }

                Section {
                    HStack {
                        Text(LocalizedString.sectionPreviewName.localized)
                        Spacer()
                        Text(previewLabel)
                            .font(.headline)
                            .foregroundStyle(Color.accentGold)
                    }
                } header: {
                    Text(LocalizedString.sectionPreview.localized)
                }
            }
            .navigationTitle(LocalizedString.sectionAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSection()
                    }
                }
            }
        }
    }

    private var previewLabel: String {
        let baseName = !customName.isEmpty ? customName : "Custom"
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func addSection() {
        let section = TempSection(
            type: .custom,
            order: sections.count,
            customLabel: customLabel.isEmpty ? nil : customLabel,
            customName: customName.isEmpty ? nil : customName,
            customColor: nil
        )
        sections.append(section)
        dismiss()
    }
}

// MARK: - Edit Temp Section View

struct EditTempSectionView: View {
    @Environment(\.dismiss) private var dismiss
    let section: TempSection
    @Binding var sections: [TempSection]

    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.sectionType.localized) {
                    Picker(LocalizedString.sectionType.localized, selection: $selectedType) {
                        ForEach(SectionType.allCases) { type in
                            Text("\(type.displayName) (\(type.rawValue))").tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if selectedType == .custom {
                    Section(LocalizedString.sectionCustomName.localized) {
                        TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionLabel.localized)
                } footer: {
                    Text(LocalizedString.sectionLabelInputFooter.localized)
                }

                Section {
                    HStack {
                        Text(LocalizedString.sectionPreviewName.localized)
                        Spacer()
                        Text(previewLabel)
                            .font(.headline)
                            .foregroundStyle(Color.accentGold)
                    }
                } header: {
                    Text(LocalizedString.sectionPreview.localized)
                }
            }
            .navigationTitle(LocalizedString.sectionEdit.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        saveSection()
                    }
                }
            }
            .onAppear {
                selectedType = section.type
                customLabel = section.customLabel ?? ""
                customName = section.customName ?? ""
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func saveSection() {
        if let index = sections.firstIndex(where: { $0.id == section.id }) {
            sections[index].type = selectedType
            sections[index].customLabel = customLabel.isEmpty ? nil : customLabel
            sections[index].customName = customName.isEmpty ? nil : customName
        }
        dismiss()
    }
}

// MARK: - Create Photo Picker View

struct CreatePhotoPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedItems: [PhotosPickerItem]
    @Binding var sheetMusicImages: [Data]
    @Binding var isLoadingImages: Bool
    @Binding var showingImageLimitError: Bool

    var body: some View {
        NavigationStack {
            VStack {
                PhotosPicker(selection: $selectedItems, maxSelectionCount: 10, matching: .images) {
                    VStack(spacing: Spacing.lg) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.accentGold)

                        Text(LocalizedString.photoSelect.localized)
                            .font(.headline)

                        Text(LocalizedString.photoMaxSelection.localized)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.plain)
            }
            .navigationTitle(LocalizedString.photoLibrary.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedItems) { _, newItems in
                if !newItems.isEmpty {
                    Task {
                        await loadImages(from: newItems)
                        await MainActor.run {
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    private func loadImages(from items: [PhotosPickerItem]) async {
        await MainActor.run {
            isLoadingImages = true
        }

        for item in items {
            if sheetMusicImages.count >= 10 {
                await MainActor.run {
                    showingImageLimitError = true
                }
                break
            }

            if let data = try? await item.loadTransferable(type: Data.self) {
                await MainActor.run {
                    sheetMusicImages.append(data)
                }
            }
        }

        await MainActor.run {
            selectedItems = []
            isLoadingImages = false
        }
    }
}
