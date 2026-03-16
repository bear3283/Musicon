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
                    Text("미리보기")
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
                        Text("섹션 타입")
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
                            Text("커스텀 이름")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            TextField("예: Drop, Tag, Vamp...", text: $customName)
                                .textFieldStyle(.roundedBorder)
                                .autocapitalization(.none)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("번호 (선택사항)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField("예: 1, 2, A, B, x2...", text: $customLabel)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                    }

                    // 삭제 버튼
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label("섹션 삭제", systemImage: "trash")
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
        .navigationTitle("섹션 수정")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("취소") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button("완료") {
                    saveLabel()
                }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentGold)
            }
        }
        .alert("섹션 삭제", isPresented: $showingDeleteAlert) {
            Button("취소", role: .cancel) { }
            Button("삭제", role: .destructive) {
                deleteSection()
            }
        } message: {
            Text("이 섹션을 삭제하시겠습니까?")
        }
    }

    // MARK: - iPad Layout (옵션 4: 스플릿 뷰)
    private var iPadLayout: some View {
        HStack(spacing: 0) {
            // 왼쪽: 편집 폼
            Form {
                Section("섹션 타입") {
                    Picker("타입", selection: $selectedType) {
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
                    Section("커스텀 이름") {
                        TextField("이름", text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField("예: 1, 2, A, B, x2", text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text("번호 (선택사항)")
                } footer: {
                    Text("숫자나 문자를 입력할 수 있습니다")
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label("섹션 삭제", systemImage: "trash")
                    }
                }
            }
            .frame(maxWidth: .infinity)

            Divider()

            // 오른쪽: 실시간 미리보기
            VStack {
                Text("미리보기")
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
        .navigationTitle("섹션 수정")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("취소") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button("완료") {
                    saveLabel()
                }
                .fontWeight(.semibold)
                .foregroundStyle(Color.accentGold)
            }
        }
        .alert("섹션 삭제", isPresented: $showingDeleteAlert) {
            Button("취소", role: .cancel) { }
            Button("삭제", role: .destructive) {
                deleteSection()
            }
        } message: {
            Text("이 섹션을 삭제하시겠습니까?")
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
