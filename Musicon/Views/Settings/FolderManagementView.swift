//
//  FolderManagementView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Folder management view for organizing songs and setlists (Phase 2)
//

import SwiftUI
import SwiftData

struct FolderManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Folder.sortOrder) private var allFolders: [Folder]

    @State private var showingAddFolder = false
    @State private var folderToEdit: Folder?
    @State private var folderToDelete: Folder?

    // Filter to show only root folders (parent == nil)
    private var rootFolders: [Folder] {
        allFolders.filter { $0.parent == nil }
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            List {
                if allFolders.isEmpty {
                    VStack(spacing: Spacing.md) {
                        Image(systemName: "folder")
                            .font(.system(size: 48))
                            .foregroundStyle(Color.textTertiary)

                        Text(LocalizedString.folderEmpty.localized)
                            .font(.sectionTitle)
                            .foregroundStyle(Color.textSecondary)

                        Text(LocalizedString.folderEmptyDescription.localized)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textTertiary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.xxl)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(rootFolders) { folder in
                        FolderListItem(
                            folder: folder,
                            onEdit: { folderToEdit = folder },
                            onDelete: { folderToDelete = folder }
                        )
                        .listRowBackground(v2RowBackground)
                        .listRowSeparator(.hidden)

                        if let children = folder.children, !children.isEmpty {
                            ForEach(children.sorted(by: { $0.sortOrder < $1.sortOrder })) { childFolder in
                                FolderListItem(
                                    folder: childFolder,
                                    indentLevel: 1,
                                    onEdit: { folderToEdit = childFolder },
                                    onDelete: { folderToDelete = childFolder }
                                )
                                .listRowBackground(v2RowBackground)
                                .listRowSeparator(.hidden)
                            }
                        }
                    }
                    .onDelete(perform: deleteFolder)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(LocalizedString.folderManagement.localized)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddFolder = true
                } label: {
                    Image(systemName: "plus.circle")
                        .foregroundStyle(Color.brandAccent)
                }
            }
        }
        .sheet(isPresented: $showingAddFolder) {
            AddFolderView()
        }
        .sheet(item: $folderToEdit) { folder in
            AddFolderView(folderToEdit: folder)
        }
        .alert(LocalizedString.folderDeleteConfirm.localized, isPresented: Binding(
            get: { folderToDelete != nil },
            set: { if !$0 { folderToDelete = nil } }
        )) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                folderToDelete = nil
            }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                if let folder = folderToDelete {
                    performDelete(folder)
                    folderToDelete = nil
                }
            }
        } message: {
            if let folder = folderToDelete {
                Text(LocalizedString.folderDeleteMessage.localized(folder.name))
            }
        }
    }

    private func deleteFolder(at offsets: IndexSet) {
        for index in offsets {
            let folder = rootFolders[index]
            folderToDelete = folder
        }
    }

    private func performDelete(_ folder: Folder) {
        // Check if folder has subfolders
        if let children = folder.children, !children.isEmpty {
            // Move children to parent (or root if no parent)
            for child in children {
                child.parent = folder.parent
            }
        }

        // Items in folder will have folder set to nil automatically (deleteRule: .nullify)
        modelContext.delete(folder)
        try? modelContext.save()
    }

    private var v2RowBackground: some View {
        RoundedRectangle(cornerRadius: CornerRadius.medium)
            .fill(Color.surfaceCard)
            .ambientShadow(intensity: 0.5)
            .padding(.vertical, 1)
    }
}

// MARK: - Folder List Item

struct FolderListItem: View {
    let folder: Folder
    var indentLevel: Int = 0
    var onEdit: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Indentation
            if indentLevel > 0 {
                ForEach(0..<indentLevel, id: \.self) { _ in
                    Rectangle()
                        .fill(Color.clear)
                        .frame(width: 16)
                }
            }

            // Icon
            Image(systemName: folder.iconName)
                .font(.title3)
                .foregroundStyle(Color(hex: folder.colorHex))
                .frame(width: 28)

            // Name and counts
            VStack(alignment: .leading, spacing: 2) {
                Text(folder.name)
                    .font(.bodyLarge)
                    .foregroundStyle(Color.textPrimary)

                HStack(spacing: Spacing.sm) {
                    if folder.songCount > 0 {
                        Label("\(folder.songCount)", systemImage: "music.note")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                    if folder.setlistCount > 0 {
                        Label("\(folder.setlistCount)", systemImage: "music.note.list")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                    if let children = folder.children, !children.isEmpty {
                        Label("\(children.count)", systemImage: "folder")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, Spacing.xs)
        .contentShape(Rectangle())
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // role: .destructive 제거 — 확인 알럿 전 행이 미리 접혔다 되돌아오는 혼란 방지
            Button {
                onDelete()
            } label: {
                Label(LocalizedString.actionDelete.localized, systemImage: "trash")
            }
            .tint(.red)

            Button {
                onEdit()
            } label: {
                Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
            }
            .tint(.blue)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        FolderManagementView()
    }
    .modelContainer(for: [Folder.self, Song.self, Setlist.self], inMemory: true)
}
