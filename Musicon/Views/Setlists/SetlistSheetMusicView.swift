//
//  SetlistSheetMusicView.swift
//  Musicon
//
//  Created by bear on 10/15/25.
//

import SwiftUI
import SwiftData
import PencilKit

// 악보 페이지 데이터 구조체
struct SheetMusicPageData: Identifiable {
    let id = UUID()
    let item: SetlistItem
    let order: Int
    let imageIndex: Int
    let imageData: Data
}

struct SetlistSheetMusicView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var setlist: Setlist

    @State private var currentPage = 0
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?
    @State private var showExitConfirm = false

    // 필기 편집
    @State private var isAnnotating = false
    @State private var annotationBuffer = AnnotationEditBuffer()
    @State private var currentDrawing: PKDrawing = PKDrawing()

    // 모든 악보 이미지를 순서대로 수집
    var allSheetMusicData: [SheetMusicPageData] {
        let sortedItems = (setlist.items ?? []).sorted { $0.order < $1.order }
        var result: [SheetMusicPageData] = []
        for (songIndex, item) in sortedItems.enumerated() {
            let displayOrder = songIndex + 1
            for (index, imageData) in item.sheetMusicImages.enumerated() {
                result.append(SheetMusicPageData(
                    item: item,
                    order: displayOrder,
                    imageIndex: index,
                    imageData: imageData
                ))
            }
        }
        return result
    }

    var body: some View {
        Group {
            if allSheetMusicData.isEmpty {
                ContentUnavailableView {
                    Label(LocalizedString.songSheetMusicEmpty.localized, systemImage: "music.note.list")
                } description: {
                    Text(LocalizedString.songSheetMusicEmpty.localized)
                }
            } else {
                TabView(selection: $currentPage) {
                    ForEach(0..<allSheetMusicData.count, id: \.self) { index in
                        let data = allSheetMusicData[index]
                        if isAnnotating && index == currentPage,
                           let uiImage = UIImage(data: data.imageData) {
                            // 필기 편집 모드 — AnnotatableSheetMusicPageView
                            AnnotatableSheetMusicPageView(
                                image: uiImage,
                                imageIndex: data.imageIndex,
                                pins: [],  // 필기 중 핀 숨김
                                isAnnotating: true,
                                drawing: $currentDrawing
                            )
                            .tag(index)
                            .ignoresSafeArea()
                        } else {
                            SheetMusicPageView(
                                item: data.item,
                                songOrder: data.order,
                                imageIndex: data.imageIndex,
                                totalImagesInSong: data.item.sheetMusicImages.count,
                                imageData: data.imageData,
                                currentPage: index + 1,
                                totalPages: allSheetMusicData.count,
                                isDarkMode: false
                            )
                            .tag(index)
                        }
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea(edges: .bottom)
                // 필기 중 페이지 스와이프 차단 (PencilKit 제스처 충돌 방지)
                .scrollDisabled(isAnnotating)
                .onChange(of: currentPage) { _, newPage in
                    if isAnnotating {
                        // 페이지 이동 시 현재 드로잉 저장 (scrollDisabled로 막히나 안전장치)
                        annotationBuffer.setDrawing(currentDrawing, forImageIndex: allSheetMusicData[currentPage].imageIndex)
                        currentDrawing = loadDrawing(forPage: newPage)
                    }
                    showIndicatorTemporarily()
                }
                .onAppear {
                    UIApplication.shared.isIdleTimerDisabled = true
                    showIndicatorTemporarily()
                }
                .onDisappear {
                    UIApplication.shared.isIdleTimerDisabled = false
                }
                .overlay(alignment: .bottom) {
                    if showPageIndicator && !isAnnotating {
                        performanceHUD
                    }
                }
            }
        }
        .navigationTitle(LocalizedString.setlistSheetMusicView.localized)
        .navigationBarTitleDisplayMode(.inline)
        // NavigationStack push로 표시 — 뒤로가기 버튼을 커스텀으로 교체 (실수 나가기 방지)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            // 커스텀 뒤로가기 (공연 종료 확인)
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showExitConfirm = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .fontWeight(.semibold)
                        Text(LocalizedString.actionDone.localized)
                    }
                    .foregroundStyle(Color.accentGold)
                }
            }
            // 필기 편집 버튼
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    toggleAnnotating()
                } label: {
                    Image(systemName: isAnnotating ? "pencil.circle.fill" : "pencil.circle")
                        .foregroundStyle(isAnnotating ? Color.accentGold : .secondary)
                }
                .accessibilityLabel(isAnnotating ? "필기 완료" : "필기 추가")
            }
        }
        .confirmationDialog("공연을 종료하시겠습니까?", isPresented: $showExitConfirm, titleVisibility: .visible) {
            Button("종료", role: .destructive) {
                saveAnnotationsAndDismiss()
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        }
    }

    // MARK: - Performance HUD

    private var performanceHUD: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation {
                    if currentPage > 0 { currentPage -= 1 }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .disabled(currentPage == 0)
            .opacity(currentPage == 0 ? 0.3 : 1.0)

            Text("\(currentPage + 1) / \(allSheetMusicData.count)")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())

            Button {
                withAnimation {
                    if currentPage < allSheetMusicData.count - 1 { currentPage += 1 }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .disabled(currentPage == allSheetMusicData.count - 1)
            .opacity(currentPage == allSheetMusicData.count - 1 ? 0.3 : 1.0)
        }
        .padding(.bottom, 50)
        .transition(.opacity)
    }

    // MARK: - Annotation Helpers

    private func toggleAnnotating() {
        if isAnnotating {
            // 편집 종료: 현재 드로잉 저장
            if currentPage < allSheetMusicData.count {
                let data = allSheetMusicData[currentPage]
                annotationBuffer.setDrawing(currentDrawing, forImageIndex: data.imageIndex)
            }
        } else {
            // 편집 시작: 현재 페이지 드로잉 로드
            currentDrawing = loadDrawing(forPage: currentPage)
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            isAnnotating.toggle()
        }
    }

    private func loadDrawing(forPage page: Int) -> PKDrawing {
        guard page < allSheetMusicData.count else { return PKDrawing() }
        let data = allSheetMusicData[page]
        let buffered = annotationBuffer.drawing(forImageIndex: data.imageIndex)
        if !buffered.strokes.isEmpty { return buffered }
        return data.item.annotation(forImageIndex: data.imageIndex)
    }

    private func saveAnnotationsAndDismiss() {
        if isAnnotating, currentPage < allSheetMusicData.count {
            let data = allSheetMusicData[currentPage]
            annotationBuffer.setDrawing(currentDrawing, forImageIndex: data.imageIndex)
        }
        // 변경된 페이지의 아이템에 각각 저장
        var processedItems = Set<ObjectIdentifier>()
        for (index, pageData) in allSheetMusicData.enumerated() {
            _ = index
            let itemId = ObjectIdentifier(pageData.item)
            guard !processedItems.contains(itemId) else { continue }
            processedItems.insert(itemId)
            pageData.item.saveAnnotations(from: annotationBuffer)
        }
        try? modelContext.save()
        dismiss()
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation { showPageIndicator = true }
        let hideDelay: UInt64 = DeviceType.isIPad ? 3_000_000_000 : 2_000_000_000
        hideTask = Task {
            try? await Task.sleep(nanoseconds: hideDelay)
            if !Task.isCancelled {
                withAnimation { showPageIndicator = false }
            }
        }
    }
}

// 개별 악보 페이지 뷰
struct SheetMusicPageView: View {
    let item: SetlistItem
    let songOrder: Int
    let imageIndex: Int
    let totalImagesInSong: Int
    let imageData: Data
    let currentPage: Int
    let totalPages: Int
    let isDarkMode: Bool

    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    @State private var showHeader = true
    @State private var hideHeaderTask: Task<Void, Never>?

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var isIPad: Bool {
        DeviceType.isIPad
    }

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height
            let isPortrait = !isLandscape

            ZStack {
                // 배경
                Color.black.ignoresSafeArea()

                if isPortrait {
                    // 세로 모드 (iPhone/iPad): 헤더와 악보가 겹치지 않도록 VStack 구조
                    VStack(spacing: 0) {
                        // 헤더 섹션
                        headerView(geometry: geometry, isLandscape: isLandscape)

                        // 악보 이미지
                        sheetMusicImageView()
                    }
                } else {
                    // 가로 모드: 오버레이 방식 (탭으로 헤더 표시/숨김)
                    sheetMusicImageView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // 헤더 - 오버레이
                    VStack(spacing: 0) {
                        if showHeader {
                            headerView(geometry: geometry, isLandscape: isLandscape)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        Spacer()
                    }
                }
            }
            .onAppear {
                showHeaderTemporarily()
            }
            .onTapGesture {
                // Single tap to show/hide header in landscape mode
                if isLandscape {
                    showHeaderTemporarily()
                }
            }
        }
    }

    @ViewBuilder
    private func sheetMusicImageView() -> some View {
        if let uiImage = UIImage(data: imageData) {
            let imagePins = item.pins(forImageIndex: imageIndex)
            let annotationDrawing = item.annotation(forImageIndex: imageIndex)
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    GeometryReader { geo in
                        let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                        // 필기 오버레이
                        if !annotationDrawing.strokes.isEmpty {
                            let annotationImage = annotationDrawing.image(
                                from: CGRect(origin: .zero, size: rect.size),
                                scale: UIScreen.main.scale
                            )
                            Image(uiImage: annotationImage)
                                .resizable()
                                .frame(width: rect.width, height: rect.height)
                                .position(x: rect.midX, y: rect.midY)
                                .allowsHitTesting(false)
                        }

                        // 핀 오버레이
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
                            if scale > 1.0 {
                                lastOffset = offset
                            }
                        }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.3)) {
                        if scale > 1.0 {
                            scale = 1.0
                            offset = .zero
                            lastOffset = .zero
                        } else {
                            scale = 2.0
                        }
                    }
                }
        }
    }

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

            // 곡 기본 정보 - iPad에서 더 큰 뱃지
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

            // 곡 순서 - 가로 모드는 가로 스크롤, 세로 모드는 여러 줄로
            if !sortedSections.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(LocalizedString.sheetMusicOrder.localized)
                        .font(isIPad ? .headline : .caption)
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, isIPad ? 32 : 16)

                    if isIPad && isLandscape {
                        // iPad 가로 모드: 가로 스크롤
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                                    HStack(spacing: 6) {
                                        Text(section.displayLabel)
                                            .font(.title3)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .background(getSectionColor(for: section))
                                            .clipShape(RoundedRectangle(cornerRadius: 10))

                                        if index < sortedSections.count - 1 {
                                            Image(systemName: "arrow.right")
                                                .font(.body)
                                                .fontWeight(.semibold)
                                                .foregroundStyle(.white.opacity(0.6))
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 32)
                        }
                    } else {
                        // iPhone 또는 iPad 세로 모드: FlowLayout으로 여러 줄 표시
                        FlowLayout(spacing: isIPad ? 8 : 6) {
                            ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                                HStack(spacing: isIPad ? 4 : 3) {
                                    Text(section.displayLabel)
                                        .font(isIPad ? .body : .caption)
                                        .fontWeight(isIPad ? .semibold : .medium)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, isIPad ? 12 : 8)
                                        .padding(.vertical, isIPad ? 6 : 4)
                                        .background(getSectionColor(for: section))
                                        .clipShape(RoundedRectangle(cornerRadius: isIPad ? 8 : 6))

                                    if index < sortedSections.count - 1 {
                                        Image(systemName: "arrow.right")
                                            .font(isIPad ? .callout : .caption2)
                                            .foregroundStyle(.white.opacity(0.6))
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, isIPad ? 32 : 16)
                    }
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
        // Cancel existing hide task
        hideHeaderTask?.cancel()

        // Show header
        withAnimation(.easeInOut(duration: 0.3)) {
            showHeader = true
        }

        // Hide after delay (iPad: 3 seconds, iPhone: 2 seconds)
        let hideDelay: UInt64 = isIPad ? 3_000_000_000 : 2_000_000_000
        hideHeaderTask = Task {
            try? await Task.sleep(nanoseconds: hideDelay)
            if !Task.isCancelled {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showHeader = false
                }
            }
        }
    }

    /// 섹션별 색상 가져오기
    private func getSectionColor(for section: SetlistItemSection) -> Color {
        let sectionType = section.type ?? .verse
        return sectionType.color
    }
}

#Preview {
    // Preview용 ModelConfiguration - CloudKit 비활성화
    let schema = Schema([
        Song.self,
        SongSection.self,
        Setlist.self,
        SetlistItem.self,
        SetlistItemSection.self
    ])
    let config = ModelConfiguration(
        schema: schema,
        isStoredInMemoryOnly: true
        // cloudKitDatabase 명시적으로 제외 (Preview용)
    )
    let container = try! ModelContainer(for: schema, configurations: config)

    let song1 = Song(title: "Amazing Grace", tempo: 120, key: "C", timeSignature: "4/4")
    let song2 = Song(title: "How Great Thou Art", tempo: 100, key: "G", timeSignature: "4/4")

    let setlist = Setlist(title: "주일 예배", performanceDate: Date())
    setlist.items = [] // 옵셔널 배열 초기화

    let item1 = SetlistItem(order: 0, cloneFrom: song1)
    item1.setlist = setlist
    setlist.items?.append(item1)

    let item2 = SetlistItem(order: 1, cloneFrom: song2)
    item2.setlist = setlist
    setlist.items?.append(item2)

    container.mainContext.insert(song1)
    container.mainContext.insert(song2)
    container.mainContext.insert(setlist)
    container.mainContext.insert(item1)
    container.mainContext.insert(item2)

    return SetlistSheetMusicView(setlist: setlist)
        .modelContainer(container)
}
