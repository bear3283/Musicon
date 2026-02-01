//
//  SongListView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData
import PhotosUI

struct SongListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.createdAt, order: .reverse) private var songs: [Song]
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var songToDelete: Song?
    @State private var searchText = ""

    // 필터 상태
    @State private var selectedKeys: Set<String> = []
    @State private var minTempo: Int?
    @State private var maxTempo: Int?
    @State private var selectedTimeSignatures: Set<String> = []

    // 태그 필터 상태 (Phase 1)
    @State private var selectedTagIds: Set<UUID> = []
    @State private var tagFilterMode: TagFilterMode = .any

    // 정렬 및 즐겨찾기 상태 (Phase 3)
    @State private var sortOption: SongSortOption = .createdAtDesc
    @State private var showFavoritesOnly: Bool = false

    // 다중 선택 모드 (Multi-Select Share)
    @State private var isSelectionMode: Bool = false
    @State private var selectedSongIds: Set<UUID> = []
    @State private var isExportingBundle: Bool = false
    @State private var showingShareActivity: Bool = false
    @State private var bundleShareURL: URL?

    var filteredSongs: [Song] {
        var result = songs

        // 검색 필터
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.key?.localizedStandardContains(searchText) ?? false) ||
                ($0.tempo != nil && "\($0.tempo!)".contains(searchText)) ||
                ($0.timeSignature?.localizedStandardContains(searchText) ?? false)
            }
        }

        // 코드 필터
        if !selectedKeys.isEmpty {
            result = result.filter { song in
                if let key = song.key {
                    return selectedKeys.contains(key)
                }
                return false
            }
        }

        // 템포 필터
        if let minTempo = minTempo {
            result = result.filter { song in
                if let tempo = song.tempo {
                    return tempo >= minTempo
                }
                return false
            }
        }

        if let maxTempo = maxTempo {
            result = result.filter { song in
                if let tempo = song.tempo {
                    return tempo <= maxTempo
                }
                return false
            }
        }

        // 박자 필터
        if !selectedTimeSignatures.isEmpty {
            result = result.filter { song in
                if let timeSignature = song.timeSignature {
                    return selectedTimeSignatures.contains(timeSignature)
                }
                return false
            }
        }

        // 태그 필터 (Phase 1)
        if !selectedTagIds.isEmpty {
            result = TagFilterHelper.filterSongs(result, byTagIds: selectedTagIds, mode: tagFilterMode)
        }

        // 즐겨찾기 필터 (Phase 3)
        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }

        // 정렬 적용 (Phase 3)
        result = sortSongs(result)

        return result
    }

    // 정렬 함수 (Phase 3)
    private func sortSongs(_ songs: [Song]) -> [Song] {
        switch sortOption {
        case .createdAtDesc:
            return songs.sorted { $0.createdAt > $1.createdAt }
        case .createdAtAsc:
            return songs.sorted { $0.createdAt < $1.createdAt }
        case .titleAsc:
            return songs.sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .titleDesc:
            return songs.sorted { $0.title.localizedCompare($1.title) == .orderedDescending }
        case .updatedAtDesc:
            return songs.sorted { $0.updatedAt > $1.updatedAt }
        case .tempoAsc:
            return songs.sorted { ($0.tempo ?? 0) < ($1.tempo ?? 0) }
        case .tempoDesc:
            return songs.sorted { ($0.tempo ?? 0) > ($1.tempo ?? 0) }
        }
    }

    var hasActiveFilters: Bool {
        !selectedKeys.isEmpty || minTempo != nil || maxTempo != nil || !selectedTimeSignatures.isEmpty || !selectedTagIds.isEmpty
    }

    var availableKeys: [String] {
        Array(Set(songs.compactMap { $0.key })).sorted()
    }

    var availableTimeSignatures: [String] {
        Array(Set(songs.compactMap { $0.timeSignature })).sorted()
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredSongs.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "music.note")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.accentGold)

                        VStack(spacing: 8) {
                            Text(LocalizedString.songsEmpty.localized)
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.songsEmptyDescription.localized)
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                } else {
                    List(selection: isSelectionMode ? $selectedSongIds : .constant(Set<UUID>())) {
                        ForEach(filteredSongs) { song in
                            if isSelectionMode {
                                // 선택 모드: 체크박스 표시
                                SongRowView(song: song)
                                    .tag(song.id)
                            } else {
                                // 일반 모드: NavigationLink
                                NavigationLink(value: song) {
                                    SongRowView(song: song)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        songToDelete = song
                                    } label: {
                                        Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                    }
                                }
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        toggleFavorite(song)
                                    } label: {
                                        Label(
                                            song.isFavorite ? LocalizedString.favoritesRemove.localized : LocalizedString.favoritesAdd.localized,
                                            systemImage: song.isFavorite ? "star.slash.fill" : "star.fill"
                                        )
                                    }
                                    .tint(song.isFavorite ? .gray : .yellow)
                                }
                            }
                        }
                    }
                    .environment(\.editMode, isSelectionMode ? .constant(.active) : .constant(.inactive))
                    .animation(.easeInOut(duration: 0.3), value: filteredSongs.count)
                }
            }
            .navigationTitle(LocalizedString.songsTitle.localized)
            .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
            .tint(Color.accentGold)
            .navigationDestination(for: Song.self) { song in
                SongDetailView(song: song)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: Spacing.sm) {
                        // 필터 버튼
                        Button {
                            showingFilterSheet = true
                        } label: {
                            Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                                .foregroundStyle(Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.a11yFilter.localized)
                        .accessibilityHint(hasActiveFilters ? LocalizedString.a11yFilterActive.localized : LocalizedString.a11yFilterInactive.localized)

                        // 즐겨찾기 필터 토글 (Phase 3)
                        Button {
                            showFavoritesOnly.toggle()
                        } label: {
                            Image(systemName: showFavoritesOnly ? "star.fill" : "star")
                                .foregroundStyle(showFavoritesOnly ? .yellow : Color.accentGold)
                        }
                        .accessibilityLabel(LocalizedString.favoritesOnly.localized)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: Spacing.sm) {
                        // 선택 모드 토글 버튼
                        Button {
                            withAnimation {
                                isSelectionMode.toggle()
                                if !isSelectionMode {
                                    selectedSongIds.removeAll()
                                }
                            }
                        } label: {
                            Image(systemName: isSelectionMode ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(isSelectionMode ? .red : Color.accentGold)
                        }
                        .accessibilityLabel(isSelectionMode ? "선택 취소" : "곡 선택")

                        if !isSelectionMode {
                            // 정렬 메뉴 (Phase 3)
                            Menu {
                                ForEach(SongSortOption.allCases) { option in
                                    Button {
                                        sortOption = option
                                    } label: {
                                        Label(option.localizedName, systemImage: sortOption == option ? "checkmark" : option.iconName)
                                    }
                                }
                            } label: {
                                Image(systemName: "arrow.up.arrow.down.circle")
                                    .foregroundStyle(Color.accentGold)
                            }

                            // 추가 버튼
                            Button {
                                showingCreateSheet = true
                            } label: {
                                Image(systemName: "plus.circle")
                                    .font(.title3)
                                    .foregroundStyle(Color.accentGold)
                            }
                            .accessibilityLabel(LocalizedString.a11ySongAdd.localized)
                            .accessibilityHint(LocalizedString.a11ySongAddHint.localized)
                        }
                    }
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateSongView()
            }
            .sheet(isPresented: $showingFilterSheet) {
                SongFilterView(
                    selectedKeys: $selectedKeys,
                    minTempo: $minTempo,
                    maxTempo: $maxTempo,
                    selectedTimeSignatures: $selectedTimeSignatures,
                    selectedTagIds: $selectedTagIds,
                    tagFilterMode: $tagFilterMode,
                    availableKeys: availableKeys,
                    availableTimeSignatures: availableTimeSignatures,
                    onReset: {
                        selectedKeys.removeAll()
                        minTempo = nil
                        maxTempo = nil
                        selectedTimeSignatures.removeAll()
                        selectedTagIds.removeAll()
                        tagFilterMode = .any
                    }
                )
            }
            .alert(LocalizedString.alertDeleteSongTitle.localized, isPresented: Binding(
                get: { songToDelete != nil },
                set: { if !$0 { songToDelete = nil } }
            )) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) {
                    songToDelete = nil
                }
                Button(LocalizedString.actionDelete.localized, role: .destructive) {
                    if let song = songToDelete {
                        modelContext.delete(song)
                        songToDelete = nil
                    }
                }
            } message: {
                if let song = songToDelete {
                    Text(String(format: LocalizedString.alertDeleteSongMessage.localized, song.title))
                }
            }
            // 선택 모드 하단 액션 바
            .safeAreaInset(edge: .bottom) {
                if isSelectionMode && !selectedSongIds.isEmpty {
                    selectionActionBar
                }
            }
            .sheet(isPresented: $showingShareActivity) {
                if let shareURL = bundleShareURL {
                    let selectedSongs = songs.filter { selectedSongIds.contains($0.id) }
                    let titles = selectedSongs.map { $0.title }.joined(separator: ", ")
                    ShareActivityView(
                        url: shareURL,
                        title: "\(selectedSongs.count)곡 공유",
                        subtitle: titles,
                        onComplete: { completed in
                            showingShareActivity = false
                            bundleShareURL = nil
                            if completed {
                                // 공유 완료 후 선택 모드 종료
                                withAnimation {
                                    isSelectionMode = false
                                    selectedSongIds.removeAll()
                                }
                            }
                        }
                    )
                }
            }
        }
    }

    // MARK: - Selection Action Bar

    private var selectionActionBar: some View {
        HStack(spacing: 20) {
            // 선택 개수
            Text("\(selectedSongIds.count)곡 선택됨")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            // 전체 선택/해제
            Button {
                if selectedSongIds.count == filteredSongs.count {
                    selectedSongIds.removeAll()
                } else {
                    selectedSongIds = Set(filteredSongs.map { $0.id })
                }
            } label: {
                Text(selectedSongIds.count == filteredSongs.count ? "전체 해제" : "전체 선택")
                    .font(.subheadline)
            }

            // 공유 버튼
            Button {
                Task {
                    await shareSelectedSongs()
                }
            } label: {
                HStack(spacing: 4) {
                    if isExportingBundle {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text("공유")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentGold)
                .clipShape(Capsule())
            }
            .disabled(isExportingBundle || selectedSongIds.isEmpty)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: - Share Selected Songs

    @MainActor
    private func shareSelectedSongs() async {
        let selectedSongs = songs.filter { selectedSongIds.contains($0.id) }
        guard !selectedSongs.isEmpty else { return }

        isExportingBundle = true
        defer { isExportingBundle = false }

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSongBundleToPublic(
                songs: selectedSongs,
                modelContext: modelContext
            )
            bundleShareURL = shareURL
            showingShareActivity = true
        } catch {
            print("❌ Failed to export song bundle: \(error.localizedDescription)")
        }
    }

    // 즐겨찾기 토글 함수 (Phase 3)
    private func toggleFavorite(_ song: Song) {
        song.isFavorite.toggle()
        song.updatedAt = Date()
        try? modelContext.save()
    }
}

struct SongRowView: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song

    var accessibilityDescription: String {
        var description = song.title

        var details: [String] = []
        if let key = song.key {
            details.append(String(format: LocalizedString.a11ySongProperty.localized, key))
        }
        if let tempo = song.tempo {
            details.append(String(format: LocalizedString.a11ySongPropertyTempo.localized, tempo))
        }
        if let timeSignature = song.timeSignature {
            details.append(String(format: LocalizedString.a11ySongPropertyTimeSignature.localized, timeSignature))
        }

        if !details.isEmpty {
            description += ", " + details.joined(separator: ", ")
        }

        return description
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: 8) {
                // 즐겨찾기 아이콘 (Phase 3)
                if song.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }

                Text(song.title)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textPrimary)

                // Share badge
                if song.isShared(in: modelContext) {
                    if let senderName = song.shareSender(in: modelContext) {
                        // Received share badge
                        HStack(spacing: 4) {
                            Image(systemName: "person.crop.circle.badge.checkmark")
                                .font(.caption)
                            Text(senderName)
                                .font(.caption2)
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Capsule())
                    } else {
                        // Shared by me badge
                        Image(systemName: "square.and.arrow.up.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }

            HStack(spacing: Spacing.sm) {
                // 유튜브 링크 아이콘 (링크가 있을 때만)
                if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                    Link(destination: URL(string: youtubeLink) ?? URL(string: "https://youtube.com")!) {
                        Image(systemName: "play.circle.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                }

                if let key = song.key {
                    Badge(key, style: .code)
                }

                if let tempo = song.tempo {
                    Badge("\(tempo) BPM", style: .tempo)
                }

                if let timeSignature = song.timeSignature {
                    Badge(timeSignature, style: .signature)
                }

                // 태그 표시 (Phase 1)
                if let tags = song.tags, !tags.isEmpty {
                    ForEach(tags.prefix(3)) { tag in
                        SimpleTagChip(name: tag.name, colorHex: tag.colorHex)
                    }
                    if tags.count > 3 {
                        Text("+\(tags.count - 3)")
                            .font(.caption2)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }
        }
        .padding(.vertical, Spacing.sm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(LocalizedString.a11ySongView.localized)
    }
}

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
                        Text("YouTube 링크")
                            .font(.titleMedium)

                        TextField("이곳에 링크를 넣어주세요", text: $youtubeLink)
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
            Text("분류")
                .font(.titleMedium)

            // 태그 선택
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("태그")
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                Button {
                    showingTagSelection = true
                } label: {
                    HStack {
                        if selectedTags.isEmpty {
                            Text("태그 추가")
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
                .accessibilityHint(isLoadingImages ? "이미지를 불러오고 있습니다" : "사진 라이브러리에서 악보 이미지를 선택합니다")

                // 파일 선택 버튼
                Button {
                    showFileImporter = true
                } label: {
                    HStack {
                        Image(systemName: "folder")
                        Text(LocalizedString.photoFileSelect.localized)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentGold.opacity(0.1))
                    .foregroundStyle(Color.accentGold)
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
                .disabled(isLoadingImages)
                .accessibilityLabel(LocalizedString.photoFileSelect.localized)
                .accessibilityHint("파일 앱에서 악보 이미지를 선택합니다")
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
            allowedContentTypes: [.image],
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
            isLoadingImages = true
        }

        for url in urls {
            if sheetMusicImages.count >= 10 {
                await MainActor.run {
                    showingImageLimitError = true
                }
                break
            }

            guard url.startAccessingSecurityScopedResource() else { continue }
            defer { url.stopAccessingSecurityScopedResource() }

            if let data = try? Data(contentsOf: url) {
                await MainActor.run {
                    sheetMusicImages.append(data)
                }
            }
        }

        await MainActor.run {
            isLoadingImages = false
        }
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
            // 옵셔널 배열 초기화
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
            // 태그 사용 횟수 업데이트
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

// MARK: - TempSection

struct TempSection: Identifiable {
    let id = UUID()
    var type: SectionType
    var order: Int
    var customLabel: String?
    var customName: String?
    var customColor: String?  // 커스텀 섹션의 색상

    var displayLabel: String {
        let baseName = type == .custom && customName != nil && !customName!.isEmpty ? customName! : type.rawValue

        if let customLabel = customLabel, !customLabel.isEmpty {
            return "\(baseName)\(customLabel)"
        }
        return baseName
    }
    
    var displayColor: Color {
        if type == .custom, let colorHex = customColor {
            return Color(hex: colorHex) ?? type.color
        }
        return type.color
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
                    TextField("예: 1, 2, A, B, x2", text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionLabel.localized)
                } footer: {
                    Text("숫자나 문자를 입력할 수 있습니다")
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

        if customLabel.isEmpty {
            return baseName
        } else {
            return "\(baseName)\(customLabel)"
        }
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
                    TextField("예: 1, 2, A, B, x2", text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionLabel.localized)
                } footer: {
                    Text("숫자나 문자를 입력할 수 있습니다")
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

        if customLabel.isEmpty {
            return baseName
        } else {
            return "\(baseName)\(customLabel)"
        }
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

struct SongFilterView: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedKeys: Set<String>
    @Binding var minTempo: Int?
    @Binding var maxTempo: Int?
    @Binding var selectedTimeSignatures: Set<String>

    // 태그 필터 (Phase 1)
    @Binding var selectedTagIds: Set<UUID>
    @Binding var tagFilterMode: TagFilterMode
    @Query(sort: [SortDescriptor(\Tag.usageCount, order: .reverse), SortDescriptor(\Tag.name)])
    private var allTags: [Tag]

    let availableKeys: [String]
    let availableTimeSignatures: [String]
    let onReset: () -> Void

    @State private var minTempoText = ""
    @State private var maxTempoText = ""

    var body: some View {
        NavigationStack {
            Form {
                // 코드 필터
                if !availableKeys.isEmpty {
                    Section {
                        ForEach(availableKeys, id: \.self) { key in
                            Toggle(isOn: Binding(
                                get: { selectedKeys.contains(key) },
                                set: { isSelected in
                                    if isSelected {
                                        selectedKeys.insert(key)
                                    } else {
                                        selectedKeys.remove(key)
                                    }
                                }
                            )) {
                                HStack {
                                    Text(key)
                                        .font(.body)
                                    Spacer()
                                    Text(key)
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.codeBlue.opacity(0.2))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    } header: {
                        Text(LocalizedString.musicKey.localized)
                    }
                }

                // 템포 필터
                Section {
                    HStack {
                        Text(LocalizedString.filterTempoMin.localized)
                        TextField("BPM", text: $minTempoText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: minTempoText) { _, newValue in
                                minTempo = Int(newValue)
                            }
                    }

                    HStack {
                        Text(LocalizedString.filterTempoMax.localized)
                        TextField("BPM", text: $maxTempoText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: maxTempoText) { _, newValue in
                                maxTempo = Int(newValue)
                            }
                    }
                } header: {
                    Text(LocalizedString.filterTempo.localized)
                }

                // 박자 필터
                if !availableTimeSignatures.isEmpty {
                    Section {
                        ForEach(availableTimeSignatures, id: \.self) { signature in
                            Toggle(isOn: Binding(
                                get: { selectedTimeSignatures.contains(signature) },
                                set: { isSelected in
                                    if isSelected {
                                        selectedTimeSignatures.insert(signature)
                                    } else {
                                        selectedTimeSignatures.remove(signature)
                                    }
                                }
                            )) {
                                HStack {
                                    Text(signature)
                                        .font(.body)
                                    Spacer()
                                    Text(signature)
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.signatureOrange.opacity(0.2))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    } header: {
                        Text(LocalizedString.musicTimeSignature.localized)
                    }
                }

                // 태그 필터 섹션 (Phase 1)
                if !allTags.isEmpty {
                    Section {
                        // 필터 모드
                        Picker(LocalizedString.tagFilterMode.localized, selection: $tagFilterMode) {
                            ForEach(TagFilterMode.allCases, id: \.self) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        // 태그 목록
                        ForEach(allTags) { tag in
                            Toggle(isOn: Binding(
                                get: { selectedTagIds.contains(tag.id) },
                                set: { isSelected in
                                    if isSelected {
                                        selectedTagIds.insert(tag.id)
                                    } else {
                                        selectedTagIds.remove(tag.id)
                                    }
                                }
                            )) {
                                HStack {
                                    Circle()
                                        .fill(Color(hex: tag.colorHex) ?? Color.accentGold)
                                        .frame(width: 12, height: 12)
                                    Text(tag.name)
                                        .font(.body)
                                    Spacer()
                                    Text("\(tag.totalUsageCount)")
                                        .font(.caption)
                                        .foregroundStyle(Color.textSecondary)
                                }
                            }
                        }
                    } header: {
                        Text(LocalizedString.tagSelectTags.localized)
                    }
                }
            }
            .navigationTitle(LocalizedString.filterTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .primaryAction) {
                    Button(LocalizedString.actionReset.localized) {
                        onReset()
                        minTempoText = ""
                        maxTempoText = ""
                    }
                    .foregroundStyle(Color.textSecondary)
                    .disabled(selectedKeys.isEmpty && minTempo == nil && maxTempo == nil && selectedTimeSignatures.isEmpty && selectedTagIds.isEmpty)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionApply.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .onAppear {
                if let minTempo = minTempo {
                    minTempoText = "\(minTempo)"
                }
                if let maxTempo = maxTempo {
                    maxTempoText = "\(maxTempo)"
                }
            }
        }
    }
}

#Preview {
    SongListView()
        .modelContainer(for: Song.self, inMemory: true)
}
