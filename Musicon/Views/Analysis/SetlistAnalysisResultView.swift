//
//  SetlistAnalysisResultView.swift
//  Musicon
//
//  SetlistAnalysisReport를 섹션별로 표시하는 SwiftUI 뷰.
//  콘티 개요 → 곡별 분석 → 흐름 분석 → 밴드 브리핑 순서로 구성.
//

import SwiftUI

// MARK: - Main Result View

struct SetlistAnalysisResultView: View {
    let report: SetlistAnalysisReport

    var body: some View {
        VStack(spacing: 16) {
            SetlistOverviewCard(overview: report.setlistOverview)
            SetlistSongListSection(songs: report.songAnalyses)
            SetlistFlowSection(flow: report.flowAnalysis)
            SetlistBandBriefingSection(briefing: report.bandBriefing)
        }
    }
}

// MARK: - ① 콘티 개요 카드

private struct SetlistOverviewCard: View {
    let overview: SetlistOverview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("콘티 개요", systemImage: "list.bullet.clipboard")
                .font(.headline)

            Divider()

            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                SAInfoCell(icon: "clock", label: "예상 시간", value: overview.totalDuration)
                SAInfoCell(icon: "pianokeys", label: "조성 흐름", value: overview.keyProgression)
            }

            VStack(alignment: .leading, spacing: 4) {
                Label("테마/분위기", systemImage: "sparkles")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(overview.theme)
                    .font(.subheadline)
            }

            VStack(alignment: .leading, spacing: 4) {
                Label("강약 구성", systemImage: "waveform")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(overview.dynamicArc)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct SAInfoCell: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - ② 곡별 분석

private struct SetlistSongListSection: View {
    let songs: [SongBriefAnalysis]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("곡별 분석", systemImage: "music.note.list")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top)

            ForEach(songs, id: \.order) { song in
                SongBriefRow(song: song)
            }
        }
        .padding(.bottom)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct SongBriefRow: View {
    let song: SongBriefAnalysis
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "pianokeys")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(song.keyAndTempo)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 6) {
                    Image(systemName: "star")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(song.role)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !song.transitionNote.isEmpty {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "arrow.forward")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(song.transitionNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.top, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            HStack(spacing: 10) {
                Text("\(song.order)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(Color.accentColor)
                    .clipShape(Circle())
                Text(song.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.accentColor.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }
}

// MARK: - ③ 흐름 분석

private struct SetlistFlowSection: View {
    let flow: FlowAnalysis
    @State private var isExpanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 14) {
                SAInfoRow(icon: "chart.line.uptrend.xyaxis", label: "에너지 흐름", content: flow.energyCurve)
                SAInfoRow(icon: "arrow.up.arrow.down",       label: "조성 전환",  content: flow.keyTransitions)
                SAInfoRow(icon: "flame",                     label: "절정 시점",  content: flow.climax)
                SAInfoRow(icon: "lightbulb",                 label: "개선 제안",  content: flow.suggestions)
            }
            .padding(.top, 10)
        } label: {
            Label("흐름 분석", systemImage: "waveform.path.ecg")
                .font(.headline)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - ④ 밴드 브리핑

private struct SetlistBandBriefingSection: View {
    let briefing: BandBriefing

    private var parts: [(icon: String, name: String, color: Color, content: String)] {[
        ("🥁", "드럼",  .orange, briefing.drums),
        ("🎸", "베이스", .indigo, briefing.bass),
        ("🎹", "건반",  .blue,   briefing.keys),
        ("🎵", "기타",  .green,  briefing.guitar),
        ("🎤", "보컬",  .pink,   briefing.vocals),
        ("📋", "전체",  .gray,   briefing.general),
    ]}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("밴드 브리핑", systemImage: "person.3.fill")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top)

            ForEach(parts, id: \.name) { part in
                BriefingRow(emoji: part.icon, name: part.name, color: part.color, content: part.content)
            }
        }
        .padding(.bottom)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct BriefingRow: View {
    let emoji: String
    let name: String
    let color: Color
    let content: String
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            Text(content)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 6)
        } label: {
            HStack(spacing: 10) {
                Text(emoji).font(.title3)
                Text(name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(color)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(color.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }
}

// MARK: - Shared Helper

private struct SAInfoRow: View {
    let icon: String
    let label: String
    let content: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(content)
                    .font(.subheadline)
            }
        }
    }
}
