//
//  AddTagView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  View for adding or editing a tag
//

import SwiftUI
import SwiftData

struct AddTagView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var existingTags: [Tag]

    var editingTag: Tag?

    @State private var name: String = ""
    @State private var selectedColorHex: String = Tag.randomColor()
    @State private var showingError = false
    @State private var errorMessage = ""

    private var isEditing: Bool {
        editingTag != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                // Tag Name
                Section {
                    TextField(LocalizedString.tagNamePlaceholder.localized, text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                } header: {
                    Text(LocalizedString.tagName.localized)
                }

                // Color Selection
                Section {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 12) {
                        ForEach(Tag.predefinedColors, id: \.self) { colorHex in
                            ColorButton(
                                colorHex: colorHex,
                                isSelected: selectedColorHex == colorHex,
                                action: { selectedColorHex = colorHex }
                            )
                        }
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text(LocalizedString.tagColor.localized)
                }

                // Preview
                Section {
                    HStack {
                        Spacer()
                        previewChip
                        Spacer()
                    }
                    .padding(.vertical, 8)
                } header: {
                    Text(LocalizedString.tagPreview.localized)
                }
            }
            .navigationTitle(isEditing ? LocalizedString.tagEdit.localized : LocalizedString.tagAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        saveTag()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .foregroundStyle(
                        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? Color.textTertiary
                        : Color.accentGold
                    )
                }
            }
            .alert(LocalizedString.errorTitle.localized, isPresented: $showingError) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .onAppear {
                if let tag = editingTag {
                    name = tag.name
                    selectedColorHex = tag.colorHex
                }
            }
        }
    }

    // MARK: - Preview Chip

    private var previewChip: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color(hex: selectedColorHex) ?? Color.accentGold)
                .frame(width: 8, height: 8)

            Text(name.isEmpty ? LocalizedString.tagNamePlaceholder.localized : name)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(name.isEmpty ? Color.textTertiary : Color.textPrimary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill((Color(hex: selectedColorHex) ?? Color.accentGold).opacity(0.15))
        )
    }

    // MARK: - Actions

    private func saveTag() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)

        // Validation
        guard !trimmedName.isEmpty else {
            errorMessage = LocalizedString.errorEmptyTagName.localized
            showingError = true
            return
        }

        guard trimmedName.count <= 20 else {
            errorMessage = LocalizedString.errorTagNameTooLong.localized
            showingError = true
            return
        }

        // Check for duplicate name (except when editing the same tag)
        let isDuplicate = existingTags.contains { tag in
            tag.name.lowercased() == trimmedName.lowercased() && tag.id != editingTag?.id
        }

        if isDuplicate {
            errorMessage = LocalizedString.errorDuplicateTagName.localized
            showingError = true
            return
        }

        if let tag = editingTag {
            // Update existing tag
            tag.name = trimmedName
            tag.colorHex = selectedColorHex
        } else {
            // Create new tag
            let newTag = Tag(name: trimmedName, colorHex: selectedColorHex)
            modelContext.insert(newTag)
        }

        dismiss()
    }
}

// MARK: - Color Button

struct ColorButton: View {
    let colorHex: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(Color(hex: colorHex) ?? Color.gray)
                .frame(width: 40, height: 40)
                .overlay {
                    if isSelected {
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 3)
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }
                }
                .shadow(color: isSelected ? (Color(hex: colorHex) ?? Color.gray).opacity(0.5) : .clear, radius: 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LocalizedString.tagColorSelectA11y.localized)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview("Add Tag") {
    AddTagView()
        .modelContainer(for: Tag.self, inMemory: true)
}

#Preview("Edit Tag") {
    AddTagView(editingTag: Tag(name: "Gospel", colorHex: "#FF6B6B"))
        .modelContainer(for: Tag.self, inMemory: true)
}
