//
//  SongShareDetailView.swift
//  Musicon
//
//  곡 공유용 상세 카드. ImageRenderer 로 UIImage 화하여 메시징 앱에 실제 전송된다.
//  고정 폭 600pt, 가변 높이. SetlistShareDetailView 와 동일한 비주얼 언어.
//  포함: 제목, 키/BPM/박자 배지, 구조 칩, 악보 이미지(필기·핀 포함), 메모.
//
//  단일 곡(곡 상세 공유)과 여러 곡(곡 목록 번들 공유)을 모두 처리한다.
//

import SwiftUI
import SwiftData
import PencilKit

// MARK: - Flow Layout

/// 섹션 칩을 자동 줄바꿈하는 레이아웃
private struct SongChipFlowLayout: Layout {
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

struct SongShareDetailView: View {
    let songs: [Song]
    /// 커스텀 섹션 색상 조회용.
    /// 이 뷰는 ImageRenderer로 렌더되어 @Environment(\.modelContext)를 상속받지 못하므로
    /// 반드시 호출부에서 명시적으로 넘겨야 한다.
    let modelContext: ModelContext?

    /// 단일 곡 공유용 편의 이니셜라이저
    init(song: Song, modelContext: ModelContext? = nil) {
        self.songs = [song]
        self.modelContext = modelContext
    }

    init(songs: [Song], modelContext: ModelContext? = nil) {
        self.songs = songs
        self.modelContext = modelContext
    }

    private let cardWidth: CGFloat = 600
    private let hPad: CGFloat = 28
    private let cardGold = Color(red: 0.85, green: 0.65, blue: 0.13)
    private let bg1 = Color(red: 0.10, green: 0.10, blue: 0.14)
    private let bg2 = Color(red: 0.07, green: 0.07, blue: 0.10)

    /// 여러 곡일 때만 번호를 매기고 들여쓴다
    private var isBundle: Bool { songs.count > 1 }
    private var indent: CGFloat { isBundle ? 30 : 0 }

    /// ImageRenderer 의 CGContext 높이 한계(약 32,767px @2x ≒ 16,000pt)를 넘지 않도록
    /// 번들 공유에서는 곡당 악보 장수를 제한한다.
    private var maxSheetsPerSong: Int { isBundle ? 2 : 10 }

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
                ForEach(Array(songs.enumerated()), id: \.element.id) { idx, song in
                    songRow(index: idx + 1, song: song)
                    if idx < songs.count - 1 {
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
                Image(systemName: "music.note")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(cardGold)
                Text("Musicon")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.45))
                Spacer()
            }

            // 단일 곡이면 곡 제목을, 번들이면 곡 수를 헤더 제목으로 사용
            Text(isBundle ? "곡 \(songs.count)개" : (songs.first?.title ?? ""))
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(2)

            if isBundle {
                Text(songs.map { $0.title }.joined(separator: " · "))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.white.opacity(0.4))
                    .lineLimit(2)
            } else if let song = songs.first {
                let badges = makeInfoBadges(song: song)
                if !badges.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(badges, id: \.self) { badge in
                            infoBadge(badge)
                        }
                    }
                    .padding(.top, 2)
                }
            }
        }
    }

    // MARK: - Song Row

    private func songRow(index: Int, song: Song) -> some View {
        let sections = (song.sections ?? []).sorted { $0.order < $1.order }
        let infoBadges = makeInfoBadges(song: song)
        let allSheets: [(offset: Int, image: UIImage)] = song.sheetMusicImages
            .enumerated()
            .compactMap { idx, data in
                guard let img = UIImage(data: data) else { return nil }
                return (idx, img)
            }
        let sheetImages = Array(allSheets.prefix(maxSheetsPerSong))
        let hiddenSheetCount = allSheets.count - sheetImages.count
        // 번호 컬럼만큼 들여쓴 뒤 남는 실제 콘텐츠 폭 (좌우 여백 안쪽으로 정확히 들어가도록)
        let contentLeading = isBundle ? indent + 10 : 0
        let imgContentWidth = cardWidth - hPad * 2 - contentLeading

        return VStack(alignment: .leading, spacing: 12) {

            // ① 번들일 때만 번호 + 제목 (단일 곡은 헤더에 이미 있음)
            if isBundle {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(index)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(cardGold)
                        .frame(width: indent, alignment: .trailing)

                    Text(song.title)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                }

                // ② 정보 배지 (key · BPM · 박자)
                if !infoBadges.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(infoBadges, id: \.self) { badge in
                            infoBadge(badge)
                        }
                    }
                    .padding(.leading, contentLeading)
                }
            }

            // ③ 구조 — 컬러 칩 + 화살표 + FlowLayout 줄바꿈 (연속 동일 섹션은 ×N 표기)
            if !sections.isEmpty {
                let runs = sections.groupedConsecutive(
                    by: { $0.displayLabel },
                    id: { $0.id }
                )
                SongChipFlowLayout(spacing: 7) {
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

            // ④ 악보 이미지 (필기 · 핀 오버레이 포함)
            if !sheetImages.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(sheetImages, id: \.offset) { imgTuple in
                        sheetImageView(song: song, imgTuple: imgTuple, contentWidth: imgContentWidth)
                    }

                    if hiddenSheetCount > 0 {
                        Text("+ 악보 \(hiddenSheetCount)장 더 (앱에서 확인)")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.4))
                            .padding(.top, 2)
                    }
                }
                .padding(.leading, contentLeading)
            }

            // ⑤ 메모
            if let notes = song.notes, !notes.isEmpty {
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

    // MARK: - Sheet Image

    private func sheetImageView(
        song: Song,
        imgTuple: (offset: Int, image: UIImage),
        contentWidth: CGFloat
    ) -> some View {
        let aspect = imgTuple.image.size.height / max(imgTuple.image.size.width, 1)
        let imgHeight = contentWidth * aspect
        let imagePins = song.pins(forImageIndex: imgTuple.offset)
        let annotationDrawing = song.annotation(forImageIndex: imgTuple.offset)

        return Image(uiImage: imgTuple.image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: contentWidth, height: imgHeight)
            .overlay {
                GeometryReader { geo in
                    let rect = renderedImageRect(imageSize: imgTuple.image.size, in: geo.size)

                    // 필기 오버레이 (핀 아래 레이어)
                    // 드로잉은 전체화면 뷰어 좌표계로 저장됨 → 저장된 캔버스 크기로 원본 rect 복원 후 스케일링
                    if !annotationDrawing.strokes.isEmpty {
                        let canvasSize = song.annotationCanvasSize(forImageIndex: imgTuple.offset)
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

    // MARK: - Section Chip

    private func sectionChip(_ section: SongSection, count: Int = 1) -> some View {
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

    private func infoBadge(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(cardGold)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(cardGold.opacity(0.15))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(cardGold.opacity(0.35), lineWidth: 1))
    }

    private func makeInfoBadges(song: Song) -> [String] {
        var badges: [String] = []
        if let key = song.key, !key.isEmpty { badges.append(key) }
        if let tempo = song.tempo { badges.append("\(tempo) BPM") }
        if let ts = song.timeSignature, !ts.isEmpty { badges.append(ts) }
        return badges
    }
}
