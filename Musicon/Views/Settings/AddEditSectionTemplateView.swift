//
//  AddEditSectionTemplateView.swift
//  Musicon
//
//  섹션 세트 추가/편집 화면
//

import SwiftUI
import SwiftData

struct AddEditSectionTemplateView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \SectionTemplate.order) private var existingTemplates: [SectionTemplate]
    @Query private var sectionDefaults: [SectionDefault]
    @Query(sort: \CustomSectionType.order) private var customSections: [CustomSectionType]

    let template: SectionTemplate?

    @State private var name: String = ""
    @State private var items: [TemplateSectionItem] = []
    @State private var showingDeleteAlert = false

    var isEditMode: Bool {
        template != nil
    }

    // 빠른 추가로 활성화된 기본 섹션만
    var quickAddSectionTypes: [SectionType] {
        SectionType.allCases.filter { type in
            if type == .custom { return false }
            if let sectionDefault = sectionDefaults.first(where: { $0.sectionTypeRawValue == type.rawValue }) {
                return sectionDefault.isQuickAdd
            }
            return true
        }
    }

    // 빠른 추가로 활성화된 커스텀 섹션만
    var quickAddCustomSections: [CustomSectionType] {
        customSections.filter { $0.isQuickAdd }
    }

    var body: some View {
        NavigationStack {
            List {
                // 세트 이름
                Section {
                    TextField("예: 기본 구조, 팝송 구조", text: $name)
                        .textFieldStyle(.roundedBorder)
                } header: {
                    Text("세트 이름")
                } footer: {
                    Text("세트의 이름을 입력하세요")
                }

                // 섹션 추가 버튼
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Spacing.sm) {
                            // 기본 섹션 버튼
                            ForEach(quickAddSectionTypes) { type in
                                Button {
                                    addSection(type: type)
                                } label: {
                                    let typeColor = type.color(context: modelContext)
                                    Text(SectionDefaultsManager.getButtonText(for: type, context: modelContext))
                                        .font(.callout)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(typeColor)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(typeColor.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                .buttonStyle(.plain)
                            }

                            // 커스텀 섹션 버튼
                            ForEach(quickAddCustomSections) { customSection in
                                Button {
                                    addSection(customSection: customSection)
                                } label: {
                                    Text(customSection.buttonText ?? customSection.name)
                                        .font(.callout)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(customSection.color)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(customSection.color.opacity(0.15))
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: Spacing.sm, leading: Spacing.md, bottom: Spacing.sm, trailing: Spacing.md))
                } header: {
                    Text("섹션 추가")
                } footer: {
                    Text("버튼을 탭하여 세트에 섹션을 추가하세요")
                }

                // 추가된 섹션 목록
                if !items.isEmpty {
                    Section {
                        ForEach(items) { item in
                            sectionItemRow(item)
                        }
                        .onMove { from, to in
                            items.move(fromOffsets: from, toOffset: to)
                            updateOrder()
                        }
                        .onDelete { indexSet in
                            items.remove(atOffsets: indexSet)
                            updateOrder()
                        }
                    } header: {
                        HStack {
                            Text("섹션 목록")
                            Spacer()
                            Text("\(items.count)개")
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                        }
                    } footer: {
                        Text("드래그하여 순서 변경, 스와이프하여 삭제")
                    }
                }

                // 미리보기
                if !items.isEmpty {
                    Section {
                        Text(previewText)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textPrimary)
                            .padding(.vertical, Spacing.xs)
                    } header: {
                        Text("미리보기")
                    }
                }

                // 삭제 (편집 모드)
                if isEditMode {
                    Section {
                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("세트 삭제")
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditMode ? "세트 편집" : "새 세트")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditMode ? "완료" : "추가") {
                        saveTemplate()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(name.isEmpty ? Color.textTertiary : Color.accentGold)
                    .disabled(name.isEmpty)
                }
            }
            .alert("세트 삭제", isPresented: $showingDeleteAlert) {
                Button("취소", role: .cancel) {}
                Button("삭제", role: .destructive) {
                    deleteTemplate()
                }
            } message: {
                Text("이 섹션 세트를 삭제하시겠습니까?")
            }
            .onAppear {
                loadTemplate()
            }
        }
    }

    // MARK: - Section Item Row

    private func sectionItemRow(_ item: TemplateSectionItem) -> some View {
        HStack(spacing: Spacing.md) {
            // 순서 번호
            Text("\((items.firstIndex(where: { $0.id == item.id }) ?? 0) + 1)")
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
                .frame(width: 24)

            // 섹션 칩
            let sectionColor = getSectionColor(for: item)
            Text(item.displayName)
                .font(.bodyMedium)
                .fontWeight(.semibold)
                .foregroundStyle(sectionColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(sectionColor.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }

    // MARK: - Computed Properties

    private var previewText: String {
        if items.isEmpty {
            return "세트가 비어있습니다"
        }
        return items.map { $0.displayName }.joined(separator: " - ")
    }

    // MARK: - Private Methods

    private func getSectionColor(for item: TemplateSectionItem) -> Color {
        if item.sectionType == .custom, let customName = item.customSectionName {
            if let customSection = customSections.first(where: { $0.name == customName }) {
                return customSection.color
            }
        }
        return item.sectionType.color(context: modelContext)
    }

    private func loadTemplate() {
        guard let template = template else { return }
        name = template.name
        items = (template.items ?? []).sorted { $0.order < $1.order }
    }

    private func addSection(type: SectionType) {
        let item = TemplateSectionItem(
            order: items.count,
            sectionType: type
        )
        items.append(item)
    }

    private func addSection(customSection: CustomSectionType) {
        let item = TemplateSectionItem(
            order: items.count,
            sectionType: .custom,
            customSectionName: customSection.name
        )
        items.append(item)
    }

    private func updateOrder() {
        for (index, item) in items.enumerated() {
            item.order = index
        }
    }

    private func saveTemplate() {
        if let template = template {
            // 편집 모드
            template.name = name

            // 기존 아이템 삭제
            if let existingItems = template.items {
                for item in existingItems {
                    modelContext.delete(item)
                }
            }

            // 새 아이템 추가
            for item in items {
                item.template = template
                modelContext.insert(item)
            }
            template.items = items
        } else {
            // 추가 모드
            let newTemplate = SectionTemplate(
                name: name,
                order: existingTemplates.count
            )

            for item in items {
                item.template = newTemplate
                modelContext.insert(item)
            }
            newTemplate.items = items

            modelContext.insert(newTemplate)
        }

        try? modelContext.save()
        dismiss()
    }

    private func deleteTemplate() {
        guard let template = template else { return }
        modelContext.delete(template)
        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    AddEditSectionTemplateView(template: nil)
        .modelContainer(for: [SectionTemplate.self, TemplateSectionItem.self], inMemory: true)
}
