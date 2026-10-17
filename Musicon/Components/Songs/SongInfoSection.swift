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
    /// 읽기 전용(팀 곡 표시 등) — 편집 진입 버튼 숨김. 기본 false(개인 화면 영향 없음).
    var isReadOnly: Bool = false
    /// 팀 모드 — 정보 편집은 허용(연필 표시)하되 태그/폴더는 숨김(개인 데이터 개념). 저장 시 onSaved 콜백.
    var teamMode: Bool = false
    /// 정보 저장 완료 콜백(팀 모드: 임시 Song → TeamSong 역반영용).
    var onSaved: (() -> Void)? = nil

    @State private var editedTitle: String = ""
    // nil = '없음' (키·템포·박자를 비워둘 수 있음)
    @State private var editedKey: String? = nil
    @State private var editedTempo: Int? = nil
    @State private var editedTimeSignature: String? = nil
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

    /// V2 한 줄 메타 표기 — "C · 130 BPM · 4/4"
    private var metaStringForDisplay: String {
        var parts: [String] = []
        if let key = song.key { parts.append(key) }
        if let tempo = song.tempo { parts.append("\(tempo) BPM") }
        if let ts = song.timeSignature { parts.append(ts) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if isEditing {
                // 편집 모드 헤더: "곡 정보" + 완료 버튼 (우측)
                HStack {
                    Text(LocalizedString.songInfoTitle.localized)
                        .font(.sectionTitle)
                    Spacer()
                    Button {
                        withAnimation(MusiconMotion.transition) {
                            isEditing = false
                        }
                    } label: {
                        Text(LocalizedString.actionDone.localized)
                            .font(.cardTitle)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.brandAccent)
                    }
                    .accessibilityHint(LocalizedString.a11ySongEditHintEnabled.localized)
                    .sensoryFeedback(MusiconHaptic.selection, trigger: isEditing)
                }

                // 제목 편집
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.songInfoTitleLabel.localized)
                        .font(.cardCaption)
                        .foregroundStyle(Color.textSecondary)

                    TextField(LocalizedString.songInfoTitleLabel.localized, text: $editedTitle)
                        .font(.bodyLarge)
                        .textFieldStyle(.plain)
                        .tint(.brandAccent)
                        .v2InputField()
                        .onSubmit { isEditing = false }  // Enter/Return → 편집 종료 → 저장 트리거
                        .accessibilityLabel(LocalizedString.songInfoTitleLabel.localized)
                        .accessibilityHint(LocalizedString.songInfoTitleLabel.localized)
                }

                // 편집 모드
                VStack(spacing: Spacing.lg) {
                    HStack(spacing: 0) {
                        VStack(spacing: 4) {
                            Text(LocalizedString.pdfSettingsKey.localized)
                                .font(.cardCaption)
                                .foregroundStyle(Color.textSecondary)

                            Picker(LocalizedString.pdfSettingsKey.localized, selection: $editedKey) {
                                Text(LocalizedString.musicNotSet.localized).tag(String?.none)
                                ForEach(keys, id: \.self) { keyOption in
                                    Text(keyOption).tag(String?.some(keyOption))
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .tint(.brandAccent)
                            // 조성 wheel 을 돌려 멈추면 해당 코드 자동 재생
                            .chordPickerAutoSound(root: editedKey ?? "", quality: "", suppress: editedKey == nil)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            Text(LocalizedString.pdfSettingsTempo.localized)
                                .font(.cardCaption)
                                .foregroundStyle(Color.textSecondary)

                            Picker(LocalizedString.pdfSettingsTempo.localized, selection: $editedTempo) {
                                Text(LocalizedString.musicNotSet.localized).tag(Int?.none)
                                ForEach(tempoOptions, id: \.self) { bpm in
                                    Text("\(bpm)").tag(Int?.some(bpm))
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .tint(.brandAccent)
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 4) {
                            Text(LocalizedString.pdfSettingsTimeSignature.localized)
                                .font(.cardCaption)
                                .foregroundStyle(Color.textSecondary)

                            Picker(LocalizedString.pdfSettingsTimeSignature.localized, selection: $editedTimeSignature) {
                                Text(LocalizedString.musicNotSet.localized).tag(String?.none)
                                ForEach(timeSignatures, id: \.self) { signature in
                                    Text(signature).tag(String?.some(signature))
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                            .tint(.brandAccent)
                        }
                        .frame(maxWidth: .infinity)

                        TapTempoControl(bpm: Binding(get: { editedTempo ?? 120 }, set: { editedTempo = $0 }))
                            .padding(.leading, 8)
                            .offset(y: 28)   // 탭 시 뜨는 BPM 버블 공간 확보 (행 높이의 ~20% 하단)
                    }
                    .frame(height: 140)
                    .v2InputField()

                ChordSoundHintView()
                }

                // 유튜브 링크 입력 (편집 모드에서만)
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.songYoutubeLink.localized)
                        .font(.cardCaption)
                        .foregroundStyle(Color.textSecondary)

                    TextField(LocalizedString.songYoutubePlaceholder.localized, text: $editedYoutubeLink)
                        .font(.bodyMedium)
                        .textFieldStyle(.plain)
                        .tint(.brandAccent)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .v2InputField()
                        .accessibilityLabel(LocalizedString.songYoutubeLink.localized)
                        .accessibilityHint(LocalizedString.songYoutubeViewHint.localized)
                }
            } else {
                // 보기 모드: 메타 정보 ScrollView + 우측 고정 편집 버튼
                HStack(spacing: Spacing.sm) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Spacing.sm) {
                            // 메타 정보 — 콘티와 동일한 색상 배지 (키=파랑·BPM=초록·박자=주황)
                            if let key = song.key, !key.isEmpty {
                                Badge(key, style: .code, isLarge: DeviceType.isIPad)
                            }
                            if let tempo = song.tempo {
                                Badge("\(tempo) BPM", style: .tempo, isLarge: DeviceType.isIPad)
                            }
                            if let ts = song.timeSignature, !ts.isEmpty {
                                Badge(ts, style: .signature, isLarge: DeviceType.isIPad)
                            }

                            // 태그 도트 + 이름
                            if let tags = song.tags, !tags.isEmpty {
                                if !metaStringForDisplay.isEmpty {
                                    Text("·")
                                        .font(.cardSubtitle)
                                        .foregroundStyle(Color.textTertiary)
                                }
                                ForEach(tags) { tag in
                                    HStack(spacing: 4) {
                                        Circle()
                                            .fill(Color(hex: tag.colorHex))
                                            .frame(width: 6, height: 6)
                                        Text(tag.name)
                                            .font(.cardCaption)
                                            .foregroundStyle(Color.textSecondary)
                                    }
                                }
                            }

                            // 유튜브 (있을 때만)
                            if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty,
                               let youtubeURL = URL(string: youtubeLink) {
                                Link(destination: youtubeURL) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "play.circle.fill")
                                            .font(.callout)
                                            .foregroundStyle(.red.opacity(0.85))
                                        if isLoadingTitle {
                                            ProgressView().controlSize(.small)
                                        } else if !youtubeTitle.isEmpty {
                                            Text(youtubeTitle)
                                                .font(.cardCaption)
                                                .foregroundStyle(Color.textSecondary)
                                                .lineLimit(1)
                                        }
                                    }
                                }
                                .accessibilityLabel(youtubeTitle.isEmpty ? LocalizedString.songYoutubeView.localized : youtubeTitle)
                                .accessibilityHint(LocalizedString.songYoutubeViewHint.localized)
                            }
                        }
                    }

                    // 우측 고정 편집 버튼 — 곡 정보만 편집 모드 진입 (읽기 전용이면 숨김, 팀 모드면 표시)
                    if !isReadOnly || teamMode {
                        Button {
                            withAnimation(MusiconMotion.transition) {
                                isEditing = true
                            }
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Color.brandAccent)
                                .frame(width: 32, height: 32)
                                .background(Color.brandAccent.opacity(0.12))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(LocalizedString.actionEdit.localized)
                        .accessibilityHint(LocalizedString.a11ySongEditHintDisabled.localized)
                        .sensoryFeedback(MusiconHaptic.selection, trigger: isEditing)
                    }
                }
            }

            // 태그·폴더 섹션 (편집 모드) — 팀 모드에선 숨김(개인 데이터 개념)
            if isEditing && !teamMode {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.songTagLabel.localized)
                        .font(.cardCaption)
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
                        .v2InputField()
                    }
                    .buttonStyle(.plain)
                }

                // 폴더 섹션 (편집 모드) - Phase 2
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.folderSelectFolder.localized)
                        .font(.cardCaption)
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
                        .v2InputField()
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
            editedKey = song.key.flatMap { $0.isEmpty ? nil : $0 }
            editedTempo = song.tempo
            editedTimeSignature = song.timeSignature.flatMap { $0.isEmpty ? nil : $0 }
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
        // Mac (Catalyst/Designed for iPad) 대응: "완료" 누르지 않고 떠나도 안전 저장
        .onDisappear {
            if isEditing {
                saveSongInfo()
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

        // 태그·폴더는 개인 데이터 개념 — 팀 모드에선 건드리지 않음
        if !teamMode {
            song.tags = selectedTags
            for tag in selectedTags {
                tag.updateUsageCount()
            }
            song.folder = selectedFolder
        }

        song.updatedAt = Date()

        try? modelContext.save()

        // 팀 모드: 부모가 임시 Song → TeamSong 역반영 + 변경로그 + 동기화
        onSaved?()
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
