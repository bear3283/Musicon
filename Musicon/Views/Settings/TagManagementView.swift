//
//  TagManagementView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Tag management view for creating, editing, and deleting tags
//

import SwiftUI
import SwiftData

struct TagManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [SortDescriptor(\Tag.name)])  // 가나다 순
    private var tags: [Tag]

    @State private var showingAddTag = false
    @State private var tagToEdit: Tag?
    @State private var tagToDelete: Tag?
    @State private var showingDeleteAlert = false

    // MARK: - 일괄 삭제
    // 곡 목록(SongListView)의 선택 모드와 같은 방식 — List(selection:) + editMode.active.
    @State private var isSelectionMode = false
    @State private var selectedTagIDs: Set<UUID> = []
    @State private var showingBulkDeleteAlert = false

    private var selectedTags: [Tag] {
        tags.filter { selectedTagIDs.contains($0.id) }
    }

    /// 선택된 태그 중 실제로 곡·콘티에 붙어 있는 개수.
    /// 경고문에 이 숫자를 보여줘야 사용자가 "곡도 지워지나?"를 판단할 수 있다.
    private var selectedInUseCount: Int {
        selectedTags.filter { ($0.songs?.isEmpty == false) || ($0.setlists?.isEmpty == false) }.count
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            List(selection: isSelectionMode ? $selectedTagIDs : .constant(Set<UUID>())) {
                if tags.isEmpty {
                    emptyStateView
                } else {
                    tagsSection
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .environment(\.editMode, isSelectionMode ? .constant(.active) : .constant(.inactive))
        }
        .navigationTitle(LocalizedString.tagManagement.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: Spacing.sm) {
                    if !tags.isEmpty {
                        Button {
                            withAnimation(MusiconMotion.transition) {
                                isSelectionMode.toggle()
                                if !isSelectionMode { selectedTagIDs.removeAll() }
                            }
                        } label: {
                            Image(systemName: isSelectionMode ? "xmark.circle.fill" : "checkmark.circle")
                                .foregroundStyle(isSelectionMode ? Color.secondary : Color.brandAccent)
                        }
                        .accessibilityLabel(
                            isSelectionMode
                                ? LocalizedString.tagDeselectMode.localized
                                : LocalizedString.tagSelectMode.localized
                        )
                        .sensoryFeedback(MusiconHaptic.selection, trigger: isSelectionMode)
                    }

                    if !isSelectionMode {
                        Button {
                            showingAddTag = true
                        } label: {
                            Image(systemName: "plus")
                                .foregroundStyle(Color.brandAccent)
                        }
                        .accessibilityLabel(LocalizedString.tagAdd.localized)
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if isSelectionMode {
                selectionActionBar
            }
        }
        .alert(LocalizedString.tagBulkDeleteConfirm.localized, isPresented: $showingBulkDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                deleteSelectedTags()
            }
        } message: {
            Text(bulkDeleteMessage)
        }
        .sheet(isPresented: $showingAddTag) {
            AddTagView()
        }
        .sheet(item: $tagToEdit) { tag in
            AddTagView(editingTag: tag)
        }
        .alert(LocalizedString.tagDeleteConfirm.localized, isPresented: $showingDeleteAlert, presenting: tagToDelete) { tag in
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                tagToDelete = nil
            }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                deleteTag(tag)
            }
        } message: { tag in
            Text(LocalizedString.tagDeleteMessage.localized.replacingOccurrences(of: "%@", with: tag.name))
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        Section {
            VStack(spacing: Spacing.lg) {
                Image(systemName: "tag")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.textTertiary)

                Text(LocalizedString.tagEmpty.localized)
                    .font(.titleMedium)
                    .foregroundStyle(Color.textPrimary)

                Text(LocalizedString.tagEmptyDescription.localized)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)

                Button {
                    showingAddTag = true
                } label: {
                    Label(LocalizedString.tagAdd.localized, systemImage: "plus")
                }
                .buttonStyle(GoldButtonStyle())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.xxl)
        }
        .listRowBackground(Color.clear)
    }

    // MARK: - Tags Section

    private var tagsSection: some View {
        Section {
            ForEach(tags) { tag in
                Group {
                    // 선택 모드에서는 탭 제스처·스와이프를 달지 않는다.
                    // 붙여두면 행 탭을 가로채 선택 토글이 먹지 않는다.
                    if isSelectionMode {
                        TagManagementRow(tag: tag, showsChevron: false)
                            .tag(tag.id)
                    } else {
                        TagManagementRow(tag: tag)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                tagToEdit = tag
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                // role: .destructive 제거 — 확인 알럿 전 행이 미리 접혔다 되돌아오는 혼란 방지
                                Button {
                                    tagToDelete = tag
                                    showingDeleteAlert = true
                                } label: {
                                    Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                }
                                .tint(.red)

                                Button {
                                    tagToEdit = tag
                                } label: {
                                    Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
                                }
                                .tint(Color.brandAccent)
                            }
                    }
                }
                    .listRowBackground(
                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                            .fill(Color.surfaceCard)
                            .ambientShadow(intensity: 0.5)
                            .padding(.vertical, 1)
                    )
                    .listRowSeparator(.hidden)
            }
        } header: {
            Text(String(format: LocalizedString.templateCountFormat.localized, tags.count))
                .font(.labelLarge)
                .textCase(nil)
        } footer: {
            Text(LocalizedString.tagManagementDescription.localized)
                .font(.cardCaption)
        }
    }

    // MARK: - Selection Action Bar

    private var selectionActionBar: some View {
        HStack(spacing: 10) {
            Text(LocalizedString.tagSelectedCount.localized(selectedTagIDs.count))
                .font(.cardSubtitle)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Spacer(minLength: 4)

            // 전체 선택 → 삭제가 "모두 삭제" 경로다.
            // 한 번에 지우는 버튼을 따로 두면 오탭 위험이 커서 두 단계로 나눴다.
            Button {
                if selectedTagIDs.count == tags.count {
                    selectedTagIDs.removeAll()
                } else {
                    selectedTagIDs = Set(tags.map { $0.id })
                }
            } label: {
                Text(
                    selectedTagIDs.count == tags.count
                        ? LocalizedString.tagDeselectAll.localized
                        : LocalizedString.tagSelectAll.localized
                )
                .font(.cardSubtitle)
                .lineLimit(1)
                .fixedSize()
            }

            Button {
                showingBulkDeleteAlert = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "trash")
                    Text(LocalizedString.actionDelete.localized)
                }
                .font(.cardSubtitle.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(selectedTagIDs.isEmpty ? Color.gray : Color.red)
                .clipShape(Capsule())
                .fixedSize()
            }
            .disabled(selectedTagIDs.isEmpty)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(.ultraThinMaterial)
    }

    /// 사용 중인 태그가 섞여 있으면 그 개수까지 알린다.
    /// "곡과 콘티는 유지된다"는 문장이 핵심 — 사용자가 가장 걱정하는 지점이다.
    private var bulkDeleteMessage: String {
        let total = selectedTagIDs.count
        let inUse = selectedInUseCount
        if inUse > 0 {
            return LocalizedString.tagBulkDeleteMessageInUse.localized(total, inUse)
        }
        return LocalizedString.tagBulkDeleteMessage.localized(total)
    }

    // MARK: - Actions

    private func deleteTag(_ tag: Tag) {
        modelContext.delete(tag)
        tagToDelete = nil
        try? modelContext.save()
    }

    private func deleteSelectedTags() {
        for tag in selectedTags {
            modelContext.delete(tag)
        }
        // 일괄 삭제는 autosave에 맡기지 않고 명시적으로 저장한다.
        try? modelContext.save()

        withAnimation(MusiconMotion.transition) {
            selectedTagIDs.removeAll()
            isSelectionMode = false
        }
    }
}

// MARK: - Tag Management Row

struct TagManagementRow: View {
    @Bindable var tag: Tag
    /// 선택 모드에서는 탭해도 편집으로 들어가지 않으므로 꺾쇠를 숨긴다.
    var showsChevron: Bool = true

    var body: some View {
        HStack(spacing: Spacing.md) {
            Circle()
                .fill(Color(hex: tag.colorHex))
                .frame(width: 16, height: 16)

            VStack(alignment: .leading, spacing: 2) {
                Text(tag.name)
                    .font(.bodyLarge)
                    .foregroundStyle(Color.textPrimary)

                Text(usageText)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer()

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)
            }
        }
        .padding(.vertical, 4)
    }

    private var usageText: String {
        let songCount = tag.songs?.count ?? 0
        let setlistCount = tag.setlists?.count ?? 0

        if songCount == 0 && setlistCount == 0 {
            return LocalizedString.tagNotUsed.localized
        }

        var parts: [String] = []
        if songCount > 0 {
            parts.append(String(format: LocalizedString.tagSongCount.localized, songCount))
        }
        if setlistCount > 0 {
            parts.append(String(format: LocalizedString.tagSetlistCount.localized, setlistCount))
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    NavigationStack {
        TagManagementView()
    }
    .modelContainer(for: [Tag.self, Song.self, Setlist.self], inMemory: true)
}
