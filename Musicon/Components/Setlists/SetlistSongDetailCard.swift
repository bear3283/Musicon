//
//  SetlistSongDetailCard.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Detailed song card with number, info, structure, and sheet music
//  iPad landscape: two-column layout (left: info + structure, right: sheet music)
//

import SwiftUI
import SwiftData
import PencilKit

struct SetlistSongDetailCard: View {
    @Environment(\.modelContext) private var modelContext
    let index: Int
    let item: SetlistItem
    let isEditing: Bool
    let onDelete: () -> Void
    var isIPad: Bool = false
    // iPhone 가로: 페이저가 실제 가용 크기를 넘겨 2열 레이아웃을 그림
    var iPhoneLandscape: Bool = false
    var availableSize: CGSize = .zero

    @State private var showingItemDetail = false
    @State private var showingDeleteAlert = false
    @State private var selectedSheetImageIndex: Int? = nil   // 악보 탭 → 바로 핀·필기 편집
    // Phase 2: 정보 섹션 인라인 편집 상태 (구조는 SetlistItemStructureSection 자체 관리)
    @State private var editingInfo = false

    /// 콘티 내 전체 곡 수 (정보 편집기 order/total 용)
    private var itemTotal: Int { max((item.setlist?.items ?? []).count, index) }
    @State private var isLandscapeOrientation: Bool = {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return false }
        return scene.interfaceOrientation.isLandscape
    }()

    @Query private var customSections: [CustomSectionType]

    // 첫 번째 악보 이미지 비율로 높이 동적 계산 (세로/iPhone용)
    private var sheetMusicDisplayHeight: CGFloat {
        guard let firstData = item.sheetMusicImages.first,
              let uiImage = UIImage(data: firstData) else { return 300 }
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let screenWidth = scene?.screen.bounds.width ?? 390
        let cardPadding: CGFloat = 32
        let paddingOffset: CGFloat = isIPad ? Spacing.xxl : Spacing.lg
        let imageWidth = screenWidth - cardPadding - (paddingOffset * 2)
        let aspectRatio = uiImage.size.width / uiImage.size.height
        return imageWidth / aspectRatio
    }

    // MARK: - Body

    var body: some View {
        Group {
            if isIPad && isLandscapeOrientation {
                landscapeLayout
            } else if iPhoneLandscape {
                iPhoneLandscapeLayout
            } else {
                portraitLayout
            }
        }
        // 섹션별 카드로 분리 — 단일 배경 제거 (각 v2Card 가 배경 담당)
        // iPhone 은 페이저가 가로 패딩 담당(이중 패딩 방지), iPad 가로는 본문이 담당
        .padding(.horizontal, isIPad ? Spacing.lg : 0)
        .padding(.vertical, Spacing.sm)
        .background {
            if DeviceType.isIPad {
                Color.clear
                    .fullScreenCover(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
                    .fullScreenCover(item: Binding(
                        get: { selectedSheetImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedSheetImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(item: item, images: item.sheetMusicImages, currentIndex: editIndex.index)
                        }
                    }
            } else {
                Color.clear
                    .sheet(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
                    .sheet(item: Binding(
                        get: { selectedSheetImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedSheetImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(item: item, images: item.sheetMusicImages, currentIndex: editIndex.index)
                                .presentationDetents([.large])
                                .presentationDragIndicator(.hidden)
                        }
                    }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            DispatchQueue.main.async {
                guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
                isLandscapeOrientation = scene.interfaceOrientation.isLandscape
            }
        }
        .alert(LocalizedString.setlistCardDeleteTitle.localized, isPresented: $showingDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {}
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                onDelete()
            }
        } message: {
            Text(LocalizedString.setlistCardDeleteMessage.localized)
        }
    }

    // MARK: - Portrait Layout (기존)

    @ViewBuilder
    private var portraitLayout: some View {
        // 정보 / 구조 / 악보(메모) 를 각각 별도 카드로 (곡 상세와 동일 패턴, 섹션별 인라인 편집)
        // iPhone 은 섹션 간 간격을 줄임 (md), iPad 세로는 lg 유지
        VStack(alignment: .leading, spacing: isIPad ? Spacing.lg : Spacing.md) {
            sectionCard { infoSectionView }
            // 구조가 비어 있어도 항상 표시 → 콘티에서 구조 추가 가능 (빠른추가 버튼)
            sectionCard { structureSectionView2 }
            if !item.sheetMusicImages.isEmpty {
                sectionCard { sheetMusicPortraitView }
            }
        }
    }

    // MARK: - Phase 2: 섹션별 인라인 편집 뷰

    /// 정보 섹션 — 읽기(헤더) + 편집 토글 시 정보/메모 에디터 인라인
    @ViewBuilder
    private var infoSectionView: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            songHeaderView
            if editingInfo {
                Divider()
                SetlistItemOrderAndInfoSection(order: index, total: itemTotal, item: item)
                SetlistItemNotesSection(item: item)
            }
        }
    }

    /// 구조 섹션 — 곡 구조(SongStructureSection)와 동일한 컴포넌트 패턴 (추가 버튼 + 우측 토글, 자체 읽기/편집)
    @ViewBuilder
    private var structureSectionView2: some View {
        SetlistItemStructureSection(item: item)
    }

    /// 곡 상세의 v2Card 와 동일한 섹션 카드 컨테이너
    @ViewBuilder
    private func sectionCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(isIPad ? Spacing.lg : Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
            .ambientShadow(intensity: 0.5)
    }

    // MARK: - Landscape Layout (iPad 가로 전용 2열)

    @ViewBuilder
    private var landscapeLayout: some View {
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let screenHeight = scene?.screen.bounds.height ?? 768

        let pageHeight = screenHeight * 0.86
        HStack(alignment: .top, spacing: Spacing.lg) {

            // ── 왼쪽 열: 정보 + 구조 — 편집 시 내부에서 아래로 스크롤 (악보 침범 안 함)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    sectionCard { infoSectionView }
                    // 구조가 비어 있어도 항상 표시 → 콘티에서 구조 추가 가능
                    sectionCard { structureSectionView2 }
                }
                .padding(.bottom, Spacing.lg)
            }
            .frame(maxWidth: .infinity)

            // ── 오른쪽 열: 악보 카드 (고정 높이 — 왼쪽 편집과 무관)
            if !item.sheetMusicImages.isEmpty {
                sectionCard { sheetMusicLandscapeView }
                    .frame(width: landscapeSheetMusicColumnWidth)
            }
        }
        // 페이지 높이 고정 → 왼쪽 편집이 늘어나도 전체 높이/악보가 커지지 않음
        .frame(maxWidth: .infinity, alignment: .top)
        .frame(height: pageHeight)
    }

    // MARK: - iPhone 가로 2열 (곡 상세 가로와 동일 패턴 — 정보+구조 | 악보)

    @ViewBuilder
    private var iPhoneLandscapeLayout: some View {
        let hasSheet = !item.sheetMusicImages.isEmpty
        // 악보 열은 약 절반, 정보+구조 열이 나머지
        let rightWidth = hasSheet ? availableSize.width * 0.5 : 0

        HStack(alignment: .top, spacing: Spacing.md) {
            // 왼쪽 열: 정보 + 구조 (편집 시 내부 스크롤, 악보 침범 안 함)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Spacing.md) {
                    sectionCard { infoSectionView }
                    // 구조가 비어 있어도 항상 표시 → 콘티에서 구조 추가 가능
                    sectionCard { structureSectionView2 }
                }
                .padding(.bottom, Spacing.md)
            }
            .frame(maxWidth: .infinity)

            // 오른쪽 열: 악보 (헤더 좌측 + 이미지 전체 높이)
            if hasSheet {
                sectionCard { sheetMusicLandscapeSideHeaderView }
                    .frame(width: rightWidth)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .frame(height: availableSize.height)
    }

    // MARK: - Shared Subviews

    @ViewBuilder
    private var songHeaderView: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            Text("\(index)")
                .font(isIPad ? .largeTitle : .displaySmall)
                .fontWeight(.bold)
                .foregroundStyle(Color.accentGold)
                .frame(width: isIPad ? 44 : 34, alignment: .leading)

            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(isIPad ? .title3 : .titleSmall)
                    .lineLimit(1)
                    .multilineTextAlignment(.leading)
                // 조표 / BPM / 박자 / YouTube 두 번째 줄
                let hasYouTube = item.youtubeLink.map { !$0.isEmpty } ?? false
                if item.key != nil || item.tempo != nil || item.timeSignature != nil || hasYouTube {
                    HStack(spacing: 6) {
                        if let key = item.key { Badge(key, style: .code, isLarge: isIPad) }
                        if let tempo = item.tempo { Badge("\(tempo) BPM", style: .tempo, isLarge: isIPad) }
                        if let ts = item.timeSignature { Badge(ts, style: .signature, isLarge: isIPad) }
                        if let youtubeLink = item.youtubeLink, !youtubeLink.isEmpty,
                           let youtubeURL = URL(string: youtubeLink) {
                            Link(destination: youtubeURL) {
                                Image(systemName: "play.circle.fill")
                                    .font(isIPad ? .callout : .caption2)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, isIPad ? 8 : 6)
                                    .padding(.vertical, isIPad ? 5 : 4)
                                    .background(Color.red)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) { editingInfo.toggle() }
            } label: {
                Image(systemName: editingInfo ? "checkmark.circle.fill" : "pencil")
                    .font(isIPad ? .title2 : .body)
                    .foregroundStyle(Color.accentGold)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(LocalizedString.setlistSongEditLabel.localized)
            .accessibilityHint(LocalizedString.setlistSongEditHint.localized)

            if isEditing {
                Button {
                    showingDeleteAlert = true
                } label: {
                    Image(systemName: "trash")
                        .font(isIPad ? .title2 : .body)
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedString.setlistSongDeleteLabel.localized)
                .accessibilityHint(LocalizedString.a11ySetlistItemDeleteHint.localized(item.title))
            }
        }
    }

    @ViewBuilder
    private var sectionStructureView: some View {
        let chipFont: Font = isIPad ? .title3 : .caption
        let chipPadH: CGFloat = isIPad ? 14 : 8
        let chipPadV: CGFloat = isIPad ? 8 : 4

        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.songStructure.localized)
                .font(isIPad ? .headline : .subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            let sorted = (item.sections ?? []).sorted(by: { $0.order < $1.order })
            let runs = sorted.groupedConsecutive(
                by: { $0.displayLabel },
                id: { $0.id }
            )
            let flatItems: [SectionFlowItem] = runs.enumerated().flatMap { idx, run -> [SectionFlowItem] in
                idx < runs.count - 1
                    ? [.chip(run.representative, count: run.count), .arrow(idx)]
                    : [.chip(run.representative, count: run.count)]
            }
            // iPad 가로/세로 모두 FlowLayout 자동 줄넘김 (pairedGroups 제거)
            FlowLayout(spacing: isIPad ? 8 : 4, lineSpacing: isIPad ? 8 : 4) {
                ForEach(flatItems) { item in
                    switch item {
                    case .chip(let section, let count):
                        let color = getSectionColor(for: section)
                        Text(count > 1 ? "\(section.displayLabel) ×\(count)" : section.displayLabel)
                            .font(chipFont)
                            .fontWeight(.semibold)
                            .foregroundStyle(color)
                            .padding(.horizontal, chipPadH)
                            .padding(.vertical, chipPadV)
                            .background(color.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: isIPad ? 8 : 6))
                    case .arrow:
                        Image(systemName: "arrow.right")
                            .font(isIPad ? .body : .caption)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, chipPadV) // 칩 높이에 맞춤
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func notesView(notes: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.setlistItemNotes.localized)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.textPrimary)

            Text(notes.detectLinks())
                .font(isIPad ? .body : .caption)
                .foregroundStyle(.secondary)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(isIPad ? 12 : 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    // MARK: - Sheet Music: Portrait

    @ViewBuilder
    private var sheetMusicPortraitView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sheetMusicSectionTitle.localized)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.textPrimary)

            if isIPad {
                // iPad: 가로 스크롤 (기존 유지)
                let paddingOffset: CGFloat = Spacing.xxl
                GeometryReader { geometry in
                    let imageWidth = geometry.size.width - (paddingOffset * 2)
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: 16) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    let displaySize = calculateDisplaySize(imageSize: uiImage.size, imageWidth: imageWidth)
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: displaySize.width, height: displaySize.height)
                                        .overlay { pinAnnotationOverlay(uiImage: uiImage, index: index) }
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .onTapGesture { selectedSheetImageIndex = index }
                                        .scrollTransition { content, phase in
                                            content.scaleEffect(phase.isIdentity ? 1 : 0.95)
                                        }
                                }
                            }
                        }
                        .padding(.horizontal, paddingOffset)
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                }
                .frame(height: sheetMusicDisplayHeight)
            } else {
                // iPhone: 세로 쌓기 — 이미지가 가로 너비를 꽉 채우고 아래로 이어짐
                LazyVStack(spacing: 12) {
                    ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                        if let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .overlay { pinAnnotationOverlay(uiImage: uiImage, index: index) }
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .onTapGesture { selectedSheetImageIndex = index }
                        }
                    }
                }
            }

            // 메모 (악보 바로 아래)
            if let notes = item.notes, !notes.isEmpty {
                notesView(notes: notes)
            }
        }
    }

    // MARK: - Sheet Music: Landscape (오른쪽 열 전체 높이 채움)

    @ViewBuilder
    private var sheetMusicLandscapeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.sheetMusicSectionTitle.localized)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.textPrimary)

            // GeometryReader로 실제 가용 높이 측정 → 카드 하단까지 이미지 채움
            GeometryReader { geo in
                sheetImagesContent(imageHeight: geo.size.height)
            }
        }
    }

    /// iPhone 가로: 헤더를 왼쪽에 두고 악보를 그 오른쪽에 전체 높이로 길게 배치
    private var sheetMusicLandscapeSideHeaderView: some View {
        HStack(alignment: .top, spacing: 8) {
            // 헤더 — 왼쪽 (이미지가 헤더 하단이 아닌 헤더 높이부터 시작)
            Text(LocalizedString.sheetMusicSectionTitle.localized)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color.textPrimary)
                .fixedSize()

            // 악보 이미지 — 오른쪽, 전체 높이
            GeometryReader { geo in
                sheetImagesContent(imageHeight: geo.size.height)
            }
        }
    }

    /// 악보 이미지 렌더링 (가로 공용 — 단일/다중)
    @ViewBuilder
    private func sheetImagesContent(imageHeight: CGFloat) -> some View {
        if item.sheetMusicImages.count == 1,
           let imageData = item.sheetMusicImages.first,
           let uiImage = UIImage(data: imageData) {
            let ar = uiImage.size.width / uiImage.size.height
            let displayWidth = imageHeight * ar
            ZStack(alignment: .topLeading) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(width: displayWidth, height: imageHeight)
                    .overlay { pinAnnotationOverlay(uiImage: uiImage, index: 0) }
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .onTapGesture { selectedSheetImageIndex = 0 }
            }
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 16) {
                    ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                        if let uiImage = UIImage(data: imageData) {
                            let ar = uiImage.size.width / uiImage.size.height
                            let displayWidth = imageHeight * ar
                            ZStack(alignment: .topLeading) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: displayWidth, height: imageHeight)
                                    .overlay { pinAnnotationOverlay(uiImage: uiImage, index: index) }
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .onTapGesture { selectedSheetImageIndex = index }
                            }
                            .frame(width: displayWidth, height: imageHeight)
                            .scrollTransition { content, phase in
                                content.scaleEffect(phase.isIdentity ? 1 : 0.95)
                            }
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
        }
    }

    // MARK: - Landscape Sheet Music Column Width

    private var landscapeSheetMusicColumnWidth: CGFloat {
        guard let firstData = item.sheetMusicImages.first,
              let uiImage = UIImage(data: firstData) else { return 400 }
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let screenWidth = scene?.screen.bounds.width ?? 1024
        let screenHeight = scene?.screen.bounds.height ?? 768
        // maxHeight(0.85) 기준으로 이미지 높이 계산 → 열 너비 = 이미지 자연 너비
        let imageHeight = screenHeight * 0.85 - 32
        let aspectRatio = uiImage.size.width / uiImage.size.height
        let naturalWidth = imageHeight * aspectRatio + Spacing.sm
        // 악보 열이 화면의 65% 초과 시 곡정보 열이 너무 좁아짐 → 상한 제한
        let maxWidth = screenWidth * 0.65
        return min(naturalWidth, maxWidth)
    }

    // MARK: - Pin + Annotation Overlay

    @ViewBuilder
    private func pinAnnotationOverlay(uiImage: UIImage, index: Int) -> some View {
        let imagePins = item.pins(forImageIndex: index)
        let annotationDrawing = item.annotation(forImageIndex: index)

        if !imagePins.isEmpty || !annotationDrawing.strokes.isEmpty {
            GeometryReader { geo in
                let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                // 필기 오버레이 (크로스 디바이스 정확한 위치)
                if !annotationDrawing.strokes.isEmpty {
                    let canvasSize = item.annotationCanvasSize(forImageIndex: index)
                        ?? annotationCanvasSize()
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

                // 핀 오버레이
                ForEach(imagePins) { pin in
                    PinBadgeView(pin: pin, baseScale: isIPad ? 1.0 : 0.7)
                        .position(
                            x: rect.minX + pin.normalizedX * rect.width,
                            y: rect.minY + pin.normalizedY * rect.height
                        )
                        .allowsHitTesting(false)
                }
            }
        }
    }

    // MARK: - Helpers

    private func calculateDisplaySize(imageSize: CGSize, imageWidth: CGFloat) -> CGSize {
        let aspectRatio = imageSize.width / imageSize.height
        return CGSize(width: imageWidth, height: imageWidth / aspectRatio)
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex)
        }
        return (section.type ?? .verse).color(context: modelContext)
    }
}

// 섹션 구조 FlowLayout용 평탄화 항목
private enum SectionFlowItem: Identifiable {
    case chip(SetlistItemSection, count: Int)
    case arrow(Int)
    var id: String {
        switch self {
        case .chip(let s, _): return "chip-\(s.id)"
        case .arrow(let i):   return "arrow-\(i)"
        }
    }
}
