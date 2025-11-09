//
//  ApplyTemplateToSetlistItemView.swift
//  Musicon
//
//  Created by bear on 11/8/25.
//

import SwiftUI
import SwiftData

/// 세트리스트 아이템에 섹션 템플릿을 적용하기 위한 뷰
struct ApplyTemplateToSetlistItemView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem
    let templates: [SectionTemplate]

    var body: some View {
        NavigationStack {
            List {
                if templates.isEmpty {
                    ContentUnavailableView(
                        "저장된 섹션 세트 없음",
                        systemImage: "square.stack",
                        description: Text("섹션 세트를 먼저 생성해주세요")
                    )
                } else {
                    ForEach(templates) { template in
                        Button {
                            applyTemplate(template)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(template.name)
                                        .font(.headline)
                                        .foregroundStyle(Color.textPrimary)

                                    if let items = template.items, !items.isEmpty {
                                        Text(template.previewText)
                                            .font(.caption)
                                            .foregroundStyle(Color.textSecondary)
                                    }
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .foregroundStyle(Color.textTertiary)
                                    .font(.caption)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle("섹션 세트 적용")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func applyTemplate(_ template: SectionTemplate) {
        guard let items = template.items else {
            dismiss()
            return
        }

        let sortedItems = items.sorted { $0.order < $1.order }
        let maxOrder = (item.sections ?? []).map { $0.order }.max() ?? -1

        // 옵셔널 배열 초기화
        if item.sections == nil {
            item.sections = []
        }

        for (index, templateItem) in sortedItems.enumerated() {
            let section = SetlistItemSection(
                type: templateItem.sectionType,
                order: maxOrder + index + 1,
                customLabel: nil,
                customName: templateItem.sectionType == .custom ? templateItem.customSectionName : nil
            )
            section.setlistItem = item
            item.sections?.append(section)
            modelContext.insert(section)
        }

        item.setlist?.updatedAt = Date()
        try? modelContext.save()

        dismiss()
    }
}

#Preview {
    ApplyTemplateToSetlistItemView(
        item: SetlistItem(order: 0, title: "샘플 곡"),
        templates: []
    )
}
