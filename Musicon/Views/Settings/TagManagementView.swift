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

    @Query(sort: [SortDescriptor(\Tag.usageCount, order: .reverse), SortDescriptor(\Tag.name)])
    private var tags: [Tag]

    @State private var showingAddTag = false
    @State private var tagToEdit: Tag?
    @State private var tagToDelete: Tag?
    @State private var showingDeleteAlert = false

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            List {
                if tags.isEmpty {
                    emptyStateView
                } else {
                    tagsSection
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(LocalizedString.tagManagement.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddTag = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.brandAccent)
                }
                .accessibilityLabel(LocalizedString.tagAdd.localized)
            }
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

    // MARK: - Actions

    private func deleteTag(_ tag: Tag) {
        modelContext.delete(tag)
        tagToDelete = nil
    }
}

// MARK: - Tag Management Row

struct TagManagementRow: View {
    @Bindable var tag: Tag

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

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(Color.textTertiary)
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
