//
//  GeminiResultView.swift
//  Musicon
//
//  GeminiDirectingReport를 섹션별로 표시하는 SwiftUI 뷰.
//  곡 요약 → 화성 분석 → 밴드 파트별 디렉팅 순서로 구성.
//

import SwiftUI

// MARK: - Main Result View

struct GeminiResultView: View {
    let report: GeminiDirectingReport

    var body: some View {
        VStack(spacing: 16) {
            GeminiSongSummaryCard(summary: report.songSummary)
            GeminiHarmonicCard(analysis: report.harmonicAnalysis)
            GeminiBandDirectingCard(directing: report.bandDirecting)
        }
    }
}

// MARK: - ① 곡 요약 카드

private struct GeminiSongSummaryCard: View {
    let summary: GeminiSongSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("곡 요약", systemImage: "music.note")
                .font(.headline)

            Divider()

            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                GRInfoCell(icon: "pianokeys", label: "조성",    value: summary.key)
                GRInfoCell(icon: "sparkles",  label: "스타일", value: summary.styleHint)
            }

            if summary.title != "미상" {
                HStack(spacing: 8) {
                    Image(systemName: "doc.text")
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("곡 제목").font(.caption).foregroundStyle(.secondary)
                        Text(summary.title).font(.subheadline).fontWeight(.medium)
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct GRInfoCell: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.subheadline).fontWeight(.medium)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - ② 화성 분석 카드

private struct GeminiHarmonicCard: View {
    let analysis: GeminiHarmonicAnalysis
    @State private var isExpanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 14) {
                // 코드 진행 느낌
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundStyle(.secondary).frame(width: 20)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("코드 진행").font(.caption).foregroundStyle(.secondary)
                        Text(analysis.progressionFeel).font(.subheadline)
                    }
                }

                // 특별 화음 포인트
                if !analysis.specialMoments.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("주목할 포인트", systemImage: "star.fill")
                            .font(.caption).foregroundStyle(.secondary)
                        ForEach(analysis.specialMoments, id: \.chordLocation) { moment in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(moment.chordLocation)
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.accentColor)
                                Text(moment.reason)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.accentColor.opacity(0.07),
                                        in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
            .padding(.top, 10)
        } label: {
            Label("화성 분석", systemImage: "waveform.path.ecg").font(.headline)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - ③ 밴드 디렉팅 카드

private struct GeminiBandDirectingCard: View {
    let directing: GeminiBandDirecting

    private var parts: [(emoji: String, name: String, color: Color, items: [String])] {[
        ("🥁", "드럼",  .orange, directing.drums),
        ("🎸", "베이스", .indigo, directing.bass),
        ("🎹", "건반",  .blue,   directing.keys),
        ("🎵", "기타",  .green,  directing.guitar),
        ("🎤", "보컬",  .pink,   directing.vocals),
    ]}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("밴드 디렉팅", systemImage: "person.3.fill")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top)

            ForEach(parts, id: \.name) { part in
                GeminiBandPartRow(
                    emoji: part.emoji,
                    name:  part.name,
                    color: part.color,
                    items: part.items
                )
            }
        }
        .padding(.bottom)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct GeminiBandPartRow: View {
    let emoji: String
    let name:  String
    let color: Color
    let items: [String]
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•").foregroundStyle(color)
                        Text(item)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.top, 6)
        } label: {
            HStack(spacing: 10) {
                Text(emoji).font(.title3)
                Text(name)
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundStyle(color)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }
}
