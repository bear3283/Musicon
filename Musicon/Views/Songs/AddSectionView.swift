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
            Form {
                // Custom이 아닐 때만 섹션 타입 선택 표시
                if initialType != .custom {
                    Section(LocalizedString.sectionType.localized) {
                        Picker(LocalizedString.sectionType.localized, selection: $selectedType) {
                            ForEach(SectionType.allCases) { type in
                                HStack {
                                    Text(type.displayName)
                                    Spacer()
                                    Text("(\(type.rawValue))")
                                        .foregroundStyle(.secondary)
                                }
                                .tag(type)
                            }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    }
                }

                // Custom 타입일 때 이름 입력
                if selectedType == .custom {
                    Section(LocalizedString.sectionCustomName.localized) {
                        TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text(LocalizedString.sectionLabel.localized)
                } footer: {
                    Text(LocalizedString.sectionLabelInputFooter.localized)
                }

                Section {
                    HStack {
                        Text(LocalizedString.sectionPreviewName.localized)
                        Spacer()
                        Text(previewLabel)
                            .font(.headline)
                            .foregroundStyle(Color.accentGold)
                    }
                } header: {
                    Text(LocalizedString.sectionPreview.localized)
                }
            }
            .navigationTitle(LocalizedString.sectionAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSection()
                    }
                }
            }
            .onAppear {
                selectedType = initialType
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue

        if customLabel.isEmpty {
            return baseName
        } else {
            return "\(baseName)\(customLabel)"
        }
    }

    private func addSection() {
        // 옵셔널 배열 초기화
        if song.sections == nil {
            song.sections = []
        }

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
