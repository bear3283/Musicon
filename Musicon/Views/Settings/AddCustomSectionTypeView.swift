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
    @State private var selectedColor: Color = .blue
    @State private var showingDeleteAlert = false

    // 추천 색상
    let recommendedColors: [Color] = [
        .red, .orange, .yellow, .green, .blue, .purple, .pink,
        Color(red: 0.0, green: 0.5, blue: 0.0),
        Color(red: 0.5, green: 0.0, blue: 0.5),
        Color(red: 0.0, green: 0.5, blue: 0.5),
        Color(red: 0.5, green: 0.25, blue: 0.0),
        Color(red: 0.7, green: 0.3, blue: 0.3),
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

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("섹션 삭제")
                        }
                        .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("커스텀 섹션 수정")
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
                selectedColor = section.color
            }
        }
    }

    private func saveChanges() {
        section.name = name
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
