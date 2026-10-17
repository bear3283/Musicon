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
    @State private var key: String? = "C"
    // 템포·박자는 기본 '없음'(nil) — 심플하게 쓰는 유저는 비워둔 채 저장할 수 있다
    @State private var tempo: Int? = nil
    @State private var timeSignature: String? = nil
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

    // 핀
    @State private var sectionPins: [SectionPin] = []
    @State private var selectedImageIndex: Int? = nil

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
                // iPhone 은 섹션 간 간격을 줄임 (xl→lg), iPad 는 유지
                VStack(alignment: .leading, spacing: DeviceType.isIPad ? Spacing.xl : Spacing.lg) {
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
                                    Text(LocalizedString.musicNotSet.localized).tag(String?.none)
                                    ForEach(keys, id: \.self) { keyOption in
                                        Text(keyOption).tag(String?.some(keyOption))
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
                                    Text(LocalizedString.musicNotSet.localized).tag(Int?.none)
                                    ForEach(tempoOptions, id: \.self) { bpm in
                                        Text("\(bpm)").tag(Int?.some(bpm))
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
                                    Text(LocalizedString.musicNotSet.localized).tag(String?.none)
                                    ForEach(timeSignatures, id: \.self) { signature in
                                        Text(signature).tag(String?.some(signature))
                                    }
                                }
                                .pickerStyle(.wheel)
                                .labelsHidden()
                                .accessibilityLabel(LocalizedString.a11ySongInfoTimeSignature.localized)
                            }
                            .frame(maxWidth: .infinity)

                            // 탭 템포는 '없음' 상태에서도 쓸 수 있도록 100을 기준값으로 연결
                            TapTempoControl(bpm: Binding(get: { tempo ?? 100 }, set: { tempo = $0 }))
                                .padding(.leading, 8)
                                .offset(y: 24)   // 탭 시 뜨는 BPM 버블 공간 확보 (행 높이의 ~20% 하단)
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
            .sheet(item: Binding(
                get: { selectedImageIndex.map { ImageIndexWrapper(value: $0) } },
                set: { selectedImageIndex = $0?.value }
            )) { wrapper in
                CreateSongImageViewer(
                    images: sheetMusicImages,
                    sectionPins: $sectionPins,
                    sections: sections,
                    currentIndex: wrapper.value
                )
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
                                    .foregroundStyle(Color(hex: folder.colorHex))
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
                // 기존 곡 상세(SheetMusicSection)와 동일한 표시 방식 — 가로 스크롤 + 각 이미지를
                // 너비에 꽉 채움(높이 400 고정 아님). 추가 중에도 저장 후와 같은 크기/비율(WYSIWYG).
                // 컨테이너 높이는 첫 이미지 비율로 계산(상세와 동일 로직).
                let calcHeight: CGFloat = {
                    if let firstData = sheetMusicImages.first,
                       let firstImage = UIImage(data: firstData) {
                        let screenWidth = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
                        let aspectRatio = firstImage.size.height / firstImage.size.width
                        let estimatedWidth = screenWidth - 32
                        return min(max(estimatedWidth * aspectRatio, 300), DeviceType.isIPad ? 600 : 560)
                    }
                    return DeviceType.isIPad ? 600 : 400
                }()

                GeometryReader { geometry in
                    let imageWidth = geometry.size.width
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: 16) {
                            ForEach(Array(sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    let pinCount = sectionPins.filter { $0.imageIndex == index }.count
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: imageWidth)
                                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                                        .overlay(alignment: .topTrailing) {
                                            Button {
                                                sheetMusicImages.remove(at: index)
                                                sectionPins.removeAll { $0.imageIndex == index }
                                                sectionPins = sectionPins.map { pin in
                                                    var p = pin
                                                    if p.imageIndex > index { p.imageIndex -= 1 }
                                                    return p
                                                }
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
                                        .overlay(alignment: .bottomTrailing) {
                                            if pinCount > 0 {
                                                Label("\(pinCount)", systemImage: "pin.fill")
                                                    .font(.caption2.bold())
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(Color.accentGold)
                                                    .clipShape(Capsule())
                                                    .padding(8)
                                            }
                                        }
                                        .onTapGesture {
                                            selectedImageIndex = index
                                        }
                                }
                            }
                        }
                    }
                }
                .frame(height: calcHeight)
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
        if !sectionPins.isEmpty {
            song.sectionPins = sectionPins
        }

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
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Binding var sections: [TempSection]

    @State private var selectedType: SectionType = .custom
    @State private var customName: String = ""
    @State private var customLabel: String = ""

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
    }

    // MARK: iPhone

    private var iPhoneLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                previewBlock

                VStack(spacing: 24) {
                    typeSelectorBlock

                    if selectedType == .custom {
                        customNameBlock
                    }

                    labelBlock
                }
                .padding()
            }
        }
        .navigationTitle(LocalizedString.sectionAdd.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { addToolbar }
    }

    // MARK: iPad

    private var iPadLayout: some View {
        HStack(spacing: 0) {
            Form {
                Section(LocalizedString.sectionType.localized) {
                    Picker(LocalizedString.sectionTypePicker.localized, selection: $selectedType) {
                        ForEach(SectionType.allCases) { type in
                            Label {
                                Text(type.displayName)
                            } icon: {
                                Image(systemName: type.icon)
                                    .foregroundStyle(type.color(context: modelContext))
                            }
                            .tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if selectedType == .custom {
                    Section(LocalizedString.sectionCustomName.localized) {
                        TextField(LocalizedString.sectionCustomNameInput.localized, text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionNumberOptional.localized)
                } footer: {
                    Text(LocalizedString.sectionLabelInputFooter.localized)
                }
            }
            .frame(maxWidth: .infinity)

            Divider()

            VStack {
                Text(LocalizedString.sectionPreview.localized)
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                VStack(spacing: 16) {
                    let c = selectedType.color(context: modelContext)
                    Image(systemName: selectedType.icon).font(.system(size: 60)).foregroundStyle(c)
                    Text(previewLabel).font(.system(size: 48, weight: .bold)).foregroundStyle(c)
                }
                .padding(32)
                .background(RoundedRectangle(cornerRadius: 24).fill(selectedType.color(context: modelContext).opacity(0.15)))
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6).opacity(0.3))
        }
        .navigationTitle(LocalizedString.sectionAdd.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { addToolbar }
    }

    @ToolbarContentBuilder
    private var addToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(LocalizedString.actionCancel.localized) { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(LocalizedString.actionAdd.localized) { addSection() }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentGold)
        }
    }

    // MARK: Shared Blocks

    private var previewBlock: some View {
        VStack(spacing: 12) {
            Text(LocalizedString.sectionPreview.localized)
                .font(.caption).foregroundStyle(.secondary)

            HStack(spacing: 8) {
                let c = selectedType.color(context: modelContext)
                Image(systemName: selectedType.icon).font(.title).foregroundStyle(c)
                Text(previewLabel).font(.title2).fontWeight(.semibold).foregroundStyle(c)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(selectedType.color(context: modelContext).opacity(0.15))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(selectedType.color(context: modelContext).opacity(0.3), lineWidth: 2))
            )
        }
        .padding()
        .background(Color(.systemGray6).opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var typeSelectorBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedString.sectionType.localized).font(.headline)
            Menu {
                ForEach(SectionType.allCases) { type in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedType = type }
                    } label: {
                        Label {
                            Text(type.displayName)
                        } icon: {
                            Image(systemName: type.icon).foregroundStyle(type.color(context: modelContext))
                        }
                    }
                }
            } label: {
                HStack {
                    Image(systemName: selectedType.icon).foregroundStyle(selectedType.color(context: modelContext))
                    Text(selectedType.displayName).foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var customNameBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sectionCustomName.localized).font(.subheadline).foregroundStyle(.secondary)
            TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                .textFieldStyle(.roundedBorder).autocapitalization(.none)
        }
    }

    private var labelBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sectionNumberOptional.localized).font(.subheadline).foregroundStyle(.secondary)
            TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                .textFieldStyle(.roundedBorder).autocapitalization(.none)
        }
    }

    private var previewLabel: String {
        let baseName: String
        if selectedType == .custom && !customName.isEmpty {
            baseName = customName
        } else {
            baseName = SectionDefaultsManager.getButtonText(for: selectedType, context: modelContext)
        }
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func addSection() {
        let newSection = TempSection(
            type: selectedType,
            order: sections.count,
            customLabel: customLabel.isEmpty ? nil : customLabel,
            customName: customName.isEmpty ? nil : customName,
            customColor: nil
        )
        sections.append(newSection)
        dismiss()
    }
}

// MARK: - Edit Temp Section View

struct EditTempSectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let section: TempSection
    @Binding var sections: [TempSection]

    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""
    @State private var showingDeleteAlert = false

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .onAppear {
            selectedType = section.type
            customLabel = section.customLabel ?? ""
            customName = section.customName ?? ""
        }
    }

    // MARK: iPhone

    private var iPhoneLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                previewBlock

                VStack(spacing: 24) {
                    typeSelectorBlock

                    if selectedType == .custom {
                        customNameBlock
                    }

                    labelBlock

                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label(LocalizedString.sectionDelete.localized, systemImage: "trash")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .foregroundStyle(.red)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding()
            }
        }
        .navigationTitle(LocalizedString.sectionEdit.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { editToolbar }
        .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            Button(LocalizedString.actionDelete.localized, role: .destructive) { deleteSection() }
        } message: {
            Text(LocalizedString.sectionDeleteConfirm.localized)
        }
    }

    // MARK: iPad

    private var iPadLayout: some View {
        HStack(spacing: 0) {
            Form {
                Section(LocalizedString.sectionType.localized) {
                    Picker(LocalizedString.sectionTypePicker.localized, selection: $selectedType) {
                        ForEach(SectionType.allCases) { type in
                            Label {
                                Text(type.displayName)
                            } icon: {
                                Image(systemName: type.icon)
                                    .foregroundStyle(type.color(context: modelContext))
                            }
                            .tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if selectedType == .custom {
                    Section(LocalizedString.sectionCustomName.localized) {
                        TextField(LocalizedString.sectionCustomNameInput.localized, text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionNumberOptional.localized)
                } footer: {
                    Text(LocalizedString.sectionLabelInputFooter.localized)
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label(LocalizedString.sectionDelete.localized, systemImage: "trash")
                    }
                }
            }
            .frame(maxWidth: .infinity)

            Divider()

            VStack {
                Text(LocalizedString.sectionPreview.localized)
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                VStack(spacing: 16) {
                    let c = selectedType.color(context: modelContext)
                    Image(systemName: selectedType.icon).font(.system(size: 60)).foregroundStyle(c)
                    Text(previewLabel).font(.system(size: 48, weight: .bold)).foregroundStyle(c)
                }
                .padding(32)
                .background(RoundedRectangle(cornerRadius: 24).fill(selectedType.color(context: modelContext).opacity(0.15)))
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6).opacity(0.3))
        }
        .navigationTitle(LocalizedString.sectionEdit.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { editToolbar }
        .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            Button(LocalizedString.actionDelete.localized, role: .destructive) { deleteSection() }
        } message: {
            Text(LocalizedString.sectionDeleteConfirm.localized)
        }
    }

    @ToolbarContentBuilder
    private var editToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(LocalizedString.actionCancel.localized) { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(LocalizedString.actionDone.localized) { saveSection() }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentGold)
        }
    }

    // MARK: Shared Blocks

    private var previewBlock: some View {
        VStack(spacing: 12) {
            Text(LocalizedString.sectionPreview.localized)
                .font(.caption).foregroundStyle(.secondary)

            HStack(spacing: 8) {
                let c = selectedType.color(context: modelContext)
                Image(systemName: selectedType.icon).font(.title).foregroundStyle(c)
                Text(previewLabel).font(.title2).fontWeight(.semibold).foregroundStyle(c)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(selectedType.color(context: modelContext).opacity(0.15))
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(selectedType.color(context: modelContext).opacity(0.3), lineWidth: 2))
            )
        }
        .padding()
        .background(Color(.systemGray6).opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var typeSelectorBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(LocalizedString.sectionType.localized).font(.headline)
            Menu {
                ForEach(SectionType.allCases) { type in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedType = type }
                    } label: {
                        Label {
                            Text(type.displayName)
                        } icon: {
                            Image(systemName: type.icon).foregroundStyle(type.color(context: modelContext))
                        }
                    }
                }
            } label: {
                HStack {
                    Image(systemName: selectedType.icon).foregroundStyle(selectedType.color(context: modelContext))
                    Text(selectedType.displayName).foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var customNameBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sectionCustomName.localized).font(.subheadline).foregroundStyle(.secondary)
            TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                .textFieldStyle(.roundedBorder).autocapitalization(.none)
        }
    }

    private var labelBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sectionNumberOptional.localized).font(.subheadline).foregroundStyle(.secondary)
            TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                .textFieldStyle(.roundedBorder).autocapitalization(.none)
        }
    }

    private var previewLabel: String {
        let baseName: String
        if selectedType == .custom && !customName.isEmpty {
            baseName = customName
        } else {
            baseName = SectionDefaultsManager.getButtonText(for: selectedType, context: modelContext)
        }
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

    private func deleteSection() {
        sections.removeAll { $0.id == section.id }
        for (i, _) in sections.enumerated() {
            sections[i].order = i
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

// MARK: - Helpers

fileprivate struct ImageIndexWrapper: Identifiable {
    let id = UUID()
    let value: Int
}
