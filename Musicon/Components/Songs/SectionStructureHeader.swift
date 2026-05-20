//
//  SectionStructureHeader.swift
//  Musicon
//
//  악보 뷰어 상단에 곡의 구조(순서)를 FlowLayout으로 줄바꿈해서 표시.
//  isEditingPins가 false일 때 safeAreaInset(top)에 노출됨.
//

import SwiftUI
import SwiftData

struct SectionStructureHeader: View {
    let sections: [SongSection]
    let modelContext: ModelContext

    private var sortedSections: [SongSection] {
        sections.sorted { $0.order < $1.order }
    }

    private var runs: [SectionRun<SongSection>] {
        sortedSections.groupedConsecutive(by: { $0.displayLabel }, id: { $0.id })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            FlowLayout(spacing: 6, lineSpacing: 6) {
                ForEach(Array(runs.enumerated()), id: \.element.representative.id) { idx, run in
                    HStack(spacing: 4) {
                        let section = run.representative
                        let color = section.color(context: modelContext)
                        Text(run.displayText(baseLabel: section.displayLabel))
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundStyle(color)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .background(color.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 9))

                        if idx < runs.count - 1 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary.opacity(0.7))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            Divider().opacity(0.3)
        }
        .background(.ultraThinMaterial)
    }
}
