//
//  AddSectionView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

struct AddSectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let song: Song
    var initialType: SectionType = .verse

    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .onAppear {
            selectedType = initialType
        }
    }

    // MARK: - iPhone Layout

    private var iPhoneLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                previewBlock

                VStack(spacing: 24) {
                    typeSelectorBlock

                    if selectedType == .custom {
                        customNameBlock
                    }

                    labelBlock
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

    // MARK: - iPad Layout

    private var iPadLayout: some View {
        HStack(spacing: 0) {
            Form {
                Section(LocalizedString.sectionType.localized) {
                    Picker(LocalizedString.sectionTypePicker.localized, selection: $selectedType) {
                        ForEach(SectionType.allCases) { type in
                            Label {
                                Text(type.displayName)
                            } icon: {
                                Image(systemName: type.icon)
                                    .foregroundStyle(type.color(context: modelContext))
                            }
                            .tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if selectedType == .custom {
                    Section(LocalizedString.sectionCustomName.localized) {
                        TextField(LocalizedString.sectionCustomNameInput.localized, text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionNumberOptional.localized)
                } footer: {
                    Text(LocalizedString.sectionLabelInputFooter.localized)
                }
            }
            .frame(maxWidth: .infinity)

            Divider()

            VStack {
                Text(LocalizedString.sectionPreview.localized)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                VStack(spacing: 16) {
                    let previewColor = selectedType.color(context: modelContext)
                    Image(systemName: selectedType.icon)
                        .font(.system(size: 60))
                        .foregroundStyle(previewColor)
                    Text(previewLabel)
                        .font(.system(size: 48, weight: .bold))
                        .foregroundStyle(previewColor)
                }
                .padding(32)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(selectedType.color(context: modelContext).opacity(0.15))
                )

                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6).opacity(0.3))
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

    // MARK: - Shared Blocks

    private var previewBlock: some View {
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
    }

    private var typeSelectorBlock: some View {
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
    }

    private var customNameBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sectionCustomName.localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                .textFieldStyle(.roundedBorder)
                .autocapitalization(.none)
        }
    }

    private var labelBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sectionNumberOptional.localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                .textFieldStyle(.roundedBorder)
                .autocapitalization(.none)
        }
    }

    // MARK: - Helpers

    private var previewLabel: String {
        let baseName: String
        if selectedType == .custom && !customName.isEmpty {
            baseName = customName
        } else {
            baseName = SectionDefaultsManager.getButtonText(for: selectedType, context: modelContext)
        }
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func addSection() {
        if song.sections == nil { song.sections = [] }

        let section = SongSection(
            type: selectedType,
            order: song.sections?.count ?? 0,
            customLabel: customLabel.isEmpty ? nil : customLabel,
            customName: customName.isEmpty ? nil : customName
        )
        section.song = song
        song.sections?.append(section)
        modelContext.insert(section)
        song.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    AddSectionView(song: Song(title: "Test"))
        .modelContainer(for: Song.self, inMemory: true)
}
