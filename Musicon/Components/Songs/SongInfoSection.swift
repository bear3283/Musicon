//
//  SongInfoSection.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

struct SongInfoSection: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var song: Song
    @Binding var isEditing: Bool

    @State private var editedTitle: String = ""
    @State private var editedKey: String = ""
    @State private var editedTempo: Int = 120
    @State private var editedTimeSignature: String = "4/4"
    @State private var editedYoutubeLink: String = ""
    @State private var youtubeTitle: String = ""
    @State private var isLoadingTitle = false
    @State private var showingTagSelection = false
    @State private var selectedTags: [Tag] = []
    @State private var showingFolderSelection = false
    @State private var selectedFolder: Folder?

    let keys = [
        "C", "C#", "Db", "D", "D#", "Eb", "E", "F", "F#", "Gb", "G", "G#", "Ab", "A", "A#", "Bb", "B"
    ]
    let tempoOptions = Array(stride(from: 40, through: 200, by: 1))
    let timeSignatures = ["4/4", "3/4", "6/8", "2/4", "5/4", "7/8", "12/8"]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if isEditing {
                // 편집 모드: 제목 편집 가능
                Text(LocalizedString.songInfoTitle.localized)
                    .font(.titleMedium)

                // 제목 편집
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.songInfoTitleLabel.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    TextField(LocalizedString.songInfoTitleLabel.localized, text: $editedTitle)
                        .font(.bodyLarge)
                        .textFieldStyle(.plain)
                        .padding(Spacing.md)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                        .tint(.accentGold)
                        .accessibilityLabel(LocalizedString.songInfoTitleLabel.localized)
                        .accessibilityHint(LocalizedString.songInfoTitleLabel.localized)
                }

                // 편집 모드
                VStack(spacing: Spacing.lg) {
                    HStack(spacing: 0) {
                        VStack(spacing: 4) {
                            Text(LocalizedString.pdfSettingsKey.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)

                            Picker(LocalizedString.pdfSettingsKey.localized, selection: $editedKey) {
                                ForEach(keys, id: \.self) { keyOption in
                                    Text(keyOption).tag(keyOption)
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .tint(.accentGold)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            Text(LocalizedString.pdfSettingsTempo.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)

                            Picker(LocalizedString.pdfSettingsTempo.localized, selection: $editedTempo) {
                                ForEach(tempoOptions, id: \.self) { bpm in
                                    Text("\(bpm)").tag(bpm)
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .tint(.accentGold)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            Text(LocalizedString.pdfSettingsTimeSignature.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)

                            Picker(LocalizedString.pdfSettingsTimeSignature.localized, selection: $editedTimeSignature) {
                                ForEach(timeSignatures, id: \.self) { signature in
                                    Text(signature).tag(signature)
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .tint(.accentGold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, Spacing.md)
                    .frame(height: 140)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }

                // 유튜브 링크 입력 (편집 모드에서만)
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.songYoutubeLink.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    TextField(LocalizedString.songYoutubePlaceholder.localized, text: $editedYoutubeLink)
                        .font(.bodyMedium)
                        .textFieldStyle(.plain)
                        .padding(Spacing.md)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                        .tint(.accentGold)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .accessibilityLabel(LocalizedString.songYoutubeLink.localized)
                        .accessibilityHint(LocalizedString.songYoutubeViewHint.localized)
                }
            } else {
                // 보기 모드: 한 줄로 배치
                HStack(spacing: Spacing.md) {
                    Text(LocalizedString.songInfoTitle.localized)
                        .font(.titleMedium)

                    Spacer()

                    // 유튜브 아이콘 (링크가 있을 때만)
                    if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty,
                       let youtubeURL = URL(string: youtubeLink) {
                        Link(destination: youtubeURL) {
                            HStack(spacing: 4) {
                                Image(systemName: "play.circle.fill")
                                    .font(.callout)
                                    .foregroundStyle(.red)

                                if isLoadingTitle {
                                    ProgressView()
                                        .controlSize(.small)
                                } else if !youtubeTitle.isEmpty {
                                    Text(youtubeTitle)
                                        .font(.caption)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }
                            }
                            .padding(.horizontal, Spacing.sm)
                            .padding(.vertical, 4)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                        }
                        .accessibilityLabel(youtubeTitle.isEmpty ? LocalizedString.songYoutubeView.localized : youtubeTitle)
                        .accessibilityHint(LocalizedString.songYoutubeViewHint.localized)
                    }

                    // 코드
                    if let key = song.key {
                        Badge(key, style: .code)
                    }

                    // 템포
                    if let tempo = song.tempo {
                        Badge("\(tempo) BPM", style: .tempo)
                    }

                    // 박자
                    if let timeSignature = song.timeSignature {
                        Badge(timeSignature, style: .signature)
                    }
                }

                // 태그 표시 (보기 모드)
                if let tags = song.tags, !tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(tags) { tag in
                                SimpleTagChip(name: tag.name, colorHex: tag.colorHex)
                            }
                        }
                    }
                }
            }

            // 코드 미리 듣기 (편집/보기 공통)
            ChordPreviewView(initialRoot: song.key ?? "C")

            // 태그 섹션 (편집 모드)
            if isEditing {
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

                // 폴더 섹션 (편집 모드) - Phase 2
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
        .sheet(isPresented: $showingTagSelection) {
            TagSelectionSheet(selectedTags: $selectedTags)
        }
        .sheet(isPresented: $showingFolderSelection) {
            FolderSelectionSheet(selectedFolder: $selectedFolder)
        }
        .onAppear {
            editedTitle = song.title
            editedKey = song.key ?? "C"
            editedTempo = song.tempo ?? 120
            editedTimeSignature = song.timeSignature ?? "4/4"
            editedYoutubeLink = song.youtubeLink ?? ""
            selectedTags = song.tags ?? []
            selectedFolder = song.folder

            // 유튜브 제목 가져오기
            if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                fetchYoutubeTitle(from: youtubeLink)
            }
        }
        .onChange(of: isEditing) { _, newValue in
            if !newValue {
                // 편집 완료 시 저장
                saveSongInfo()

                // 유튜브 제목 다시 가져오기
                if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                    fetchYoutubeTitle(from: youtubeLink)
                }
            }
        }
    }

    private func saveSongInfo() {
        let trimmedTitle = editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedTitle.isEmpty {
            song.title = trimmedTitle
        }
        song.key = editedKey
        song.tempo = editedTempo
        song.timeSignature = editedTimeSignature

        let trimmedLink = editedYoutubeLink.trimmingCharacters(in: .whitespacesAndNewlines)
        song.youtubeLink = trimmedLink.isEmpty ? nil : trimmedLink

        // 태그 저장
        song.tags = selectedTags

        // 태그 사용 횟수 업데이트
        for tag in selectedTags {
            tag.updateUsageCount()
        }

        // 폴더 저장 (Phase 2)
        song.folder = selectedFolder

        song.updatedAt = Date()

        try? modelContext.save()
    }

    private func fetchYoutubeTitle(from urlString: String) {
        guard URL(string: urlString) != nil else { return }

        // YouTube oEmbed API 사용
        let oembedURLString = "https://www.youtube.com/oembed?url=\(urlString)&format=json"
        guard let oembedURL = URL(string: oembedURLString) else { return }

        isLoadingTitle = true

        Task {
            do {
                let (data, _) = try await URLSession.shared.data(from: oembedURL)

                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let title = json["title"] as? String {
                    await MainActor.run {
                        youtubeTitle = title
                        isLoadingTitle = false
                    }
                } else {
                    await MainActor.run {
                        youtubeTitle = ""
                        isLoadingTitle = false
                    }
                }
            } catch {
                await MainActor.run {
                    youtubeTitle = ""
                    isLoadingTitle = false
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        // 보기 모드 (유튜브 링크 있음)
        SongInfoSection(
            song: {
                let song = Song(title: "Test", tempo: 120, key: "C", timeSignature: "4/4")
                song.youtubeLink = "https://youtube.com/watch?v=dQw4w9WgXcQ"
                return song
            }(),
            isEditing: .constant(false)
        )

        Divider()

        // 편집 모드
        SongInfoSection(
            song: Song(title: "Test", tempo: 120, key: "C", timeSignature: "4/4"),
            isEditing: .constant(true)
        )
    }
    .padding()
    .modelContainer(for: Song.self, inMemory: true)
}
