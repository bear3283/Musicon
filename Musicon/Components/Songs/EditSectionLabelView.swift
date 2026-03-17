//
//  EditSectionLabelView.swift
//  Musicon
//
//  Extracted from SongStructureSection.swift
//  Section label editor with iPhone/iPad adaptive layouts
//

import SwiftUI
import SwiftData

struct EditSectionLabelView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let section: SongSection
    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""
    @State private var showingDeleteAlert = false

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .onAppear {
            selectedType = section.type ?? .verse
            customLabel = section.customLabel ?? ""
            customName = section.customName ?? ""
        }
    }

    // MARK: - iPhone Layout (옵션 2: 인터랙티브 프리뷰)
    private var iPhoneLayout: some View {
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

                // 편집 폼
                VStack(spacing: 24) {
                    // 섹션 타입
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

                    // 커스텀 입력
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
                        Text(LocalizedString.sectionNumberOptional.localized)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField(LocalizedString.sectionNumberPlaceholder.localized, text: $customLabel)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                    }

                    // 삭제 버튼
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
                Button(LocalizedString.actionCancel.localized) {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(LocalizedString.actionDone.localized) {
                    saveLabel()
                }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentGold)
            }
        }
        .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                deleteSection()
            }
        } message: {
            Text(LocalizedString.sectionDeleteConfirm.localized)
        }
    }

    // MARK: - iPad Layout (옵션 4: 스플릿 뷰)
    private var iPadLayout: some View {
        HStack(spacing: 0) {
            // 왼쪽: 편집 폼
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

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label(LocalizedString.sectionDelete.localized, systemImage: "trash")
                    }
                }
            }
            .frame(maxWidth: .infinity)

            Divider()

            // 오른쪽: 실시간 미리보기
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
        .navigationTitle(LocalizedString.sectionEdit.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(LocalizedString.actionCancel.localized) {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(LocalizedString.actionDone.localized) {
                    saveLabel()
                }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentGold)
            }
        }
        .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                deleteSection()
            }
        } message: {
            Text(LocalizedString.sectionDeleteConfirm.localized)
        }
    }

    // MARK: - Helper Methods
    private var previewLabel: String {
        let baseName: String
        if selectedType == .custom && !customName.isEmpty {
            baseName = customName
        } else {
            baseName = SectionDefaultsManager.getButtonText(for: selectedType, context: modelContext)
        }

        if customLabel.isEmpty {
            return baseName
        } else {
            return "\(baseName)\(customLabel)"
        }
    }

    private func saveLabel() {
        section.type = selectedType
        section.customLabel = customLabel.isEmpty ? nil : customLabel
        section.customName = customName.isEmpty ? nil : customName
        section.song?.updatedAt = Date()

        try? modelContext.save()
        dismiss()
    }

    private func deleteSection() {
        guard let song = section.song else {
            dismiss()
            return
        }

        if let index = song.sections?.firstIndex(where: { $0.id == section.id }) {
            song.sections?.remove(at: index)
            modelContext.delete(section)

            let sortedSections = (song.sections ?? []).sorted { $0.order < $1.order }
            for (index, section) in sortedSections.enumerated() {
                section.order = index
            }

            song.updatedAt = Date()
            try? modelContext.save()
        }

        dismiss()
    }
}
