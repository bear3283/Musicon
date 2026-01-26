//
//  AddFolderView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  View for adding and editing folders (Phase 2)
//

import SwiftUI
import SwiftData

struct AddFolderView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<Folder> { $0.parent == nil }, sort: \Folder.sortOrder) private var rootFolders: [Folder]

    var folderToEdit: Folder?

    @State private var name: String = ""
    @State private var selectedIcon: String = "folder.fill"
    @State private var selectedColor: String = "#D9A521"
    @State private var selectedParent: Folder?
    @State private var showError = false
    @State private var errorMessage = ""

    private var isEditing: Bool {
        folderToEdit != nil
    }

    // Available parent folders (exclude self and descendants when editing)
    private var availableParentFolders: [Folder] {
        if let editing = folderToEdit {
            return rootFolders.filter { folder in
                folder.id != editing.id && !editing.wouldCreateCircularReference(movingTo: folder)
            }
        }
        return rootFolders
    }

    var body: some View {
        NavigationStack {
            Form {
                // Name Section
                Section {
                    TextField(LocalizedString.folderNamePlaceholder.localized, text: $name)
                        .tint(.accentGold)
                } header: {
                    Text(LocalizedString.folderName.localized)
                }

                // Icon Section
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: Spacing.md) {
                        ForEach(Folder.predefinedIcons, id: \.self) { iconName in
                            Button {
                                selectedIcon = iconName
                            } label: {
                                Image(systemName: iconName)
                                    .font(.title2)
                                    .foregroundStyle(selectedIcon == iconName ? Color.accentGold : Color.textSecondary)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        RoundedRectangle(cornerRadius: CornerRadius.small)
                                            .fill(selectedIcon == iconName ? Color.accentGold.opacity(0.15) : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: CornerRadius.small)
                                            .strokeBorder(selectedIcon == iconName ? Color.accentGold : Color.clear, lineWidth: 2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, Spacing.sm)
                } header: {
                    Text(LocalizedString.folderIcon.localized)
                }

                // Color Section
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: Spacing.md) {
                        ForEach(Folder.predefinedColors, id: \.self) { colorHex in
                            Button {
                                selectedColor = colorHex
                            } label: {
                                Circle()
                                    .fill(Color(hex: colorHex) ?? Color.accentGold)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(selectedColor == colorHex ? Color.white : Color.clear, lineWidth: 3)
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(selectedColor == colorHex ? (Color(hex: colorHex) ?? Color.accentGold) : Color.clear, lineWidth: 1)
                                            .padding(3)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, Spacing.sm)
                } header: {
                    Text(LocalizedString.folderColor.localized)
                }

                // Parent Folder Section (only for root folders, max 2 levels)
                if !availableParentFolders.isEmpty && (folderToEdit?.depth ?? 0) < 2 {
                    Section {
                        Picker(LocalizedString.folderParent.localized, selection: $selectedParent) {
                            Text(LocalizedString.folderNoParent.localized)
                                .tag(nil as Folder?)

                            ForEach(availableParentFolders) { folder in
                                HStack {
                                    Image(systemName: folder.iconName)
                                        .foregroundStyle(Color(hex: folder.colorHex) ?? Color.accentGold)
                                    Text(folder.name)
                                }
                                .tag(folder as Folder?)
                            }
                        }
                        .tint(.accentGold)
                    } header: {
                        Text(LocalizedString.folderParent.localized)
                    }
                }

                // Preview Section
                Section {
                    HStack {
                        Spacer()
                        FolderChip(
                            folder: {
                                let preview = Folder(name: name.isEmpty ? "폴더" : name, iconName: selectedIcon, colorHex: selectedColor)
                                return preview
                            }(),
                            isSelected: true
                        )
                        Spacer()
                    }
                    .padding(.vertical, Spacing.sm)
                    .listRowBackground(Color.clear)
                } header: {
                    Text(LocalizedString.sectionPreview.localized)
                }
            }
            .navigationTitle(isEditing ? LocalizedString.folderEdit.localized : LocalizedString.folderAdd.localized)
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
                    Button(isEditing ? LocalizedString.actionDone.localized : LocalizedString.actionAdd.localized) {
                        saveFolder()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let folder = folderToEdit {
                    name = folder.name
                    selectedIcon = folder.iconName
                    selectedColor = folder.colorHex
                    selectedParent = folder.parent
                }
            }
            .alert(LocalizedString.alertValidationTitle.localized, isPresented: $showError) {
                Button(LocalizedString.actionConfirm.localized) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func saveFolder() {
        // Validate
        if let error = Folder.validateName(name) {
            errorMessage = error.errorDescription ?? ""
            showError = true
            return
        }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        if let folder = folderToEdit {
            // Update existing folder
            folder.name = trimmedName
            folder.iconName = selectedIcon
            folder.colorHex = selectedColor
            folder.parent = selectedParent
            folder.updatedAt = Date()
        } else {
            // Create new folder
            let newFolder = Folder(
                name: trimmedName,
                iconName: selectedIcon,
                colorHex: selectedColor,
                parent: selectedParent
            )

            // Set sort order to be at the end
            let maxOrder = rootFolders.map { $0.sortOrder }.max() ?? 0
            newFolder.sortOrder = maxOrder + 1

            modelContext.insert(newFolder)
        }

        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Preview

#Preview("Add Folder") {
    AddFolderView()
        .modelContainer(for: Folder.self, inMemory: true)
}

#Preview("Edit Folder") {
    AddFolderView(folderToEdit: Folder(name: "주일예배", iconName: "music.note", colorHex: "#FF6B6B"))
        .modelContainer(for: Folder.self, inMemory: true)
}
