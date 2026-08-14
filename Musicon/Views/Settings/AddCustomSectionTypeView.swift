//
//  AddCustomSectionTypeView.swift
//  Musicon
//
//  Created by Claude Code on 2025-10-30.
//  Add new custom section type
//

import SwiftUI
import SwiftData

struct AddCustomSectionTypeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \CustomSectionType.order) private var existingSections: [CustomSectionType]

    @State private var name: String = ""
    @State private var selectedColor: Color = .blue

    // 추천 색상
    let recommendedColors: [Color] = [
        .red, .orange, .yellow, .green, .blue, .purple, .pink,
        Color(red: 0.0, green: 0.5, blue: 0.0), // Dark green
        Color(red: 0.5, green: 0.0, blue: 0.5), // Dark purple
        Color(red: 0.0, green: 0.5, blue: 0.5), // Teal
        Color(red: 0.5, green: 0.25, blue: 0.0), // Brown
        Color(red: 0.7, green: 0.3, blue: 0.3), // Dark red
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.sectionInfoHeader.localized) {
                    TextField(LocalizedString.sectionNameLabel.localized, text: $name)
                        .autocapitalization(.none)
                }

                Section {
                    // 추천 색상 그리드
                    LazyVGrid(columns: [
                        GridItem(.adaptive(minimum: 50), spacing: 16)
                    ], spacing: 16) {
                        ForEach(recommendedColors, id: \.self) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                Circle()
                                    .fill(color)
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(
                                                selectedColor.hexString == color.hexString ? Color.accentGold : Color.clear,
                                                lineWidth: 3
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, Spacing.sm)

                    // 커스텀 색상 선택
                    ColorPicker(LocalizedString.sectionColorHeader.localized, selection: $selectedColor)
                } header: {
                    Text(LocalizedString.sectionColorHeader.localized)
                }

                Section {
                    HStack(spacing: Spacing.md) {
                        Circle()
                            .fill(selectedColor)
                            .frame(width: 32, height: 32)

                        Text(name.isEmpty ? LocalizedString.sectionNameLabel.localized : name)
                            .font(.titleMedium)
                            .foregroundStyle(name.isEmpty ? Color.textSecondary : Color.textPrimary)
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
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        saveCustomSection()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                    .disabled(name.isEmpty)
                }
            }
        }
    }

    private func saveCustomSection() {
        let section = CustomSectionType(
            name: name,
            colorHex: selectedColor.hexString,
            order: existingSections.count
        )

        modelContext.insert(section)
        try? modelContext.save()

        dismiss()
    }
}

// MARK: - Edit Custom Section Type

struct EditCustomSectionTypeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let section: CustomSectionType

    @State private var name: String = ""
    @State private var buttonText: String = ""
    @State private var selectedColor: Color = .blue
    @State private var showingDeleteAlert = false
    @State private var showingColorPicker = false

    var body: some View {
        NavigationStack {
            List {
                // 섹션 정보 + 미리보기
                Section {
                    HStack(spacing: Spacing.md) {
                        // 왼쪽: 섹션 정보
                        HStack(spacing: Spacing.md) {
                            Button {
                                showingColorPicker = true
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(selectedColor)
                                        .frame(width: 40, height: 40)

                                    // 색상 변경 아이콘 오버레이
                                    Circle()
                                        .fill(Color.black.opacity(0.3))
                                        .frame(width: 40, height: 40)
                                        .overlay {
                                            Image(systemName: "paintbrush.fill")
                                                .font(.caption)
                                                .foregroundStyle(.white)
                                        }
                                        .opacity(0.8)
                                }
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(name.isEmpty ? LocalizedString.sectionCustom.localized : name)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.textPrimary)

                                Text(LocalizedString.sectionCustomSectionType.localized)
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }

                        Spacer()

                        // 오른쪽: 미리보기
                        VStack(alignment: .trailing, spacing: 6) {
                            // 버튼 미리보기
                            HStack(spacing: 4) {
                                Text(LocalizedString.sectionButtonPreview.localized)
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)

                                Text(previewButtonText)
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(selectedColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(selectedColor.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }

                            // 생성될 섹션 미리보기
                            HStack(spacing: 4) {
                                Text(LocalizedString.sectionCreatedPreview.localized)
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)

                                Text(name.isEmpty ? LocalizedString.sectionNameLabel.localized : name)
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(selectedColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(selectedColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                        }
                    }
                    .padding(.vertical, Spacing.sm)
                } header: {
                    Text(LocalizedString.sectionInfoHeader.localized)
                } footer: {
                    Text(LocalizedString.sectionColorTapHint.localized)
                }

                // 섹션 타입 (읽기 전용 — 커스텀 섹션은 항상 .custom)
                Section {
                    HStack(spacing: Spacing.sm) {
                        Image(systemName: SectionType.custom.icon)
                            .foregroundStyle(Color.textSecondary)
                        Text(SectionType.custom.displayName)
                            .foregroundStyle(Color.textSecondary)
                        Spacer()
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text(LocalizedString.sectionType.localized)
                } footer: {
                    Text(LocalizedString.sectionTypeFixedCustomHint.localized)
                }

                // 섹션 이름 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.sectionCustomName.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $name)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text(LocalizedString.sectionNameLabel.localized)
                }

                // 버튼 텍스트 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.sectionButtonDisplayDescription.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $buttonText)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        if buttonText.isEmpty {
                            Text(LocalizedString.sectionUseSameAsButton.localized)
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text(LocalizedString.sectionButtonDisplayText.localized)
                }

                // 삭제
                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text(LocalizedString.sectionDelete.localized)
                        }
                    }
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
                        saveChanges()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                    .disabled(name.isEmpty)
                }
            }
            .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) {}
                Button(LocalizedString.actionDelete.localized, role: .destructive) {
                    deleteSection()
                }
            } message: {
                Text(LocalizedString.sectionDeleteConfirm.localized)
            }
            .onAppear {
                name = section.name
                buttonText = section.buttonText ?? ""
                selectedColor = section.color
            }
            .sheet(isPresented: $showingColorPicker) {
                ColorPickerSheet(selectedColor: $selectedColor)
            }
        }
    }

    // MARK: - Computed Properties

    private var previewButtonText: String {
        if !buttonText.isEmpty {
            return buttonText
        }
        return name.isEmpty ? LocalizedString.sectionButtonFallback.localized : name
    }

    // MARK: - Private Methods

    private func saveChanges() {
        section.name = name
        section.buttonText = buttonText.isEmpty ? nil : buttonText
        section.colorHex = selectedColor.hexString

        try? modelContext.save()
        dismiss()
    }

    private func deleteSection() {
        modelContext.delete(section)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    AddCustomSectionTypeView()
        .modelContainer(for: CustomSectionType.self, inMemory: true)
}
