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
                Section("섹션 정보") {
                    TextField("섹션 이름", text: $name)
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
                    ColorPicker("커스텀 색상", selection: $selectedColor)
                } header: {
                    Text("색상")
                }

                Section {
                    HStack(spacing: Spacing.md) {
                        Circle()
                            .fill(selectedColor)
                            .frame(width: 32, height: 32)

                        Text(name.isEmpty ? "섹션 이름" : name)
                            .font(.titleMedium)
                            .foregroundStyle(name.isEmpty ? Color.textSecondary : Color.textPrimary)
                    }
                } header: {
                    Text("미리보기")
                }
            }
            .navigationTitle("커스텀 섹션 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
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
                                Text(name.isEmpty ? "커스텀 섹션" : name)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.textPrimary)

                                Text("커스텀 섹션 타입")
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }

                        Spacer()

                        // 오른쪽: 미리보기
                        VStack(alignment: .trailing, spacing: 6) {
                            // 버튼 미리보기
                            HStack(spacing: 4) {
                                Text("버튼:")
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
                                Text("생성:")
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)

                                Text(name.isEmpty ? "섹션명" : name)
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
                    Text("섹션 정보")
                } footer: {
                    Text("색상 원을 탭하여 색상을 변경할 수 있습니다")
                }

                // 섹션 이름 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("섹션 타입 이름")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField("예: Hook, Drop, Build...", text: $name)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("섹션명")
                }

                // 버튼 텍스트 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("빠른 추가 버튼에 표시될 텍스트")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField("예: Hook, H, Build...", text: $buttonText)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        if buttonText.isEmpty {
                            Text("비워두면 섹션명 사용")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("버튼 표시 텍스트")
                }

                // 삭제
                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("섹션 삭제")
                        }
                    }
                }
            }
            .navigationTitle("섹션 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        saveChanges()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                    .disabled(name.isEmpty)
                }
            }
            .alert("섹션 삭제", isPresented: $showingDeleteAlert) {
                Button("취소", role: .cancel) {}
                Button("삭제", role: .destructive) {
                    deleteSection()
                }
            } message: {
                Text("이 커스텀 섹션을 삭제하시겠습니까?")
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
        return name.isEmpty ? "버튼" : name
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
