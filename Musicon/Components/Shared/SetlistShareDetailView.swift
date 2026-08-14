//
//  SetlistShareDetailView.swift
//  Musicon
//
//  Full-detail share image rendered via ImageRenderer.
//  Fixed width 600pt, variable height.
//  Includes: song number, title, key/tempo/time, structure (colored chips), sheet music, notes.

import SwiftUI
import SwiftData
import PencilKit

// MARK: - Flow Layout

/// 섹션 칩을 자동 줄바꿈하는 레이아웃
private struct SectionChipFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        guard !rows.isEmpty else { return .zero }
        let totalHeight = rows
            .map { row in row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0 }
            .reduce(0) { $0 + $1 + spacing } - spacing
        return CGSize(width: proposal.width ?? 0, height: max(totalHeight, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let rowHeight = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            for view in row {
                let size = view.sizeThatFits(.unspecified)
                // 수직 중앙 정렬: 화살표 등 작은 뷰가 칩과 같은 중심선에 위치
                let offsetY = (rowHeight - size.height) / 2
                view.place(at: CGPoint(x: x, y: y + offsetY), proposal: .unspecified)
                x += size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[LayoutSubview]] {
        var rows: [[LayoutSubview]] = []
        var currentRow: [LayoutSubview] = []
        var currentWidth: CGFloat = 0
        let maxWidth = proposal.width ?? .infinity

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            let gap = currentRow.isEmpty ? 0 : spacing
            if currentWidth + gap + size.width > maxWidth, !currentRow.isEmpty {
                rows.append(currentRow)
                currentRow = [view]
                currentWidth = size.width
            } else {
                currentRow.append(view)
                currentWidth += gap + size.width
            }
        }
        if !currentRow.isEmpty { rows.append(currentRow) }
        return rows
    }
}

// MARK: - Main View

struct SetlistShareDetailView: View {
    let setlist: Setlist
    let sortedItems: [SetlistItem]
    /// 커스텀 섹션 색상 조회용.
    /// 이 뷰는 ImageRenderer로 렌더되어 @Environment(\.modelContext)를 상속받지 못하므로
    /// 반드시 호출부에서 명시적으로 넘겨야 한다.
    var modelContext: ModelContext? = nil

    private let cardWidth: CGFloat = 600
    private let hPad: CGFloat = 28
    private let indent: CGFloat = 30
    private let cardGold = Color(red: 0.85, green: 0.65, blue: 0.13)
    private let bg1 = Color(red: 0.10, green: 0.10, blue: 0.14)
    private let bg2 = Color(red: 0.07, green: 0.07, blue: 0.10)

    private var formattedDate: String? {
        guard let date = setlist.performanceDate else { return nil }
        let f = DateFormatter()
        f.dateFormat = "yyyy. M. d"
        return f.string(from: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // ── Gold top accent
            cardGold.frame(height: 3)

            // ── Header
            headerSection
                .padding(.horizontal, hPad)
                .padding(.top, 20)
                .padding(.bottom, 16)

            // ── Header divider
            Rectangle()
                .fill(cardGold.opacity(0.2))
                .frame(height: 1)

            // ── Songs
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(sortedItems.enumerated()), id: \.element.id) { idx, item in
                    songRow(index: idx + 1, item: item)
                    if idx < sortedItems.count - 1 {
                        Rectangle()
                            .fill(Color.white.opacity(0.07))
                            .frame(height: 1)
                            .padding(.horizontal, hPad)
                    }
                }
            }
            .padding(.bottom, 20)

            // ── Footer
            footerSection
                .padding(.horizontal, hPad)
                .padding(.bottom, 18)
        }
        .frame(width: cardWidth)
        .background(
            LinearGradient(
                colors: [bg1, bg2],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "music.note.list")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(cardGold)
                Text("Musicon")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.45))
                Spacer()
                if let dateStr = formattedDate {
                    Text(dateStr)
                        .font(.system(size: 12))
                        .foregroundStyle(cardGold.opacity(0.8))
                }
            }

            Text(setlist.title)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(2)

            Text("\(sortedItems.count)곡")
                .font(.system(size: 13))
                .foregroundStyle(Color.white.opacity(0.4))
        }
    }

    // MARK: - Song Row

    private func songRow(index: Int, item: SetlistItem) -> some View {
        let sections = (item.sections ?? []).sorted { $0.order < $1.order }
        let infoBadges = makeInfoBadges(item: item)
        let sheetImages: [(offset: Int, image: UIImage)] = item.sheetMusicImages
            .enumerated()
            .compactMap { idx, data in
                guard let img = UIImage(data: data) else { return nil }
                return (idx, img)
            }
        // 콘텐츠는 번호 컬럼(indent + 10)만큼 들여쓰이므로 그만큼 빼야 좌우 여백 안에 들어온다.
        // indent만 빼면 악보가 우측 여백을 10pt 넘어간다.
        let contentLeading = indent + 10
        let imgContentWidth = cardWidth - hPad * 2 - contentLeading

        return VStack(alignment: .leading, spacing: 12) {

            // ① 번호 + 제목
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(index)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(cardGold)
                    .frame(width: indent, alignment: .trailing)

                Text(item.title)
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }

            // ② 정보 배지 (key · BPM · 박자)
            if !infoBadges.isEmpty {
                HStack(spacing: 6) {
                    ForEach(infoBadges, id: \.self) { badge in
                        Text(badge)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(cardGold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(cardGold.opacity(0.15))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(cardGold.opacity(0.35), lineWidth: 1))
                    }
                }
                .padding(.leading, contentLeading)
            }

            // ③ 구조 — 컬러 칩 + 화살표 + FlowLayout 줄바꿈 (연속 동일 섹션은 ×N 표기)
            if !sections.isEmpty {
                let runs = sections.groupedConsecutive(
                    by: { $0.displayLabel },
                    id: { $0.id }
                )
                SectionChipFlowLayout(spacing: 7) {
                    ForEach(Array(runs.enumerated()), id: \.element.representative.id) { idx, run in
                        sectionChip(run.representative, count: run.count)
                        if idx < runs.count - 1 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.4))
                                .padding(.vertical, 6)
                        }
                    }
                }
                .frame(width: imgContentWidth)
                .padding(.leading, contentLeading)
            }

            // ④ 악보 이미지
            if !sheetImages.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(sheetImages, id: \.offset) { imgTuple in
                        let imgHeight = imgContentWidth / (imgTuple.image.size.width / imgTuple.image.size.height)
                        let imagePins = item.pins(forImageIndex: imgTuple.offset)
                        let annotationDrawing = item.annotation(forImageIndex: imgTuple.offset)
                        Image(uiImage: imgTuple.image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: imgContentWidth, height: imgHeight)
                            .overlay {
                                GeometryReader { geo in
                                    let rect = renderedImageRect(imageSize: imgTuple.image.size, in: geo.size)

                                    // 필기 오버레이 (핀 아래 레이어)
                                    // 드로잉은 전체화면 뷰어 좌표계로 저장됨 → UIScreen 기반으로 원래 캔버스 크기 추정 후 스케일링
                                    if !annotationDrawing.strokes.isEmpty {
                                        let canvasSize = item.annotationCanvasSize(forImageIndex: imgTuple.offset)
                                            ?? annotationCanvasSize()
                                        let drawTimeImageRect = renderedImageRect(imageSize: imgTuple.image.size, in: canvasSize)
                                        let annotationImage = annotationDrawing.image(
                                            from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                                            scale: UIScreen.main.scale
                                        )
                                        Image(uiImage: annotationImage)
                                            .resizable()
                                            .frame(width: rect.width, height: rect.height)
                                            .position(x: rect.midX, y: rect.midY)
                                            .allowsHitTesting(false)
                                    }

                                    // 핀 오버레이
                                    ForEach(imagePins) { pin in
                                        PinBadgeView(pin: pin, baseScale: 0.7)
                                            .position(
                                                x: rect.minX + pin.normalizedX * rect.width,
                                                y: rect.minY + pin.normalizedY * rect.height
                                            )
                                            .allowsHitTesting(false)
                                    }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(.leading, contentLeading)
            }

            // ⑤ 메모
            if let notes = item.notes, !notes.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "note.text")
                        .font(.system(size: 12))
                        .foregroundStyle(cardGold.opacity(0.65))
                    Text(notes)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.white.opacity(0.55))
                        .lineLimit(5)
                        .multilineTextAlignment(.leading)
                }
                .padding(.leading, contentLeading)
            }
        }
        .padding(.horizontal, hPad)
        .padding(.vertical, 18)
    }

    // MARK: - Section Chip

    private func sectionChip(_ section: SetlistItemSection, count: Int = 1) -> some View {
        let color = section.color(context: modelContext)

        return Text(count > 1 ? "\(section.displayLabel) ×\(count)" : section.displayLabel)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.opacity(0.18))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(color.opacity(0.45), lineWidth: 1.5)
            )
    }

    // MARK: - Footer

    private var footerSection: some View {
        HStack {
            Spacer()
            HStack(spacing: 5) {
                Image(systemName: "music.note")
                    .font(.system(size: 10))
                    .foregroundStyle(cardGold.opacity(0.4))
                Text("Musicon")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.22))
            }
        }
    }

    // MARK: - Helpers

    private func makeInfoBadges(item: SetlistItem) -> [String] {
        var badges: [String] = []
        if let key = item.key, !key.isEmpty { badges.append(key) }
        if let tempo = item.tempo { badges.append("\(tempo) BPM") }
        if let ts = item.timeSignature, !ts.isEmpty { badges.append(ts) }
        return badges
    }
}
