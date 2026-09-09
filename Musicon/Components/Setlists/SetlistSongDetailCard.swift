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
import PhotosUI
import PDFKit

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
    // 콘티에서 다듬은 곡을 개인 라이브러리의 새 곡으로 저장(승격)
    @State private var showingSavedAsSongAlert = false
    @State private var savedSongTitle = ""

    // 콘티 곡 → 팀 자료실
    @State private var showingTeamPicker = false
    @State private var showingAddedToTeamAlert = false
    @State private var addedTeamName = ""
    /// 편집 권한이 있는 팀이 하나라도 있는지 — 없으면 메뉴 항목 자체를 숨긴다.
    /// 매 렌더마다 저장소 B를 조회하지 않도록 onAppear에서 한 번만 계산.
    @State private var hasEditableTeam = false
    @State private var selectedSheetImageIndex: Int? = nil   // 악보 탭 → 바로 핀·필기 편집
    // Phase 2: 정보 섹션 인라인 편집 상태 (구조는 SetlistItemStructureSection 자체 관리)
    @State private var editingInfo = false

    // 콘티 항목에 악보 직접 추가 (사진/파일) — 원곡과 독립. sheetMusicImages 는 이미 존재하는 필드.
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var showingImageLimitError = false
    @State private var isLoadingImages = false
    @State private var isLoadingFiles = false

    /// 콘티 내 전체 곡 수 (정보 편집기 order/total 용)
    private var itemTotal: Int { max((item.setlist?.items ?? []).count, index) }
    @State private var isLandscapeOrientation: Bool = {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return false }
        return scene.interfaceOrientation.isLandscape
    }()

    @Query private var customSections: [CustomSectionType]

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
        // iPad 세로는 본문이 좌우 패딩(md), iPad 가로는 landscapeLayout 내부에서 패딩 처리(이중 패딩·넘침 방지)
        .padding(.horizontal, (isIPad && !isLandscapeOrientation) ? Spacing.md : 0)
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
        .onChange(of: selectedPhotoItems) { _, newItems in
            if !newItems.isEmpty {
                Task { await loadImagesFromPhotos(from: newItems) }
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.image, .pdf],
            allowsMultipleSelection: true
        ) { result in
            Task { await loadImagesFromFiles(result: result) }
        }
        .alert(LocalizedString.sheetMusicImageLimitTitle.localized, isPresented: $showingImageLimitError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(String(format: LocalizedString.sheetMusicImageLimitMessage.localized, item.sheetMusicImages.count))
        }
        .alert(LocalizedString.setlistSaveAsSong.localized, isPresented: $showingSavedAsSongAlert) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.setlistSaveAsSongSuccess.localized(savedSongTitle))
        }
        .sheet(isPresented: $showingTeamPicker) {
            TeamTargetPicker(itemTitle: item.title) { teamID, folderID in
                addToTeamLibrary(teamID: teamID, folderID: folderID)
            }
        }
        .alert(LocalizedString.teamAddToLibrarySuccessTitle.localized, isPresented: $showingAddedToTeamAlert) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.teamAddToLibrarySuccessMessage.localized(item.title, addedTeamName))
        }
        .onAppear { refreshEditableTeamFlag() }
    }

    /// 콘티에서 다듬은 이 곡을 개인 라이브러리의 새 곡으로 저장(원곡·콘티와 독립).
    private func saveAsNewSong() {
        let song = SetlistItemToSongService.saveAsNewSong(item, into: modelContext)
        savedSongTitle = song.title
        showingSavedAsSongAlert = true
    }

    /// 편집 권한 있는 팀 존재 여부 — 메뉴 노출 판단용
    private func refreshEditableTeamFlag() {
        let ctx = TeamDataStore.container.mainContext
        let service = TeamService(context: ctx)
        let all = (try? ctx.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        hasEditableTeam = all.contains { team in
            ((try? service.myMembership(in: team))??.can(.editContent)) ?? false
        }
    }

    /// 콘티 곡을 팀 자료실로 값 복사 추가.
    /// 개인 저장소(A)에서 읽어 팀 저장소(B)에 쓰는 단방향 복사 — 두 컨테이너를 섞지 않는다.
    private func addToTeamLibrary(teamID: UUID, folderID: UUID?) {
        let ctx = TeamDataStore.container.mainContext
        let service = TeamContentService(context: ctx)
        let teamSong = service.addSong(fromSetlistItem: item, toTeam: teamID, folderID: folderID)

        TeamActivityService(context: ctx).log(
            teamID: teamID,
            targetType: .song,
            targetID: teamSong.id,
            changeType: .songAdded,
            summary: TeamActivityService.addedSummary(title: item.title, isSetlist: false)
        )
        try? service.save()

        let teams = (try? ctx.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        let team = teams.first { $0.id == teamID }
        addedTeamName = team?.name ?? LocalizedString.teamNameFallback.localized
        showingAddedToTeamAlert = true

        if let team {
            Task { await TeamSyncService.shared.sync(team: team, context: ctx) }
        }
    }

    // MARK: - Portrait Layout (기존)

    @ViewBuilder
    private var portraitLayout: some View {
        // 정보 / 구조 / 악보(메모) 를 각각 별도 카드로 (곡 상세와 동일 패턴, 섹션별 인라인 편집)
        // 곡 상세와 동일하게 iPad 세로 섹션 간격 sm, iPhone 은 md
        VStack(alignment: .leading, spacing: isIPad ? Spacing.sm : Spacing.md) {
            sectionCard { infoSectionView }
            // 구조가 비어 있어도 항상 표시 → 콘티에서 구조 추가 가능 (빠른추가 버튼)
            sectionCard { structureSectionView2 }
            // 악보가 비어 있어도 항상 표시 → 콘티에서 악보 직접 추가 가능 (구조와 동일 패턴)
            sectionCard { sheetMusicPortraitView }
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
        // 페이저가 넘겨준 실제 가용 높이 사용(뷰포트에 딱 맞아 세로 스크롤 없음). 없으면 화면×0.86 폴백.
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let screenHeight = scene?.screen.bounds.height ?? 768
        let pageHeight = availableSize.height > 0 ? availableSize.height : screenHeight * 0.86

        // GeometryReader 로 사이드바(탭)를 제외한 실제 가용 폭을 측정 → 그 폭 기준으로 열 분배.
        let hPad = Spacing.md  // 곡 상세와 동일: landscapeLayout 내부에서 좌우 패딩 처리(우측 여백 보장)

        // 폭: 페이저가 강제로 넘긴 실제 페이지 폭(availableSize.width)만 사용 — 중첩 GeometryReader 제거.
        // (중첩 geo 는 사이드바 토글 시 stale 되고, 두 열 모두 고정폭이면 합이 어긋나 겹침 발생했음)
        let screenW = scene?.screen.bounds.width ?? 1024
        let fullW = availableSize.width > 0 ? availableSize.width : screenW
        let contentW = fullW - hPad * 2
        // 악보 카드 폭: 첫 악보를 카드 높이에 맞췄을 때의 폭에 맞춰 hugging → 세로형 악보의 좌우 흰 여백 최소화.
        let cardInset = (isIPad ? Spacing.lg : Spacing.md) * 2
        let firstAspect: CGFloat = {
            if let data = item.sheetMusicImages.first,
               let img = UIImage(data: data), img.size.height > 0 {
                return img.size.width / img.size.height
            }
            return 0.72  // A4 세로 근사
        }()
        let hugWidth = (pageHeight - cardInset) * firstAspect + cardInset
        // 악보 카드 폭: 최소 50% 보장, 최대 64%. hugging 은 그 사이에서. (고정폭 — 곡 상세의 rightWidth 와 동일 역할)
        let sheetWidth = item.sheetMusicImages.isEmpty
            ? contentW * 0.50
            : min(contentW * 0.64, max(contentW * 0.50, hugWidth))

        // 곡 상세와 동일 구조: 왼쪽 열은 유연폭(maxWidth:.infinity)으로 남는 공간을 흡수 → 악보와 절대 겹치지 않음.
        return HStack(alignment: .top, spacing: Spacing.sm) {
            // ── 왼쪽 열: 정보 + 구조 (유연폭) — 편집 시 내부에서 아래로 스크롤
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    sectionCard { infoSectionView }
                    // 구조가 비어 있어도 항상 표시 → 콘티에서 구조 추가 가능
                    sectionCard { structureSectionView2 }
                    // 구조 하단 메모 카드 — 가로에선 정보 편집 토글 없이도 곡별 메모를 바로 적을 수 있게 상시 노출
                    sectionCard { SetlistItemNotesSection(item: item) }
                }
                .padding(.bottom, Spacing.lg)
            }
            .frame(maxWidth: .infinity)

            // ── 오른쪽 열: 악보 카드 (고정폭)
            sectionCard { sheetMusicLandscapeView }
                .frame(width: sheetWidth)
        }
        // 곡 상세와 동일: HStack 에 명시적 width 프레임을 주지 않고 좌우 hPad 여백만 → 유연 열이 남는 폭을
        // 그대로 채워 대칭 넘침 없음. (width 를 강제하면 유연 열이 못 줄어 내용이 프레임 밖으로 대칭 확장됨)
        .padding(.horizontal, hPad)
        // 페이지 높이 고정 → 왼쪽 편집이 늘어나도 전체 높이/악보가 커지지 않음
        .frame(height: pageHeight, alignment: .top)
    }

    // MARK: - iPhone 가로 2열 (곡 상세 가로와 동일 패턴 — 정보+구조 | 악보)

    @ViewBuilder
    private var iPhoneLandscapeLayout: some View {
        let hasSheet = !item.sheetMusicImages.isEmpty
        // 악보 열은 약 절반, 정보+구조 열이 나머지. 비어 있어도 추가할 수 있게 열을 유지(다소 좁게).
        let rightWidth = hasSheet ? availableSize.width * 0.5 : availableSize.width * 0.42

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

            // 오른쪽 열: 악보 (헤더 좌측 + 이미지 전체 높이). 비어도 항상 표시 → 가로에서도 추가 가능.
            sectionCard { sheetMusicLandscapeSideHeaderView }
                .frame(width: rightWidth)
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
                // 조표 / BPM / 박자 / YouTube 두 번째 줄 — FlowLayout 으로 좁을 때 줄바꿈(가로 열이 좁아도 최소너비 강제 안 함)
                let hasYouTube = item.youtubeLink.map { !$0.isEmpty } ?? false
                if item.key != nil || item.tempo != nil || item.timeSignature != nil || hasYouTube {
                    FlowLayout(spacing: 6, lineSpacing: 6) {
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

            // 콘티 곡을 밖으로 내보내는 동작 모음.
            // 편집 권한 있는 팀이 없으면 항목이 하나뿐이라 Menu 대신 단일 버튼으로 둔다.
            if hasEditableTeam {
                Menu {
                    Button {
                        saveAsNewSong()
                    } label: {
                        Label(LocalizedString.setlistSaveAsSong.localized,
                              systemImage: "square.and.arrow.down")
                    }
                    Button {
                        showingTeamPicker = true
                    } label: {
                        Label(LocalizedString.teamAddToLibrary.localized, systemImage: "person.3")
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(isIPad ? .title2 : .body)
                        .foregroundStyle(Color.accentGold)
                }
                .accessibilityLabel(LocalizedString.setlistSaveAsSong.localized)
            } else {
                Button {
                    saveAsNewSong()
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .font(isIPad ? .title2 : .body)
                        .foregroundStyle(Color.accentGold)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedString.setlistSaveAsSong.localized)
                .accessibilityHint(LocalizedString.setlistSaveAsSongHint.localized)
            }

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
            if item.sheetMusicImages.isEmpty {
                // 빈 상태 — 원곡과 별개로 이 콘티 항목에 악보를 직접 추가
                VStack(spacing: 8) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text(LocalizedString.sheetMusicEmpty.localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                // iPad·iPhone 공용: 세로로 쌓아 카드 너비를 꽉 채움 (가로 넘침 없음, 여러 장은 아래로 이어짐)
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

            // 악보 추가 버튼 (사진 / 파일) — 세로 편집 컨텍스트에서 이 콘티 항목에 직접 추가
            sheetMusicAddButtons

            // 메모 (악보 바로 아래)
            if let notes = item.notes, !notes.isEmpty {
                notesView(notes: notes)
            }
        }
    }

    /// 콘티 항목 악보 추가 버튼 (원곡 SheetMusicSection 과 동일 패턴 — 사진 라이브러리 + 파일/PDF)
    @ViewBuilder
    private var sheetMusicAddButtons: some View {
        HStack(spacing: 12) {
            // 사진 라이브러리
            PhotosPicker(
                selection: $selectedPhotoItems,
                maxSelectionCount: 10,
                matching: .images
            ) {
                HStack(spacing: 6) {
                    if isLoadingImages {
                        ProgressView().progressViewStyle(.circular).controlSize(.small)
                        Text(LocalizedString.sheetMusicAddFromSource.localized)
                    } else {
                        Image(systemName: "photo").font(.system(size: 13, weight: .semibold))
                        Text(LocalizedString.sheetMusicPhotoButton.localized)
                    }
                }
                .font(.cardSubtitle.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.brandAccent.opacity(0.12))
                .foregroundStyle(Color.brandAccent)
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            }
            .disabled(isLoadingImages)
            .buttonStyle(.plain)
            .accessibilityLabel(LocalizedString.sheetMusicPhotoButton.localized)
            .accessibilityHint(LocalizedString.sheetMusicAddFromSourceHint.localized)

            // 파일 (이미지 + PDF)
            Button {
                showFileImporter = true
            } label: {
                HStack(spacing: 6) {
                    if isLoadingFiles {
                        ProgressView().progressViewStyle(.circular).controlSize(.small)
                        Text(LocalizedString.sheetMusicAddFromSource.localized)
                    } else {
                        Image(systemName: "doc").font(.system(size: 13, weight: .semibold))
                        Text(LocalizedString.sheetMusicFileButton.localized)
                    }
                }
                .font(.cardSubtitle.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.brandAccent.opacity(0.12))
                .foregroundStyle(Color.brandAccent)
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            }
            .disabled(isLoadingFiles)
            .accessibilityLabel(LocalizedString.sheetMusicFileButton.localized)
            .accessibilityHint(LocalizedString.sheetMusicAddFromSourceHint.localized)
        }
    }

    // MARK: - Sheet Music: Landscape (오른쪽 열 전체 높이 채움)

    @ViewBuilder
    private var sheetMusicLandscapeView: some View {
        VStack(alignment: .leading, spacing: 12) {
            if item.sheetMusicImages.isEmpty {
                // 비어 있으면 자연 높이(칸이 길게 늘어나지 않음) + 세로와 동일한 큰 라벨 버튼
                VStack(spacing: 8) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text(LocalizedString.sheetMusicEmpty.localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                sheetMusicAddButtons
            } else {
                // 이미지가 있으면 헤더 없이 남은 높이 전부 이미지 (크게, 연주 집중)
                GeometryReader { geo in
                    sheetImagesContent(available: geo.size)
                }
            }
        }
    }

    /// iPhone 가로: 헤더를 왼쪽에 두고 악보를 그 오른쪽에 전체 높이로 길게 배치
    @ViewBuilder
    private var sheetMusicLandscapeSideHeaderView: some View {
        if item.sheetMusicImages.isEmpty {
            // 비어 있으면 세로 배치 + 큰 라벨 버튼(자연 높이 → 칸이 늘어나지 않음)
            VStack(alignment: .leading, spacing: 10) {
                VStack(spacing: 6) {
                    Image(systemName: "music.note.list")
                        .font(.title)
                        .foregroundStyle(.secondary)
                    Text(LocalizedString.sheetMusicEmpty.localized)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                sheetMusicAddButtons
            }
        } else {
            // 헤더 없이 악보 이미지를 전체 높이로 크게 표시
            GeometryReader { geo in
                sheetImagesContent(available: geo.size)
            }
        }
    }

    /// 악보 이미지 렌더링 (가로 공용). 열 박스(가로×세로) 안에 전체가 보이도록 맞추고 상단 정렬 → 스크롤 최소화.
    @ViewBuilder
    private func sheetImagesContent(available: CGSize) -> some View {
        if item.sheetMusicImages.count == 1,
           let imageData = item.sheetMusicImages.first,
           let uiImage = UIImage(data: imageData) {
            // 단일 악보: 열 안에 전체가 들어오게 맞춘 뒤 상단 정렬 (세로 스크롤 불필요)
            let fit = aspectFit(uiImage.size, in: available)
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: fit.width, height: fit.height)
                .overlay { pinAnnotationOverlay(uiImage: uiImage, index: 0) }
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .onTapGesture { selectedSheetImageIndex = 0 }
                .frame(width: available.width, height: available.height, alignment: .center)
        } else {
            // 여러 장: 가로로 넘겨보기(각 장이 박스에 맞춰 상단 정렬) → 세로 스크롤 없음
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                        if let uiImage = UIImage(data: imageData) {
                            let fit = aspectFit(uiImage.size, in: available)
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: fit.width, height: fit.height)
                                .overlay { pinAnnotationOverlay(uiImage: uiImage, index: index) }
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .onTapGesture { selectedSheetImageIndex = index }
                                .frame(width: available.width, height: available.height, alignment: .center)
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

    /// 이미지를 box 안에 가로·세로 모두 들어오게 맞춘 크기(aspect 유지).
    private func aspectFit(_ imageSize: CGSize, in box: CGSize) -> CGSize {
        guard imageSize.width > 0, imageSize.height > 0,
              box.width > 0, box.height > 0 else { return box }
        let scale = min(box.width / imageSize.width, box.height / imageSize.height)
        return CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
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

    // MARK: - 악보 추가 (사진 / 파일) — 이 콘티 항목에만 적용 (원곡과 독립)

    private func loadImagesFromPhotos(from items: [PhotosPickerItem]) async {
        await MainActor.run { isLoadingImages = true }
        var limitExceeded = false
        var firstNewIndex: Int? = nil

        for photoItem in items {
            let currentCount = await MainActor.run { item.sheetMusicImages.count }
            if currentCount >= 10 { limitExceeded = true; break }
            if let data = try? await photoItem.loadTransferable(type: Data.self) {
                await MainActor.run {
                    if firstNewIndex == nil { firstNewIndex = item.sheetMusicImages.count }
                    item.sheetMusicImages.append(data)
                }
            }
        }

        await MainActor.run {
            if limitExceeded { showingImageLimitError = true }
            item.setlist?.updatedAt = Date()
            try? modelContext.save()
            selectedPhotoItems = []
            isLoadingImages = false
            if let index = firstNewIndex { selectedSheetImageIndex = index }
        }
    }

    private func loadImagesFromFiles(result: Result<[URL], Error>) async {
        guard let urls = try? result.get() else { return }
        await MainActor.run { isLoadingFiles = true }
        var limitExceeded = false

        for url in urls {
            let currentCount = await MainActor.run { item.sheetMusicImages.count }
            if currentCount >= 10 { limitExceeded = true; break }

            let needsScope = url.startAccessingSecurityScopedResource()
            if url.pathExtension.lowercased() == "pdf" {
                let pdfImages = convertPDFToImages(url: url)
                for imageData in pdfImages {
                    let count = await MainActor.run { item.sheetMusicImages.count }
                    if count >= 10 { limitExceeded = true; break }
                    await MainActor.run { item.sheetMusicImages.append(imageData) }
                }
            } else if let data = try? Data(contentsOf: url) {
                await MainActor.run { item.sheetMusicImages.append(data) }
            }
            if needsScope { url.stopAccessingSecurityScopedResource() }
        }

        await MainActor.run {
            if limitExceeded { showingImageLimitError = true }
            item.setlist?.updatedAt = Date()
            try? modelContext.save()
            isLoadingFiles = false
        }
    }

    /// PDF 파일을 고해상도 이미지로 변환 (원곡 SheetMusicSection 과 동일 로직)
    private func convertPDFToImages(url: URL) -> [Data] {
        guard let document = PDFDocument(url: url) else { return [] }
        var images: [Data] = []
        let scale: CGFloat = 2.0
        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            let pageRect = page.bounds(for: .mediaBox)
            let scaledSize = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)
            let renderer = UIGraphicsImageRenderer(size: scaledSize)
            let image = renderer.image { ctx in
                UIColor.white.setFill()
                ctx.fill(CGRect(origin: .zero, size: scaledSize))
                ctx.cgContext.translateBy(x: 0, y: scaledSize.height)
                ctx.cgContext.scaleBy(x: scale, y: -scale)
                page.draw(with: .mediaBox, to: ctx.cgContext)
            }
            if let jpegData = image.jpegData(compressionQuality: 0.85) {
                images.append(jpegData)
            }
        }
        return images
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
