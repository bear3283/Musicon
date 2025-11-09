//
//  ApplyTemplateSheet.swift
//  Musicon
//
//  섹션 세트 적용 시트
//

import SwiftUI
import SwiftData

struct ApplyTemplateSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]
    @Query(sort: \CustomSectionType.order) private var customSections: [CustomSectionType]

    let song: Song

    var body: some View {
        NavigationStack {
            List {
                if templates.isEmpty {
                    // 빈 상태
                    VStack(spacing: Spacing.md) {
                        Image(systemName: "square.stack")
                            .font(.system(size: 60, weight: .light))
                            .foregroundStyle(Color.accentGold.opacity(0.6))

                        Text("섹션 세트가 없습니다")
                            .font(.titleMedium)
                            .foregroundStyle(Color.textPrimary)

                        Text("설정에서 자주 사용하는 섹션 구조를 세트로 저장해보세요")
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Spacing.md)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    Section {
                        ForEach(templates) { template in
                            templateRow(template)
                        }
                    } header: {
                        Text("섹션 세트 선택")
                    } footer: {
                        Text("세트를 탭하여 현재 곡에 적용")
                    }
                }
            }
            .navigationTitle("세트 적용")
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

    // MARK: - Template Row

    private func templateRow(_ template: SectionTemplate) -> some View {
        Button {
            applyTemplate(template)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack {
                    Image(systemName: "square.stack")
                        .foregroundStyle(Color.accentGold)
                        .font(.title3)

                    Text(template.name)
                        .font(.bodyLarge)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.textPrimary)

                    Spacer()

                    Text("\(template.itemCount)개")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }

                Text(template.previewText)
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }
            .padding(.vertical, Spacing.xs)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Apply Template

    private func applyTemplate(_ template: SectionTemplate) {
        guard let items = template.items else {
            dismiss()
            return
        }

        // 정렬된 아이템 가져오기
        let sortedItems = items.sorted { $0.order < $1.order }

        // 현재 곡의 최대 order 값 찾기
        let maxOrder = song.sections?.map { $0.order }.max() ?? -1

        // 각 템플릿 아이템을 SongSection으로 변환하여 추가
        for (index, item) in sortedItems.enumerated() {
            let newSection = SongSection(
                type: item.sectionType,
                order: maxOrder + index + 1,
                customName: item.customSectionName
            )

            newSection.song = song
            modelContext.insert(newSection)
        }

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    ApplyTemplateSheet(song: Song(title: "샘플 곡"))
        .modelContainer(for: [SectionTemplate.self, TemplateSectionItem.self, Song.self], inMemory: true)
}
