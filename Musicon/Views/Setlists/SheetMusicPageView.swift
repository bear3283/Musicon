//
//  SheetMusicPageView.swift
//  Musicon
//
//  악보 한 페이지(이미지 + 필기 + 핀 오버레이) 표시 뷰.
//  SetlistSheetMusicView.swift 에서 분리.
//

import SwiftUI
import SwiftData
import PencilKit

struct SheetMusicPageView: View {
    @Environment(\.modelContext) private var modelContext

    let item: SetlistItem
    let songOrder: Int
    let imageIndex: Int
    let totalImagesInSong: Int
    let imageData: Data
    let currentPage: Int
    let totalPages: Int
    let isDarkMode: Bool
    var sessionAnnotation: PKDrawing? = nil
    var sessionCanvasSize: CGSize? = nil

    /// 전체 페이지 기준 절대 인덱스 — 이미지 캐시 키.
    let pageIndex: Int
    /// 디코드 결과 캐시. 호출 측(뷰어)이 소유해 페이지 전환 시 창을 옮긴다.
    @ObservedObject var imageCache: SheetMusicImageCache

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var showHeader = true
    @State private var hideHeaderTask: Task<Void, Never>?

    @AppStorage("sheetMusicChipScale") private var chipScale: Double = 1.0

    // MARK: - Chip 크기 helpers (iPad 악보보기용, chipScale 연속 배율 적용)
    private var chipFont: Font { .system(size: 18 * chipScale) }
    private var chipPadH: CGFloat { 16 * chipScale }
    private var chipPadV: CGFloat { 9 * chipScale }
    private var chipSpacing: CGFloat { 9 * chipScale }
    private var chipLineSpacing: CGFloat { 10 * chipScale }

    // 제목 폰트 (iPad: callout, iPhone: caption)
    private var titleFont: Font { isIPad ? .callout : .caption }

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    private var sectionRuns: [SectionRun<SetlistItemSection>] {
        sortedSections.groupedConsecutive(by: { $0.displayLabel }, id: { $0.id })
    }

    var isIPad: Bool { DeviceType.isIPad }

    /// 이미지 방향 판별 (가로 악보: width > height).
    /// 크기만 필요하므로 **픽셀을 디코드하지 않는다** — 캐시가 헤더만 읽어 준다.
    /// (예전엔 여기서 `UIImage(data:)` 로 전체를 디코드했고, computed property 라
    ///  body 가 평가될 때마다 반복됐다.)
    var imageIsLandscape: Bool {
        guard let size = imageCache.size(at: pageIndex, data: imageData) else { return false }
        return size.width > size.height
    }

    var body: some View {
        GeometryReader { geometry in
            let viewIsLandscape = geometry.size.width > geometry.size.height

            ZStack {
                (isDarkMode ? Color.black : Color(.systemGray6)).ignoresSafeArea()

                if isIPad && viewIsLandscape {
                    if imageIsLandscape {
                        ipadLandscapeImageLayout(geometry: geometry)
                    } else {
                        ipadPortraitImageLayout(geometry: geometry)
                    }
                } else if !viewIsLandscape {
                    sheetMusicImageView(geometry: geometry)
                } else {
                    sheetMusicImageView(geometry: geometry)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    VStack(spacing: 0) {
                        if showHeader {
                            headerView(geometry: geometry, isLandscape: true)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        Spacer()
                    }
                }
            }
            .onAppear {
                if !isIPad { showHeaderTemporarily() }
            }
            .onTapGesture {
                if !isIPad && viewIsLandscape { showHeaderTemporarily() }
            }
        }
    }

    // MARK: - iPad landscape + 가로 악보 레이아웃

    @ViewBuilder
    private func ipadLandscapeImageLayout(geometry: GeometryProxy) -> some View {
        VStack(spacing: 0) {
            sectionStructureTopBar()
            sheetMusicImageView(geometry: geometry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - iPad landscape + 세로 악보 레이아웃

    @ViewBuilder
    private func ipadPortraitImageLayout(geometry: GeometryProxy) -> some View {
        HStack(spacing: 0) {
            sectionSidebarPanel()
                .frame(width: 400)

            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(width: 1)

            sheetMusicImageView(geometry: geometry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - 구조 사이드바 (iPad 가로 + 세로 악보용)

    private func sectionSidebarPanel() -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("\(songOrder). \(item.title)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                let hasMetadata = item.key != nil || item.tempo != nil || item.timeSignature != nil
                if hasMetadata {
                    HStack(spacing: 8) {
                        if let key = item.key { musicInfoChip(text: key, color: .blue, large: true) }
                        if let tempo = item.tempo { musicInfoChip(text: "\(tempo) BPM", color: .green, large: true) }
                        if let ts = item.timeSignature { musicInfoChip(text: ts, color: .orange, large: true) }
                    }
                    Divider().background(Color.black.opacity(0.12))
                }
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
                                .background(getSectionColor(for: section))
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            if idx < sectionRuns.count - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.textTertiary)
                                    .padding(.vertical, chipPadV)
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Color(.systemGray6))
    }

    @ViewBuilder
    private func musicInfoChip(text: String, color: Color, large: Bool = false) -> some View {
        Text(text)
            .font(large ? .body : .subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(.white)
            .padding(.horizontal, large ? 16 : 12)
            .padding(.vertical, large ? 8 : 6)
            .background(color.opacity(0.85))
            .clipShape(Capsule())
    }

    // MARK: - 곡 구조 상단 바 (iPad 가로 + 가로 악보용)

    private func sectionStructureTopBar() -> some View {
        return VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("\(songOrder). \(item.title)")
                    .font(titleFont)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                if let key = item.key { musicInfoChip(text: key, color: .blue) }
                if let tempo = item.tempo { musicInfoChip(text: "\(tempo) BPM", color: .green) }
                if let ts = item.timeSignature { musicInfoChip(text: ts, color: .orange) }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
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
                            .background(getSectionColor(for: section))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        if idx < sectionRuns.count - 1 {
                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.textTertiary)
                                .padding(.vertical, chipPadV)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
            }
        }
    }

    // MARK: - 악보 이미지 뷰

    @ViewBuilder
    private func sheetMusicImageView(geometry: GeometryProxy? = nil) -> some View {
        if let uiImage = imageCache.image(at: pageIndex, data: imageData) {
            let imagePins = item.pins(forImageIndex: imageIndex)
            let imageChordPins = item.chordPins(forImageIndex: imageIndex)
            let annotationDrawing: PKDrawing = {
                if let s = sessionAnnotation, !s.strokes.isEmpty { return s }
                return item.annotation(forImageIndex: imageIndex)
            }()
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    GeometryReader { geo in
                        let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                        if !annotationDrawing.strokes.isEmpty {
                            let canvasSize = sessionCanvasSize
                                ?? item.annotationCanvasSize(forImageIndex: imageIndex)
                                ?? geo.size
                            let drawTimeImageRect = renderedImageRect(imageSize: uiImage.size, in: canvasSize)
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

                        if !imagePins.isEmpty {
                            ForEach(imagePins) { pin in
                                PinBadgeView(pin: pin)
                                    .position(
                                        x: rect.minX + pin.normalizedX * rect.width,
                                        y: rect.minY + pin.normalizedY * rect.height
                                    )
                                    .allowsHitTesting(false)
                            }
                        }

                        ForEach(imageChordPins) { pin in
                            ChordPinBadgeView(pin: pin)
                                .position(
                                    x: rect.minX + pin.normalizedX * rect.width,
                                    y: rect.minY + pin.normalizedY * rect.height
                                )
                                .allowsHitTesting(false)
                        }
                    }
                }
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let delta = value / lastScale
                            lastScale = value
                            scale = min(max(scale * delta, 1.0), 4.0)
                        }
                        .onEnded { _ in
                            lastScale = 1.0
                            if scale < 1.0 {
                                withAnimation(.spring(response: 0.3)) {
                                    scale = 1.0
                                    offset = .zero
                                }
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: scale > 1.0 ? 0 : 1000)
                        .onChanged { value in
                            if scale > 1.0 {
                                offset = CGSize(
                                    width: lastOffset.width + value.translation.width,
                                    height: lastOffset.height + value.translation.height
                                )
                            }
                        }
                        .onEnded { _ in
                            if scale > 1.0 { lastOffset = offset }
                        }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.3)) {
                        if scale > 1.0 {
                            scale = 1.0; offset = .zero; lastOffset = .zero
                        } else {
                            scale = 2.0
                        }
                    }
                }
        }
    }

    // MARK: - 헤더 (세로 모드 / iPhone 가로용)

    @ViewBuilder
    private func headerView(geometry: GeometryProxy, isLandscape: Bool) -> some View {
        VStack(spacing: isIPad ? 12 : 8) {
            HStack {
                Text("\(songOrder).")
                    .font(isIPad ? .largeTitle : .title3)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)

                Text(item.title)
                    .font(isIPad ? .largeTitle : .title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Spacer()

                if totalImagesInSong > 1 {
                    Text(String(format: LocalizedString.sheetMusicImageOf.localized, imageIndex + 1, totalImagesInSong))
                        .font(isIPad ? .body : .caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, isIPad ? 12 : 8)
                        .padding(.vertical, isIPad ? 6 : 4)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, isIPad ? 32 : 16)

            HStack(spacing: isIPad ? 16 : 8) {
                if let key = item.key {
                    Text(key)
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.blue.opacity(isDarkMode ? 0.7 : 0.4))
                        .clipShape(Capsule())
                }
                if let tempo = item.tempo {
                    Text("\(tempo) BPM")
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.green.opacity(isDarkMode ? 0.7 : 0.4))
                        .clipShape(Capsule())
                }
                if let timeSignature = item.timeSignature {
                    Text(timeSignature)
                        .font(isIPad ? .title3 : .caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, isIPad ? 16 : 8)
                        .padding(.vertical, isIPad ? 8 : 4)
                        .background(.orange.opacity(isDarkMode ? 0.7 : 0.4))
                        .clipShape(Capsule())
                }
                Spacer()
            }
            .padding(.horizontal, isIPad ? 32 : 16)

            // 곡 순서 — 연속 동일 섹션 묶음, 2개씩 줄 바꿈
            if !sectionRuns.isEmpty {
                let runRows = stride(from: 0, to: sectionRuns.count, by: 2).map { i in
                    Array(sectionRuns[i..<min(i + 2, sectionRuns.count)])
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(LocalizedString.sheetMusicOrder.localized)
                        .font(isIPad ? .headline : .caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, isIPad ? 32 : 16)

                    VStack(alignment: .leading, spacing: isIPad ? 6 : 4) {
                        ForEach(Array(runRows.enumerated()), id: \.offset) { rowIdx, rowRuns in
                            HStack(spacing: isIPad ? 8 : 6) {
                                ForEach(Array(rowRuns.enumerated()), id: \.element.representative.id) { colIdx, run in
                                    let globalIdx = rowIdx * 2 + colIdx
                                    let isLast = globalIdx == sectionRuns.count - 1
                                    let section = run.representative

                                    Text(run.displayText(baseLabel: section.displayLabel))
                                        .font(isIPad ? .body : .caption)
                                        .fontWeight(isIPad ? .semibold : .medium)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, isIPad ? 12 : 8)
                                        .padding(.vertical, isIPad ? 6 : 4)
                                        .background(getSectionColor(for: section))
                                        .clipShape(RoundedRectangle(cornerRadius: isIPad ? 8 : 6))

                                    if !isLast {
                                        Image(systemName: "arrow.right")
                                            .font(isIPad ? .callout : .caption2)
                                            .foregroundStyle(Color.textTertiary)
                                    }
                                }
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, isIPad ? 32 : 16)
                }
            }
        }
        .padding(.vertical, isIPad ? 16 : 12)
        .background {
            if isDarkMode {
                Color.black.opacity(0.95)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
    }

    private func showHeaderTemporarily() {
        hideHeaderTask?.cancel()
        withAnimation(.easeInOut(duration: 0.3)) { showHeader = true }
        let hideDelay: UInt64 = isIPad ? 3_000_000_000 : 2_000_000_000
        hideHeaderTask = Task {
            try? await Task.sleep(nanoseconds: hideDelay)
            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.3)) { showHeader = false }
            }
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        section.color(context: modelContext)
    }
}
