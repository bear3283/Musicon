//
//  AnalysisResultView.swift
//  Musicon
//
//  MusicAnalysisReport를 밴드 멤버가 보기 편하게 표시하는 SwiftUI 뷰.
//  곡 요약 → 화성 분석 → 파트별 디렉팅 가이드 순서로 구성.
//

import SwiftUI

// MARK: - Entry: 분석 화면 (이미지 선택 + 결과 통합)

/// 악보 AI 분석 전체 화면
struct SheetMusicAnalysisView: View {
    @State private var viewModel = SheetMusicAnalysisViewModel()
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // 이미지 선택 영역
                    imageSelectorSection

                    // 진행 상태 표시
                    if viewModel.isAnalyzing {
                        progressSection
                    }

                    // 분석 결과
                    if let report = viewModel.report {
                        AnalysisResultView(report: report)
                    }

                    // 오류 표시
                    if case .failed(let msg) = viewModel.analysisState {
                        errorSection(message: msg)
                    }
                }
                .padding()
            }
            .navigationTitle("악보 AI 분석")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $selectedImage)
            }
            .onChange(of: selectedImage) { _, newImage in
                guard let image = newImage else { return }
                Task { await viewModel.analyze(image: image) }
            }
        }
    }

    // MARK: - Sub Views

    private var imageSelectorSection: some View {
        Button {
            showImagePicker = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "doc.viewfinder")
                    .font(.title2)
                Text(selectedImage == nil ? "악보 이미지 선택" : "다른 악보 선택")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentColor.opacity(0.12))
            .foregroundStyle(Color.accentColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(viewModel.isAnalyzing)
    }

    private var progressSection: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.2)
            Text(viewModel.statusMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func errorSection(message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Result View

/// 분석 결과를 섹션별로 표시하는 뷰
struct AnalysisResultView: View {
    let report: MusicAnalysisReport

    var body: some View {
        VStack(spacing: 16) {
            // ① 곡 요약 카드
            SongSummaryCard(summary: report.songSummary)

            // ② 화성 분석 (DisclosureGroup)
            HarmonicAnalysisSection(analysis: report.harmonicAnalysis)

            // ③ 파트별 디렉팅 가이드
            BandDirectingSection(directing: report.bandDirecting)
        }
    }
}

// MARK: - ① 곡 요약 카드

private struct SongSummaryCard: View {
    let summary: SongSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 헤더
            Label("곡 요약", systemImage: "music.note")
                .font(.headline)
                .foregroundStyle(.primary)

            Divider()

            // 정보 그리드 (2열)
            LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                InfoCell(icon: "pianokeys", label: "조성",  value: summary.key)
                InfoCell(icon: "metronome",label: "템포",  value: summary.tempo)
                InfoCell(icon: "4.square", label: "박자",  value: summary.timeSignature)
                InfoCell(icon: "guitars",  label: "장르",  value: summary.genre)
            }

            // 분위기 (한 줄 전체)
            HStack(spacing: 8) {
                Image(systemName: "waveform")
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text("분위기")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(summary.mood)
                        .font(.subheadline)
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct InfoCell: View {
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

// MARK: - ② 화성 분석

private struct HarmonicAnalysisSection: View {
    let analysis: HarmonicAnalysis
    @State private var isExpanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 14) {
                // 코드 진행
                InfoRow(
                    icon: "arrow.triangle.2.circlepath",
                    label: "코드 진행",
                    content: analysis.chordProgression
                )

                // 주목할 코드
                if !analysis.notableChords.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("주목할 코드", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        FlowLayout(spacing: 6) {
                            ForEach(analysis.notableChords, id: \.self) { chord in
                                Text(chord)
                                    .font(.system(.caption, design: .monospaced, weight: .semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.accentColor.opacity(0.15))
                                    .foregroundStyle(Color.accentColor)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                // 전조
                if !analysis.keyChanges.isEmpty {
                    InfoRow(
                        icon: "arrow.up.arrow.down",
                        label: "전조",
                        content: analysis.keyChanges.joined(separator: " · ")
                    )
                }

                // 전반 설명
                InfoRow(
                    icon: "text.alignleft",
                    label: "화성 요약",
                    content: analysis.harmonicSummary
                )
            }
            .padding(.top, 10)
        } label: {
            Label("화성 분석", systemImage: "waveform.path.ecg")
                .font(.headline)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - ③ 밴드 파트별 디렉팅

private struct BandDirectingSection: View {
    let directing: BandDirecting

    // 파트 정보 정의
    private var parts: [(icon: String, name: String, color: Color, content: String)] {[
        ("🥁", "드럼",  .orange, directing.drums),
        ("🎸", "베이스", .indigo, directing.bass),
        ("🎹", "건반",  .blue,   directing.keys),
        ("🎵", "기타",  .green,  directing.guitar),
        ("🎤", "보컬",  .pink,   directing.vocals),
    ]}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("밴드 디렉팅 가이드", systemImage: "person.3.fill")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top)

            ForEach(parts, id: \.name) { part in
                PartDirectingRow(
                    emoji:   part.icon,
                    name:    part.name,
                    color:   part.color,
                    content: part.content
                )
            }
        }
        .padding(.bottom)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct PartDirectingRow: View {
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
                Text(emoji)
                    .font(.title3)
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

// MARK: - Helpers

private struct InfoRow: View {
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

/// 태그들을 자동 줄바꿈으로 배치하는 간단한 FlowLayout
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(maxWidth: proposal.width ?? 0, subviews: subviews)
        let totalHeight = rows.map { row in
            row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        }.reduce(0) { $0 + $1 + spacing } - spacing
        return CGSize(width: proposal.width ?? 0, height: max(totalHeight, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let rowHeight = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            for view in row {
                let size = view.sizeThatFits(.unspecified)
                view.place(at: CGPoint(x: x, y: y), proposal: .unspecified)
                x += size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private func computeRows(maxWidth: CGFloat, subviews: Subviews) -> [[LayoutSubview]] {
        var rows: [[LayoutSubview]] = []
        var current: [LayoutSubview] = []
        var currentWidth: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            let gap = current.isEmpty ? 0 : spacing
            if currentWidth + gap + size.width > maxWidth, !current.isEmpty {
                rows.append(current)
                current = [view]
                currentWidth = size.width
            } else {
                current.append(view)
                currentWidth += gap + size.width
            }
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }
}

// MARK: - ImagePicker (UIKit Bridge)

/// PHPicker 기반 이미지 선택기
private struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.image = info[.originalImage] as? UIImage
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Preview

#Preview {
    SheetMusicAnalysisView()
}
