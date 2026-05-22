//
//  SheetMusicTopHeader.swift
//  Musicon
//
//  SetlistSheetMusicView 의 safeAreaInset(top) 헤더 — iPhone / iPad 세로 공용.
//  곡 번호·제목 + 조표/BPM/박자 + 구조 칩 (연속 동일 섹션 묶음 표기).
//

import SwiftUI

struct SheetMusicTopHeader: View {
    enum Layout {
        case iPhone
        case iPadPortrait(chipFont: Font, chipPadH: CGFloat, chipPadV: CGFloat,
                          chipSpacing: CGFloat, chipLineSpacing: CGFloat)
    }

    let item: SetlistItem
    let sections: [SetlistItemSection]   // 이미 정렬된 상태로 전달
    let songOrder: Int
    let layout: Layout

    private var sectionRuns: [SectionRun<SetlistItemSection>] {
        sections.groupedConsecutive(by: { $0.displayLabel }, id: { $0.id })
    }

    var body: some View {
        switch layout {
        case .iPhone:
            iPhoneBody
        case .iPadPortrait(let font, let padH, let padV, let spacing, let lineSpacing):
            iPadPortraitBody(chipFont: font, chipPadH: padH, chipPadV: padV,
                             chipSpacing: spacing, chipLineSpacing: lineSpacing)
        }
    }

    // MARK: - iPhone

    private var iPhoneBody: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("\(songOrder). \(item.title)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                if let key = item.key {
                    metaChip(key, background: .blue)
                }
                if let tempo = item.tempo {
                    metaChip("\(tempo) BPM", background: .green)
                }
                if let ts = item.timeSignature {
                    metaChip(ts, background: .orange)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(Color(.systemGray6))

            if !sectionRuns.isEmpty {
                FlowLayout(spacing: 6, lineSpacing: 4) {
                    ForEach(Array(sectionRuns.enumerated()), id: \.element.representative.id) { idx, run in
                        let section = run.representative
                        Text(run.displayText(baseLabel: section.displayLabel))
                            .font(.footnote)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background((section.type ?? .verse).color)
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                        if idx < sectionRuns.count - 1 {
                            Image(systemName: "arrow.right")
                                .font(.caption2)
                                .foregroundStyle(Color.textTertiary)
                                .padding(.vertical, 5)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
            }
        }
    }

    @ViewBuilder
    private func metaChip(_ text: String, background: Color) -> some View {
        Text(text)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(background.opacity(0.85))
            .clipShape(Capsule())
    }

    // MARK: - iPad Portrait

    private func iPadPortraitBody(chipFont: Font, chipPadH: CGFloat, chipPadV: CGFloat,
                                  chipSpacing: CGFloat, chipLineSpacing: CGFloat) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(songOrder). \(item.title)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                let hasInfo = item.key != nil || item.tempo != nil || item.timeSignature != nil
                if hasInfo {
                    HStack(spacing: 8) {
                        if let key = item.key {
                            iPadMetaChip(key, background: .blue)
                        }
                        if let tempo = item.tempo {
                            iPadMetaChip("\(tempo) BPM", background: .green)
                        }
                        if let ts = item.timeSignature {
                            iPadMetaChip(ts, background: .orange)
                        }
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemGray6))

            if !sectionRuns.isEmpty {
                FlowLayout(spacing: chipSpacing, lineSpacing: chipLineSpacing) {
                    ForEach(Array(sectionRuns.enumerated()), id: \.element.representative.id) { idx, run in
                        let section = run.representative
                        Text(run.displayText(baseLabel: section.displayLabel))
                            .font(chipFont)
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .padding(.horizontal, chipPadH)
                            .padding(.vertical, chipPadV)
                            .background((section.type ?? .verse).color)
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        if idx < sectionRuns.count - 1 {
                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                                .padding(.vertical, chipPadV)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
            }
        }
    }

    @ViewBuilder
    private func iPadMetaChip(_ text: String, background: Color) -> some View {
        Text(text)
            .font(.body)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(background.opacity(0.85))
            .clipShape(Capsule())
    }
}
