//
//  SetlistDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//

import SwiftUI
import SwiftData

struct SetlistDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let setlist: Setlist

    @State private var isEditing = false
    @State private var showingAddSong = false
    @State private var showingSheetMusicView = false
    @State private var showingShareSheet = false
    @State private var currentSongIndex = 0
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?
    @State private var pdfURL: URL?
    @State private var showingExportError = false
    @State private var isExportingPDF = false

    var sortedItems: [SetlistItem] {
        (setlist.items ?? []).sorted { $0.order < $1.order }
    }

    // 악보가 있는지 확인
    var hasSheetMusic: Bool {
        sortedItems.contains { !$0.sheetMusicImages.isEmpty }
    }

    var emptyStateView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "music.note.list")
                .font(.system(size: 60, weight: .light))
                .foregroundStyle(Color.accentGold.opacity(0.6))

            Text(LocalizedString.setlistSongsEmpty.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            Text(LocalizedString.setlistSongsEmptyDescription.localized)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    var addSongButton: some View {
        Button {
            showingAddSong = true
        } label: {
            HStack {
                Image(systemName: "plus.circle")
                Text(LocalizedString.setlistSongsAdd.localized)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentGold.opacity(0.1))
            .foregroundStyle(Color.accentGold)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .accessibilityLabel(LocalizedString.setlistSongsAdd.localized)
        .accessibilityHint(LocalizedString.setlistSongsAdd.localized)
    }

    var body: some View {
        Group {
            if isEditing {
                // 편집 모드: 전체 스크롤 가능한 리스트
                List {
                    // 콘티 정보 섹션
                    Section {
                        SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: 0, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // 구분선
                    Section {
                        Divider()
                    }
                    .listRowInsets(EdgeInsets(top: Spacing.md, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.md, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // 곡 목록 헤더
                    Section {
                        Text(LocalizedString.setlistSongs.localized)
                            .font(.headline)
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.md, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // 곡 목록 (드래그 가능)
                    if sortedItems.isEmpty {
                        Section {
                            emptyStateView
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    } else {
                        Section {
                            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                                SetlistSongSimpleCard(
                                    index: index + 1,
                                    item: item,
                                    onDelete: {
                                        deleteItem(item)
                                    }
                                )
                                .listRowInsets(EdgeInsets(top: Spacing.xs, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.xs, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                            .onMove { from, to in
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    moveItem(from: from, to: to)
                                }
                            }
                        }
                    }

                    // 곡 추가 버튼
                    Section {
                        addSongButton
                    }
                    .listRowInsets(EdgeInsets(top: Spacing.xs, leading: DeviceType.isIPad ? Spacing.xxl : Spacing.lg, bottom: Spacing.xs, trailing: DeviceType.isIPad ? Spacing.xxl : Spacing.lg))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.interactively)
            } else {
                // 일반 모드: 화면 전체 활용
                GeometryReader { geometry in
                    VStack(alignment: .leading, spacing: 0) {
                        // 콘티 정보
                        VStack(alignment: .leading, spacing: 24) {
                            SetlistInfoSection(setlist: setlist, isEditing: $isEditing)

                            Divider()

                            Text(LocalizedString.setlistSongs.localized)
                                .font(.headline)
                        }
                        .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

                        // 곡 카드 (페이지 형식) - 남은 공간 모두 사용
                        if sortedItems.isEmpty {
                            VStack {
                                Spacer()
                                emptyStateView
                                addSongButton
                                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                                Spacer()
                            }
                        } else {
                            ZStack {
                                TabView(selection: $currentSongIndex) {
                                    ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                                        ScrollView {
                                            SetlistSongDetailCard(
                                                index: index + 1,
                                                item: item,
                                                isEditing: isEditing,
                                                onDelete: {
                                                    deleteItem(item)
                                                },
                                                isIPad: DeviceType.isIPad,
                                                availableHeight: geometry.size.height
                                            )
                                            .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                                        }
                                        .tag(index)
                                    }
                                }
                                .tabViewStyle(.page(indexDisplayMode: .never))
                                .onChange(of: currentSongIndex) { _, _ in
                                    showIndicatorTemporarily()
                                }
                                .onAppear {
                                    showIndicatorTemporarily()
                                }

                                // 커스텀 페이지 인디케이터
                                if showPageIndicator && sortedItems.count > 1 {
                                    VStack {
                                        Spacer()
                                        HStack(spacing: 8) {
                                            ForEach(0..<sortedItems.count, id: \.self) { index in
                                                Circle()
                                                    .fill(index == currentSongIndex ? Color.white : Color.white.opacity(0.5))
                                                    .frame(width: 8, height: 8)
                                            }
                                        }
                                        .padding(.vertical, 12)
                                        .padding(.horizontal, 16)
                                        .background(Color.black.opacity(0.5))
                                        .clipShape(Capsule())
                                        .padding(.bottom, 20)
                                    }
                                    .transition(.opacity)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(setlist.title)
        .navigationBarTitleDisplayMode(DeviceType.isIPad ? .inline : .large)
        .tint(Color.accentGold)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    // 공유 버튼
                    Button {
                        exportToPDF()
                    } label: {
                        Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.a11ySetlistShare.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistShareHint.localized)

                    // 악보 보기 버튼 (악보가 있을 때만)
                    if hasSheetMusic {
                        Button {
                            showingSheetMusicView = true
                        } label: {
                            Label(LocalizedString.setlistSheetMusicView.localized, systemImage: "music.note.list")
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel(LocalizedString.a11ySetlistSheetMusic.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistSheetMusicHint.localized)
                    }

                    // 편집 버튼
                    Button(isEditing ? LocalizedString.actionDone.localized : LocalizedString.actionEdit.localized) {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isEditing.toggle()
                        }
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                    .accessibilityHint(isEditing ? LocalizedString.a11ySetlistEditHintEnabled.localized : LocalizedString.a11ySetlistEditHintDisabled.localized)
                }
            }
        }
        .sheet(isPresented: $showingAddSong) {
            AddSongToSetlistView(setlist: setlist)
        }
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(isPresented: $showingSheetMusicView) {
                        SetlistSheetMusicView(setlist: setlist)
                    }
            } else {
                // iPhone: sheet with large detent
                Color.clear
                    .sheet(isPresented: $showingSheetMusicView) {
                        SetlistSheetMusicView(setlist: setlist)
                            .presentationDetents([.large])
                            .presentationDragIndicator(.hidden)
                    }
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            if let pdfURL = pdfURL {
                ShareSheet(items: [pdfURL])
            }
        }
        .alert(LocalizedString.alertPDFExportErrorTitle.localized, isPresented: $showingExportError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertPDFExportErrorMessage.localized)
        }
        .overlay {
            if isExportingPDF {
                // 로딩 오버레이
                ZStack {
                    Color.black.opacity(0.4)
                        .ignoresSafeArea()

                    VStack(spacing: 16) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(1.5)
                            .tint(.white)

                        Text(LocalizedString.alertPDFExportProgress.localized)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    .padding(32)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.ultraThinMaterial)
                    )
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isExportingPDF)
        .environment(\.editMode, isEditing ? .constant(.active) : .constant(.inactive))
    }

    private func moveItem(from: IndexSet, to: Int) {
        var items = sortedItems
        items.move(fromOffsets: from, toOffset: to)

        // 순서 재정렬
        for (index, item) in items.enumerated() {
            item.order = index
        }

        setlist.updatedAt = Date()
        try? modelContext.save()
    }

    private func deleteItem(_ item: SetlistItem) {
        if let index = setlist.items?.firstIndex(where: { $0.id == item.id }) {
            setlist.items?.remove(at: index)
            modelContext.delete(item)

            // 순서 재정렬
            for (index, item) in sortedItems.enumerated() {
                item.order = index
            }

            setlist.updatedAt = Date()
            try? modelContext.save()
        }
    }

    private func showIndicatorTemporarily() {
        // 기존 타이머 취소
        hideTask?.cancel()

        // 인디케이터 표시
        withAnimation {
            showPageIndicator = true
        }

        // 2초 후 숨기기
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation {
                    showPageIndicator = false
                }
            }
        }
    }

    private func exportToPDF() {
        print("📤 Export to PDF button tapped")

        // 로딩 시작
        isExportingPDF = true

        // 비동기로 PDF 생성
        Task {
            let pdfRenderer = SetlistPDFRenderer(setlist: setlist)

            // 백그라운드 스레드에서 PDF 생성
            let url = await Task.detached(priority: .userInitiated) {
                pdfRenderer.generatePDF()
            }.value

            // 메인 스레드로 돌아와서 UI 업데이트
            await MainActor.run {
                isExportingPDF = false

                if let url = url {
                    print("✅ PDF generated, showing share sheet")
                    pdfURL = url
                    showingShareSheet = true
                } else {
                    print("❌ PDF generation failed, showing error alert")
                    showingExportError = true
                }
            }
        }
    }
}

// 곡 간단 카드 (편집 모드용 - 번호, 제목, 기본 정보만)
struct SetlistSongSimpleCard: View {
    let index: Int
    let item: SetlistItem
    let onDelete: () -> Void

    @State private var showingDeleteAlert = false

    var accessibilityDescription: String {
        var description = "\(index)번, \(item.title)"

        var details: [String] = []
        if let key = item.key {
            details.append("코드 \(key)")
        }
        if let tempo = item.tempo {
            details.append("템포 \(tempo) BPM")
        }
        if let timeSignature = item.timeSignature {
            details.append("박자 \(timeSignature)")
        }

        if !details.isEmpty {
            description += ", " + details.joined(separator: ", ")
        }

        return description
    }

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            // 번호
            Text("\(index)")
                .font(.displaySmall)
                .fontWeight(.bold)
                .foregroundStyle(Color.accentGold)
                .frame(width: 40)

            // 곡 정보
            VStack(alignment: .leading, spacing: Spacing.sm) {
                // 제목
                Text(item.title)
                    .font(.titleSmall)

                // 코드, 템포, 박자
                HStack(spacing: Spacing.sm) {
                    if let key = item.key {
                        Badge(key, style: .code)
                    }

                    if let tempo = item.tempo {
                        Badge("\(tempo) BPM", style: .tempo)
                    }

                    if let timeSignature = item.timeSignature {
                        Badge(timeSignature, style: .signature)
                    }
                }
            }

            Spacer()

            // 삭제 버튼
            Button {
                showingDeleteAlert = true
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("곡 삭제")
            .accessibilityHint("\(item.title)을(를) 콘티에서 삭제합니다")
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityDescription)
        .alert("곡 삭제", isPresented: $showingDeleteAlert) {
            Button("취소", role: .cancel) {}
            Button("삭제", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("이 곡을 콘티에서 삭제하시겠습니까?")
        }
    }
}

// 곡 상세 카드 (번호, 곡정보, 구조, 악보 포함)
struct SetlistSongDetailCard: View {
    @Environment(\.modelContext) private var modelContext
    let index: Int
    let item: SetlistItem
    let isEditing: Bool
    let onDelete: () -> Void
    var isIPad: Bool = false
    var availableHeight: CGFloat = 1000

    @State private var showingItemDetail = false
    @State private var showingDeleteAlert = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            // 헤더: 번호, 제목, 삭제 버튼
            HStack(alignment: .center, spacing: Spacing.md) {
                // 번호
                Text("\(index)")
                    .font(.displaySmall)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.accentGold)
                    .frame(width: 40)

                // 곡 제목
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.titleSmall)
                }

                Spacer()

                // 설정 버튼
                Button {
                    showingItemDetail = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .foregroundStyle(Color.accentGold)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("곡 설정")
                .accessibilityHint("코드, 템포, 구조, 메모를 변경할 수 있습니다")

                // 삭제 버튼 (편집 모드에서만)
                if isEditing {
                    Button {
                        showingDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("곡 삭제")
                    .accessibilityHint("\(item.title)을(를) 콘티에서 삭제합니다")
                }
            }

            // 곡 정보
            HStack(spacing: Spacing.sm) {
                if let key = item.key {
                    Badge(key, style: .code)
                }

                if let tempo = item.tempo {
                    Badge("\(tempo) BPM", style: .tempo)
                }

                if let timeSignature = item.timeSignature {
                    Badge(timeSignature, style: .signature)
                }

                if item.notes != nil {
                    Image(systemName: "note.text")
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            }

            // 곡 구조
            if !(item.sections ?? []).isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("구조")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    let sortedSections = (item.sections ?? []).sorted(by: { $0.order < $1.order })

                    FlowLayout(spacing: 6) {
                        ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                            HStack(spacing: 3) {
                                let sectionColor = (section.type ?? .verse).color
                                Text(section.displayLabel)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundStyle(sectionColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(sectionColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))

                                if index < sortedSections.count - 1 {
                                    Image(systemName: "arrow.right")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            // 악보 이미지
            if !item.sheetMusicImages.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("악보")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    GeometryReader { geometry in
                        let imageWidth: CGFloat = geometry.size.width * (isIPad ? 0.90 : 0.85)
                        let spacing: CGFloat = 16

                        ScrollView(.horizontal, showsIndicators: false) {
                            LazyHStack(alignment: .top, spacing: spacing) {
                                ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                    if let uiImage = UIImage(data: imageData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: imageWidth)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .scrollTransition { content, phase in
                                                content
                                                    .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                            }
                                    }
                                }
                            }
                            .scrollTargetLayout()
                            .padding(.horizontal, (geometry.size.width - imageWidth) / 2)
                        }
                        .scrollTargetBehavior(.viewAligned)
                    }
                    .frame(height: isIPad ? 500 : 350)

                    // 메모 (악보 바로 아래)
                    if let notes = item.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("메모")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)

                            Text(notes)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
            } else {
                // iPhone: sheet
                Color.clear
                    .sheet(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
            }
        }
        .alert("곡 삭제", isPresented: $showingDeleteAlert) {
            Button("취소", role: .cancel) {}
            Button("삭제", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("이 곡을 콘티에서 삭제하시겠습니까?")
        }
    }
}

// ShareSheet (UIKit UIActivityViewController wrapper)
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        print("📤 Creating UIActivityViewController with \(items.count) items")
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)

        // iPad에서 popover 설정
        if let popoverController = controller.popoverPresentationController {
            print("📤 Configuring popover for iPad")
            popoverController.sourceView = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }?.rootViewController?.view
            popoverController.sourceRect = CGRect(
                x: UIScreen.main.bounds.width / 2,
                y: UIScreen.main.bounds.height / 2,
                width: 0,
                height: 0
            )
            popoverController.permittedArrowDirections = []
        } else {
            print("📤 No popover configuration needed (iPhone)")
        }

        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// PDF 생성기
class SetlistPDFRenderer {
    let setlist: Setlist

    init(setlist: Setlist) {
        self.setlist = setlist
    }

    func generatePDF() -> URL? {
        print("📄 Starting PDF generation for setlist: \(setlist.title)")

        let pdfMetaData = [
            kCGPDFContextCreator: "Musicon",
            kCGPDFContextTitle: setlist.title
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        // A4 가로 (Landscape)
        let pageWidth: CGFloat = 842  // A4 가로
        let pageHeight: CGFloat = 595  // A4 세로
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { context in
            let margin: CGFloat = 30
            let columnWidth = (pageWidth - margin * 3) / 2  // 2등분

            let headerFont = UIFont.systemFont(ofSize: 12, weight: .regular)
            let titleFont = UIFont.boldSystemFont(ofSize: 13)
            let bodyFont = UIFont.systemFont(ofSize: 12)
            let captionFont = UIFont.systemFont(ofSize: 12, weight: .regular)

            let sortedItems = (setlist.items ?? []).sorted { $0.order < $1.order }

            // 슬롯 배치: 각 슬롯은 곡 또는 추가 악보를 담을 수 있음
            var slots: [(item: SetlistItem, sheetIndex: Int)] = []

            for item in sortedItems {
                // 첫 번째 슬롯: 곡 정보 + 첫 악보
                slots.append((item: item, sheetIndex: 0))

                // 추가 악보들
                if item.sheetMusicImages.count > 1 {
                    for sheetIndex in 1..<item.sheetMusicImages.count {
                        slots.append((item: item, sheetIndex: sheetIndex))
                    }
                }
            }

            var slotIndex = 0

            while slotIndex < slots.count {
                context.beginPage()

                // 머리말 그리기 (각 페이지 상단)
                let headerY: CGFloat = margin

                // 콘티 제목, 공연 날짜, 메모를 한 줄에 표시
                var headerText = setlist.title
                if let performanceDate = setlist.performanceDate {
                    headerText += " | \(formatDate(performanceDate))"
                }
                if let notes = setlist.notes, !notes.isEmpty {
                    headerText += " | 메모: \(notes)"
                }

                let headerAttributes: [NSAttributedString.Key: Any] = [
                    .font: headerFont,
                    .foregroundColor: UIColor.darkGray
                ]
                headerText.draw(at: CGPoint(x: margin, y: headerY), withAttributes: headerAttributes)

                let contentStartY = headerY + 20

                // 왼쪽 슬롯
                if slotIndex < slots.count {
                    let slot = slots[slotIndex]
                    drawSlot(
                        item: slot.item,
                        sheetIndex: slot.sheetIndex,
                        x: margin,
                        y: contentStartY,
                        width: columnWidth,
                        height: pageHeight - contentStartY - margin,
                        titleFont: titleFont,
                        bodyFont: bodyFont,
                        captionFont: captionFont,
                        isFirstSheet: slot.sheetIndex == 0
                    )
                    slotIndex += 1
                }

                // 오른쪽 슬롯
                if slotIndex < slots.count {
                    let slot = slots[slotIndex]
                    drawSlot(
                        item: slot.item,
                        sheetIndex: slot.sheetIndex,
                        x: margin * 2 + columnWidth,
                        y: contentStartY,
                        width: columnWidth,
                        height: pageHeight - contentStartY - margin,
                        titleFont: titleFont,
                        bodyFont: bodyFont,
                        captionFont: captionFont,
                        isFirstSheet: slot.sheetIndex == 0
                    )
                    slotIndex += 1
                }
            }
        }

        // 임시 파일로 저장
        let fileName = "\(setlist.title).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        print("📄 PDF data size: \(data.count) bytes")
        print("📄 Attempting to save to: \(tempURL.path)")

        do {
            try data.write(to: tempURL)
            print("✅ PDF saved successfully at: \(tempURL.path)")
            return tempURL
        } catch {
            print("❌ PDF 저장 실패: \(error.localizedDescription)")
            return nil
        }
    }

    private func drawSlot(
        item: SetlistItem,
        sheetIndex: Int,
        x: CGFloat,
        y: CGFloat,
        width: CGFloat,
        height: CGFloat,
        titleFont: UIFont,
        bodyFont: UIFont,
        captionFont: UIFont,
        isFirstSheet: Bool
    ) {
        var currentY = y

        // 첫 번째 악보일 때만 곡 정보 표시
        if isFirstSheet {
            let sortedItems = (item.setlist?.items ?? []).sorted { $0.order < $1.order }
            let songNumber = (sortedItems.firstIndex(where: { $0.id == item.id }) ?? 0) + 1

            // 1행: 번호 + 제목 + 기본 정보
            var firstLine = "\(songNumber). \(item.title)"

            var infoText = ""
            if let key = item.key {
                infoText += "코드: \(key)"
            }
            if let tempo = item.tempo {
                if !infoText.isEmpty { infoText += " | " }
                infoText += "템포: \(tempo) BPM"
            }
            if let timeSignature = item.timeSignature {
                if !infoText.isEmpty { infoText += " | " }
                infoText += "박자: \(timeSignature)"
            }

            if !infoText.isEmpty {
                firstLine += "  (\(infoText))"
            }

            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: titleFont,
                .foregroundColor: UIColor.black
            ]
            firstLine.draw(at: CGPoint(x: x, y: currentY), withAttributes: titleAttributes)
            currentY += 18

            // 2행: 곡 구조 (자동 줄바꿈)
            let sortedSections = (item.sections ?? []).sorted { $0.order < $1.order }
            if !sortedSections.isEmpty {
                let structureText = "구조: " + sortedSections.map { $0.displayLabel }.joined(separator: " → ")
                let structureAttributes: [NSAttributedString.Key: Any] = [
                    .font: captionFont,
                    .foregroundColor: UIColor.darkGray
                ]

                // 텍스트가 컬럼 너비 안에서 필요한 높이 계산
                let boundingRect = (structureText as NSString).boundingRect(
                    with: CGSize(width: width, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: structureAttributes,
                    context: nil
                )

                // 컬럼 너비 안에서 자동 줄바꿈되도록 그리기
                let structureRect = CGRect(x: x, y: currentY, width: width, height: boundingRect.height)
                (structureText as NSString).draw(in: structureRect, withAttributes: structureAttributes)

                // 실제 텍스트 높이만큼 currentY 업데이트
                currentY += boundingRect.height + 2
            }

            // 곡 정보와 악보 사이 간격
            currentY += 5
        }

        // 악보 이미지
        var imageEndY = currentY
        if sheetIndex < item.sheetMusicImages.count {
            let imageData = item.sheetMusicImages[sheetIndex]
            if let uiImage = UIImage(data: imageData) {
                // 곡 메모를 위한 공간 예약 (메모가 있을 경우)
                let notesHeight: CGFloat = (item.notes != nil && !item.notes!.isEmpty) ? 40 : 0
                let availableHeight = y + height - currentY - notesHeight
                let imageRect = CGRect(x: x, y: currentY, width: width, height: availableHeight)

                // 이미지를 비율을 유지하면서 영역에 맞게 조정
                let imageAspect = uiImage.size.width / uiImage.size.height
                let rectAspect = imageRect.width / imageRect.height

                var drawRect = imageRect
                if imageAspect > rectAspect {
                    // 이미지가 더 넓음 - 너비에 맞춤
                    let newHeight = imageRect.width / imageAspect
                    drawRect = CGRect(
                        x: imageRect.minX,
                        y: imageRect.minY,
                        width: imageRect.width,
                        height: newHeight
                    )
                } else {
                    // 이미지가 더 높음 - 높이에 맞춤
                    let newWidth = imageRect.height * imageAspect
                    drawRect = CGRect(
                        x: imageRect.minX,
                        y: imageRect.minY,
                        width: newWidth,
                        height: imageRect.height
                    )
                }

                uiImage.draw(in: drawRect)
                imageEndY = drawRect.maxY
            }
        }

        // 곡 메모 (악보 이미지 밑에 표시)
        if let notes = item.notes, !notes.isEmpty {
            let notesY = imageEndY + 10
            let notesText = "메모: \(notes)"
            let notesAttributes: [NSAttributedString.Key: Any] = [
                .font: captionFont,
                .foregroundColor: UIColor.darkGray
            ]
            let notesRect = CGRect(x: x, y: notesY, width: width, height: 30)
            notesText.draw(in: notesRect, withAttributes: notesAttributes)
        }
    }

    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack {
        SetlistDetailView(setlist: Setlist(
            title: "주일 예배",
            performanceDate: Date(),
            notes: "테스트 메모"
        ))
    }
    .modelContainer(for: Setlist.self, inMemory: true)
}
