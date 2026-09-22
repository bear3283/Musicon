//
//  AddSetlistItemSectionView.swift
//  Musicon
//
//  Extracted from SetlistItemStructureSection.swift on 2026-03-26
//

import SwiftUI
import SwiftData

struct AddSetlistItemSectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem

    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 큰 프리뷰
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
                    }
                    .padding()
                }
            }
            .navigationTitle(LocalizedString.sectionAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) { addSection() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func addSection() {
        if item.sections == nil { item.sections = [] }
        let section = SetlistItemSection(
            type: selectedType,
            order: item.sections?.count ?? 0,
            customLabel: customLabel.isEmpty ? nil : customLabel,
            customName: customName.isEmpty ? nil : customName
        )
        section.setlistItem = item
        item.sections?.append(section)
        modelContext.insert(section)
        item.setlist?.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }
}
