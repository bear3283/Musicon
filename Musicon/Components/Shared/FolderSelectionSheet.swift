//
//  FolderSelectionSheet.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Sheet for selecting folder to assign to songs/setlists (Phase 2)
//

import SwiftUI
import SwiftData

struct FolderSelectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Folder.sortOrder) private var allFolders: [Folder]

    @Binding var selectedFolder: Folder?

    @State private var showingAddFolder = false

    // Filter to show only root folders (parent == nil)
    private var rootFolders: [Folder] {
        allFolders.filter { $0.parent == nil }
    }

    var body: some View {
        NavigationStack {
            List {
                // "No Folder" option
                Button {
                    selectedFolder = nil
                    dismiss()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "folder.badge.minus")
                            .font(.title3)
                            .foregroundStyle(Color.textSecondary)
                            .frame(width: 28)

                        Text(LocalizedString.folderNoParent.localized)
                            .font(.bodyLarge)
                            .foregroundStyle(Color.textPrimary)

                        Spacer()

                        if selectedFolder == nil {
                            Image(systemName: "checkmark")
                                .font(.bodyMedium)
                                .foregroundStyle(Color.accentGold)
                        }
                    }
                }
                .buttonStyle(.plain)

                // Folder list
                if !rootFolders.isEmpty {
                    Section {
                        ForEach(rootFolders) { folder in
                            FolderSelectionRow(
                                folder: folder,
                                selectedFolder: $selectedFolder,
                                onSelect: { dismiss() }
                            )

                            // Show children if any
                            if let children = folder.children, !children.isEmpty {
                                ForEach(children.sorted(by: { $0.sortOrder < $1.sortOrder })) { childFolder in
                                    FolderSelectionRow(
                                        folder: childFolder,
                                        selectedFolder: $selectedFolder,
                                        indentLevel: 1,
                                        onSelect: { dismiss() }
                                    )
                                }
                            }
                        }
                    }
                }

                // Empty state
                if allFolders.isEmpty {
                    VStack(spacing: Spacing.md) {
                        Image(systemName: "folder")
                            .font(.system(size: 40))
                            .foregroundStyle(Color.textTertiary)

                        Text(LocalizedString.folderEmpty.localized)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textSecondary)

                        Button {
                            showingAddFolder = true
                        } label: {
                            Label(LocalizedString.folderAdd.localized, systemImage: "plus")
                                .font(.bodyMedium)
                                .foregroundStyle(Color.accentGold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.xl)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle(LocalizedString.folderSelectFolder.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddFolder = true
                    } label: {
                        Image(systemName: "plus.circle")
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }
            .sheet(isPresented: $showingAddFolder) {
                AddFolderView()
            }
        }
    }
}

// MARK: - Folder Selection Row

struct FolderSelectionRow: View {
    let folder: Folder
    @Binding var selectedFolder: Folder?
    var indentLevel: Int = 0
    var onSelect: () -> Void

    var body: some View {
        Button {
            selectedFolder = folder
            onSelect()
        } label: {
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
                    .foregroundStyle(Color(hex: folder.colorHex) ?? Color.accentGold)
                    .frame(width: 28)

                // Name
                Text(folder.name)
                    .font(.bodyLarge)
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                // Item count
                if folder.totalItemCount > 0 {
                    Text("\(folder.totalItemCount)")
                        .font(.labelMedium)
                        .foregroundStyle(Color.textTertiary)
                }

                // Checkmark
                if selectedFolder?.id == folder.id {
                    Image(systemName: "checkmark")
                        .font(.bodyMedium)
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    FolderSelectionSheet(selectedFolder: .constant(nil))
        .modelContainer(for: [Folder.self, Song.self, Setlist.self], inMemory: true)
}
