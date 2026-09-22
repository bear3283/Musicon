//
//  EditSetlistItemSectionLabelView.swift
//  Musicon
//
//  Extracted from SetlistItemStructureSection.swift on 2026-03-26
//

import SwiftUI
import SwiftData

struct EditSetlistItemSectionLabelView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let section: SetlistItemSection
    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""
    @State private var showingDeleteAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(spacing: 12) {
                        Text(LocalizedString.sectionPreview.localized)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            let previewColor = selectedType.color(context: modelContext)
                            Image(systemName: selectedType.icon)
                                .font(.title)
                                .foregroundStyle(previewColor)
                            Text(previewLabel)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(previewColor)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(selectedType.color(context: modelContext).opacity(0.15))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(selectedType.color(context: modelContext).opacity(0.3), lineWidth: 2)
                                )
                        )
                    }
                    .padding()
                    .background(Color(.systemGray6).opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    VStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(LocalizedString.sectionType.localized)
                                .font(.headline)

                            Menu {
                                ForEach(SectionType.allCases) { type in
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedType = type
                                        }
                                    } label: {
                                        Label {
                                            Text(type.displayName)
                                        } icon: {
                                            Image(systemName: type.icon)
                                                .foregroundStyle(type.color(context: modelContext))
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: selectedType.icon)
                                        .foregroundStyle(selectedType.color(context: modelContext))
                                    Text(selectedType.displayName)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        if selectedType == .custom {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(LocalizedString.sectionCustomName.localized)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                                    .textFieldStyle(.roundedBorder)
                                    .autocapitalization(.none)
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(LocalizedString.sectionLabel.localized)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            TextField(LocalizedString.sectionLabelExamplePlaceholder.localized, text: $customLabel)
                                .textFieldStyle(.roundedBorder)
                                .autocapitalization(.none)
                        }

                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            Label(LocalizedString.sectionDelete.localized, systemImage: "trash")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .foregroundStyle(.red)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(LocalizedString.sectionEdit.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) { saveLabel() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentGold)
                }
            }
            .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) { }
                Button(LocalizedString.actionDelete.localized, role: .destructive) { deleteSection() }
            } message: {
                Text(LocalizedString.sectionDeleteConfirm.localized)
            }
            .onAppear {
                selectedType = section.type ?? .verse
                customLabel = section.customLabel ?? ""
                customName = section.customName ?? ""
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func saveLabel() {
        section.type = selectedType
        section.customLabel = customLabel.isEmpty ? nil : customLabel
        section.customName = customName.isEmpty ? nil : customName
        section.setlistItem?.setlist?.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }

    private func deleteSection() {
        guard let item = section.setlistItem else {
            dismiss()
            return
        }

        if let index = item.sections?.firstIndex(where: { $0.id == section.id }) {
            item.sections?.remove(at: index)
            modelContext.delete(section)
            let sortedSections = (item.sections ?? []).sorted { $0.order < $1.order }
            for (index, section) in sortedSections.enumerated() {
                section.order = index
            }
            item.setlist?.updatedAt = Date()
            try? modelContext.save()
        }

        dismiss()
    }
}
