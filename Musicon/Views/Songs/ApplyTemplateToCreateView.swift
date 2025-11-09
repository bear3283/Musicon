//
//  ApplyTemplateToCreateView.swift
//  Musicon
//
//  Created by bear on 11/8/25.
//

import SwiftUI
import SwiftData

/// 곡 생성 시 섹션 템플릿을 적용하기 위한 뷰
struct ApplyTemplateToCreateView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Binding var sections: [TempSection]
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
        let maxOrder = sections.map { $0.order }.max() ?? -1

        for (index, item) in sortedItems.enumerated() {
            let newSection = TempSection(
                type: item.sectionType,
                order: maxOrder + index + 1,
                customLabel: nil,
                customName: item.sectionType == .custom ? item.customSectionName : nil
            )
            sections.append(newSection)
        }

        dismiss()
    }
}

#Preview {
    ApplyTemplateToCreateView(
        sections: .constant([]),
        templates: []
    )
}
