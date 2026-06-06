//
//  SetlistInfoSection.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//

import SwiftUI
import SwiftData

struct SetlistInfoSection: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var setlist: Setlist
    @Binding var isEditing: Bool
    /// 정보 카드 우측에 편집 진입 버튼(원형 연필) 표시 여부 — 콘티 상세에서만 true
    var showsEditButton: Bool = false

    @State private var editedTitle: String = ""
    @State private var editedDate: Date = Date()
    @State private var editedNotes: String = ""
    @State private var showingTagSelection = false
    @State private var selectedTags: [Tag] = []
    @State private var showingFolderSelection = false
    @State private var selectedFolder: Folder?
    @State private var showingNotesPopover = false   // 메모: 제목 옆 아이콘 → 팝오버

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // 헤더: 콘티 제목(스크롤) + 날짜 + 곡수 (한 줄)
            if !isEditing {
                HStack(alignment: .center, spacing: Spacing.sm) {
                    // 제목 — 길면 가로 스크롤, 날짜 영역 침범하지 않음
                    ScrollView(.horizontal, showsIndicators: false) {
                        Text(setlist.title)
                            .font(.titleMedium)
                            .foregroundStyle(Color.textPrimary)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    // 메모 아이콘 — 탭하면 메모 팝오버 (메모 있을 때만, 공간 절약)
                    if let notes = setlist.notes, !notes.isEmpty {
                        Button {
                            showingNotesPopover = true
                        } label: {
                            Image(systemName: "note.text")
                                .font(.callout)
                                .foregroundStyle(Color.brandAccent)
                        }
                        .buttonStyle(.plain)
                        .fixedSize()
                        .popover(isPresented: $showingNotesPopover) {
                            ScrollView {
                                Text(notes)
                                    .font(.bodyMedium)
                                    .foregroundStyle(Color.textPrimary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding()
                            }
                            .frame(width: 280)
                            .frame(maxHeight: 360)
                            .presentationCompactAdaptation(.popover)
                        }
                        .accessibilityLabel(LocalizedString.setlistInfoNotesHeader.localized)
                    }

                    // 날짜 + 곡수 — 고정 위치 (높은 우선순위)
                    HStack(spacing: Spacing.sm) {
                        if let date = setlist.performanceDate {
                            HStack(spacing: 4) {
                                Image(systemName: "calendar")
                                    .font(.caption)
                                Text(date, format: .dateTime.month(.abbreviated).day())
                                    .font(.bodyMedium)
                            }
                            .foregroundStyle(Color.textSecondary)

                            Text("•")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }

                        HStack(spacing: 4) {
                            Image(systemName: "music.note.list")
                                .font(.caption)
                            Text("\((setlist.items ?? []).count)곡")
                                .font(.bodyMedium)
                        }
                        .foregroundStyle(Color.brandAccent)
                    }
                    .fixedSize()
                    .layoutPriority(1)

                    // 정보 수정 버튼 — 곡 상세와 동일한 원형 채움 연필 (살짝 크게)
                    if showsEditButton {
                        Button {
                            withAnimation(MusiconMotion.transition) { isEditing = true }
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.brandAccent)
                                .frame(width: 36, height: 36)
                                .background(Color.brandAccent.opacity(0.12))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .fixedSize()
                        .accessibilityLabel(LocalizedString.actionEdit.localized)
                        .sensoryFeedback(MusiconHaptic.selection, trigger: isEditing)
                    }
                }
            } else {
                Text(LocalizedString.setlistInfoTitle.localized)
                    .font(.titleMedium)
            }

            if isEditing {
                // 편집 모드
                VStack(spacing: Spacing.lg) {
                    // 제목 편집
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.setlistTitleLabel.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField(LocalizedString.setlistInfoTitlePlaceholderInput.localized, text: $editedTitle)
                            .font(.bodyLarge)
                            .textFieldStyle(.plain)
                            .padding(Spacing.md)
                            .background(Color.surfaceSubtle)
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                            .tint(.brandAccent)
                            .accessibilityLabel(LocalizedString.setlistInfoTitlePlaceholderInput.localized)
                            .accessibilityHint(LocalizedString.a11ySetlistTitleHint.localized)
                    }

                    // 공연 날짜
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.setlistInfoPerformanceDateHeader.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        DatePicker("", selection: $editedDate, displayedComponents: [.date])
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .tint(.brandAccent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // 메모 편집
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.setlistInfoNotesHeader.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField(LocalizedString.setlistInfoNotesPlaceholderInput.localized, text: $editedNotes, axis: .vertical)
                            .font(.bodyLarge)
                            .textFieldStyle(.plain)
                            .lineLimit(1...10)
                            .padding(Spacing.md)
                            .background(Color.surfaceSubtle)
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                            .tint(.brandAccent)
                            .accessibilityLabel(LocalizedString.setlistInfoNotesHeader.localized)
                            .accessibilityHint(LocalizedString.a11ySetlistNotesHint.localized)
                    }
                }
                // 태그 섹션 (편집 모드)
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.setlistInfoTagHeader.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    Button {
                        showingTagSelection = true
                    } label: {
                        HStack {
                            if selectedTags.isEmpty {
                                Text(LocalizedString.setlistInfoTagAdd.localized)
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
                        .background(Color.surfaceSubtle)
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
                        .background(Color.surfaceSubtle)
                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                    }
                    .buttonStyle(.plain)
                }
            } else {
                // 보기 모드 - 태그 표시
                if let tags = setlist.tags, !tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(tags) { tag in
                                SimpleTagChip(name: tag.name, colorHex: tag.colorHex)
                            }
                        }
                    }
                }

                // 메모는 제목 옆 아이콘(팝오버)으로 이동 — 하단 메모 카드 제거 (공간 절약)
            }
        }
        .sheet(isPresented: $showingTagSelection) {
            TagSelectionSheet(selectedTags: $selectedTags)
        }
        .sheet(isPresented: $showingFolderSelection) {
            FolderSelectionSheet(selectedFolder: $selectedFolder)
        }
        .onAppear {
            editedTitle = setlist.title
            editedDate = setlist.performanceDate ?? Date()
            editedNotes = setlist.notes ?? ""
            selectedTags = setlist.tags ?? []
            selectedFolder = setlist.folder
        }
        .onChange(of: isEditing) { _, newValue in
            if !newValue {
                saveSetlistInfo()
            }
        }
    }

    private func saveSetlistInfo() {
        setlist.title = editedTitle
        setlist.performanceDate = editedDate
        setlist.notes = editedNotes.isEmpty ? nil : editedNotes

        // 태그 저장
        setlist.tags = selectedTags

        // 태그 사용 횟수 업데이트
        for tag in selectedTags {
            tag.updateUsageCount()
        }

        // 폴더 저장 (Phase 2)
        setlist.folder = selectedFolder

        setlist.updatedAt = Date()

        try? modelContext.save()
    }
}

#Preview {
    SetlistInfoSection(
        setlist: Setlist(title: "Test", performanceDate: Date(), notes: "Test notes"),
        isEditing: .constant(false)
    )
    .padding()
}
