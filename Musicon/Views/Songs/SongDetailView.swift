//
//  SongDetailView.swift
//  Musicon
//
//  V2 — 카드 기반 섹션 + brandSurface 배경 + 햅틱/모션 토큰 통일.
//  섹션 내부는 그대로 두고 컨테이너만 V2 트리트먼트.
//

import SwiftUI
import SwiftData
import CloudKit

struct SongDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let song: Song
    /// 읽기 전용(팀 곡 표시 등) — 편집/공유/복제 액션 숨김. 기본 false(개인 화면 영향 없음).
    var isReadOnly: Bool = false
    /// 팀 모드 — readOnly여도 곡 정보(SongInfoSection)는 인라인 편집 허용. 태그/폴더 숨김.
    var infoEditableInReadOnly: Bool = false
    /// 팀 모드 정보 저장 콜백(임시 Song → TeamSong 역반영용).
    var onInfoSaved: (() -> Void)? = nil
    /// 팀 모드 — readOnly여도 곡 구조(SongStructureSection) 편집 허용. 반영은 상위 뷰에서 처리.
    var structureEditableInReadOnly: Bool = false

    @State private var androidExportFile: ExportedFile?
    @State private var androidExportError: String?
    @State private var isEditingInfo = false
    @State private var isEditingStructure = false
    // 섹션 추가·편집 시트는 GeometryReader 바깥(루트)에서 표시 — 키보드로 인한 시트 닫힘 방지
    @State private var showingAddSection = false
    @State private var editingSection: SongSection?
    @State private var showingShareActivity = false
    @State private var shareURLToPresent: URL?
    @State private var isCreatingShare = false
    @State private var sharingError: Error?
    @State private var showChordPreview = false
    @State private var songShareImage: UIImage?
    @State private var songShareDetailImage: UIImage?
    @State private var showShareSuccess = false
    // 곡 복제
    @State private var showingDuplicateOptions = false
    @State private var duplicateIncludePins = true
    @State private var duplicateIncludeAnnotations = true
    @State private var duplicatedSongTitle: String?
    @State private var showingDuplicateSuccess = false

    var body: some View {
        // ZStack+ignoresSafeArea 로 감싸면 내용(GeometryReader)이 '전체 화면 폭'으로 측정돼,
        // 사이드바를 열어 detail 열이 좁아질 때 landscape 2열이 우측으로 넘침. (SetlistDetailView 와 동일 이슈)
        // → 내용은 detail 열 폭을 지키고 배경만 전체로 깔리도록 .background 패턴 사용.
        GeometryReader { outerGeometry in
            let isLandscape = outerGeometry.size.width > outerGeometry.size.height
            if isLandscape {
                // 가로(iPad·iPhone): 콘티 상세처럼 2열 [정보+구조] | 악보
                landscapeLayout(
                    screenWidth: outerGeometry.size.width,
                    screenHeight: outerGeometry.size.height,
                    isIPad: DeviceType.isIPad
                )
            } else {
                ScrollView {
                    detailLayout(screenHeight: outerGeometry.size.height, isIPad: DeviceType.isIPad)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.brandSurface.ignoresSafeArea())
        .overlay(alignment: .center) {
            if showChordPreview {
                FloatingChordPreviewView(
                    isPresented: $showChordPreview,
                    initialRoot: song.key ?? "C"
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(.inline)
        .tint(.brandAccent)
        .toolbar {
            // 읽기 전용(팀 곡)에선 SongDetailView 자체 액션 toolbar를 만들지 않음
            // → 팀 곡 화면이 자신의 편집/공유 메뉴를 충돌 없이 표시
            if !isReadOnly {
            ToolbarItem(placement: .topBarTrailing) {
                if DeviceType.isIPad {
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(MusiconMotion.sheet) {
                                showChordPreview.toggle()
                            }
                        } label: {
                            Image(systemName: "pianokeys")
                                .symbolEffect(.bounce, value: showChordPreview)
                        }
                        .foregroundStyle(showChordPreview ? Color.brandAccent : Color.brandAccent.opacity(0.6))
                        .accessibilityLabel(LocalizedString.chordPreviewTitle.localized)
                        .sensoryFeedback(MusiconHaptic.lightImpact, trigger: showChordPreview)

                        Button {
                            showingDuplicateOptions = true
                        } label: {
                            Label(LocalizedString.songDuplicateAction.localized, systemImage: "doc.on.doc")
                                .labelStyle(.iconOnly)
                        }
                        .foregroundStyle(Color.brandAccent)
                        .accessibilityLabel(LocalizedString.songDuplicateAction.localized)
                        .sensoryFeedback(MusiconHaptic.lightImpact, trigger: showingDuplicateOptions)

                        Button {
                            Task { await createOrPresentShare() }
                        } label: {
                            if isCreatingShare {
                                ProgressView()
                                    .scaleEffect(0.8)
                            } else {
                                Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                                    .labelStyle(.iconOnly)
                            }
                        }
                        .disabled(isCreatingShare)
                        .foregroundStyle(Color.brandAccent)
                        .accessibilityLabel(LocalizedString.a11ySongShareCloudKit.localized)
                        .accessibilityHint(LocalizedString.a11ySongShareCloudKitHint.localized)
                        .sensoryFeedback(MusiconHaptic.impact, trigger: showingShareActivity)

                        androidExportButton
                            .labelStyle(.iconOnly)
                            .foregroundStyle(Color.brandAccent)
                            .accessibilityLabel(LocalizedString.exportAndroidFile.localized)
                    }
                } else {
                    Menu {
                        Button {
                            withAnimation(MusiconMotion.sheet) { showChordPreview.toggle() }
                        } label: {
                            Label(LocalizedString.chordPreviewTitle.localized, systemImage: "pianokeys")
                        }

                        Button {
                            showingDuplicateOptions = true
                        } label: {
                            Label(LocalizedString.songDuplicateAction.localized, systemImage: "doc.on.doc")
                        }

                        Button {
                            Task { await createOrPresentShare() }
                        } label: {
                            Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                        }
                        .disabled(isCreatingShare)

                        androidExportButton
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(Color.brandAccent)
                    }
                }
            }
            }  // if !isReadOnly
        }
        .musiconFileExportPresenter(file: $androidExportFile, error: $androidExportError)
        .sheet(isPresented: $showingDuplicateOptions) {
            DuplicateOptionsSheet(
                includePins: $duplicateIncludePins,
                includeAnnotations: $duplicateIncludeAnnotations,
                navigationTitle: LocalizedString.songDuplicateTitle.localized,
                footerText: LocalizedString.songDuplicateFooter.localized
            ) {
                if let title = SongDuplicationService.duplicate(
                    song,
                    includePins: duplicateIncludePins,
                    includeAnnotations: duplicateIncludeAnnotations,
                    modelContext: modelContext
                ) {
                    duplicatedSongTitle = title
                    showingDuplicateSuccess = true
                }
            }
        }
        .alert(LocalizedString.songDuplicateAlertTitle.localized, isPresented: $showingDuplicateSuccess) {
            Button(LocalizedString.songDuplicateAlertConfirm.localized, role: .cancel) {}
        } message: {
            if let title = duplicatedSongTitle {
                Text(LocalizedString.songDuplicateSuccessMessage.localized(title))
            }
        }
        // 섹션 추가·편집 시트 — GeometryReader 바깥(루트)에서 표시해야 키보드가 떠도 시트가 닫히지 않는다
        .sheet(isPresented: $showingAddSection) {
            AddSectionView(song: song, initialType: .custom)
        }
        .sheet(item: $editingSection) { section in
            EditSectionLabelView(section: section)
        }
        .sheet(isPresented: $showingShareActivity) {
            if let shareURL = shareURLToPresent {
                ShareActivityView(
                    url: shareURL,
                    title: song.title,
                    subtitle: LocalizedString.setlistSharedFrom.localized,
                    previewImage: songShareImage,
                    detailImage: songShareDetailImage,
                    youtubeLinks: (song.youtubeLink.map { [$0] }) ?? [],
                    onComplete: { completed in
                        showingShareActivity = false
                        shareURLToPresent = nil
                        if completed { showShareSuccess = true }
                    }
                )
            }
        }
        .alert(LocalizedString.setlistShareError.localized, isPresented: .constant(sharingError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                sharingError = nil
            }
        } message: {
            if let error = sharingError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(error.localizedDescription)
                    if let recoverySuggestion = (error as? CloudKitSharingService.SharingError)?.recoverySuggestion {
                        Text(recoverySuggestion)
                            .font(.caption)
                    }
                }
            }
        }
        .alert(LocalizedString.setlistShareSuccessTitle.localized, isPresented: $showShareSuccess) {
            Button(LocalizedString.actionConfirm.localized) { dismiss() }
        } message: {
            Text(LocalizedString.songShareSuccessMessage.localized)
        }
    }

    // MARK: - Sharing

    @MainActor
    /// 안드로이드 콘티곰용 데이터 파일(.musicon) 내보내기
    private var androidExportButton: some View {
        Button {
            do { androidExportFile = ExportedFile(url: try MusiconFileExporter.exportSong(song)) }
            catch { androidExportError = error.localizedDescription }
        } label: {
            Label(LocalizedString.exportAndroidFile.localized, systemImage: "arrow.up.doc")
        }
    }

    private func createOrPresentShare() async {
        isCreatingShare = true
        defer { isCreatingShare = false }

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSongToPublic(song: song, modelContext: modelContext)
            // 공유 카드 이미지 생성 (콘티와 동일 방식 — 미리보기 + 악보 포함 상세)
            let images = SongShareImages.make(for: song, modelContext: modelContext)
            songShareImage = images.preview
            songShareDetailImage = images.detail
            shareURLToPresent = shareURL
            showingShareActivity = true
        } catch {
            sharingError = error
        }
    }

    // MARK: - Layout (V2 카드 섹션)

    @ViewBuilder
    private func detailLayout(screenHeight: CGFloat, isIPad: Bool) -> some View {
        let outerPadding: CGFloat = isIPad ? Spacing.xxl : Spacing.md
        // 좌우는 iPad에서 최대폭으로 — 상하 여백은 유지하되 좌우만 md로 줄여 섹션 카드 폭을 넓힌다
        let horizontalPadding: CGFloat = isIPad ? Spacing.md : outerPadding
        // 세로: 악보를 이미지 비율(자연 크기)대로 크게 — 상한을 넉넉히 (콘티 세로 악보처럼)
        let sheetHeight: CGFloat = isIPad ? 1200 : 900

        VStack(alignment: .leading, spacing: DeviceType.isIPad ? Spacing.sm : Spacing.md) {
            v2Card {
                SongInfoSection(song: song, isEditing: $isEditingInfo, isReadOnly: isReadOnly,
                                teamMode: infoEditableInReadOnly, onSaved: onInfoSaved)
            }

            v2Card {
                SongStructureSection(
                    song: song,
                    isEditing: $isEditingStructure,
                    showingAddSection: $showingAddSection,
                    editingSection: $editingSection,
                    isReadOnly: isReadOnly,
                    teamMode: structureEditableInReadOnly
                )
            }

            v2Card {
                SheetMusicSection(song: song, availableHeight: sheetHeight, isReadOnly: isReadOnly)
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, outerPadding)
    }

    /// 가로 레이아웃 — 콘티 상세처럼 왼쪽 [정보+구조](내부 스크롤) | 오른쪽 악보
    @ViewBuilder
    private func landscapeLayout(screenWidth: CGFloat, screenHeight: CGFloat, isIPad: Bool) -> some View {
        let outerPadding: CGFloat = isIPad ? Spacing.xxl : Spacing.md
        // 좌우는 iPad에서 최대폭으로 — 좌우만 md로 줄여 두 열을 넓힌다
        let horizontalPadding: CGFloat = isIPad ? Spacing.md : outerPadding
        // 상하도 iPad에서 md로 줄여 악보 카드가 하단까지 차게 (xxl이면 카드 아래 큰 여백이 남음)
        let verticalPadding: CGFloat = isIPad ? Spacing.md : outerPadding
        // 악보 강조: iPad 는 악보 열을 64% 로 넓혀 세로형 악보가 박스 높이를 꽉 채우도록(가로에서 크게 보이게)
        let rightWidth = (screenWidth - horizontalPadding * 2 - Spacing.md) * (isIPad ? 0.64 : 0.52)
        // 세로 패딩을 뺀 가용 높이 전체 — 악보 카드가 열 아래까지 꽉 차도록(정의된 높이라야 내부 GeometryReader까지 전달됨)
        let sheetHeight = screenHeight - verticalPadding * 2

        HStack(alignment: .top, spacing: Spacing.md) {
            // 왼쪽 열: 정보 + 구조 (편집 시 아래로 스크롤, 악보 침범 안 함)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: DeviceType.isIPad ? Spacing.sm : Spacing.md) {
                    v2Card {
                        SongInfoSection(song: song, isEditing: $isEditingInfo, isReadOnly: isReadOnly,
                                        teamMode: infoEditableInReadOnly, onSaved: onInfoSaved)
                    }
                    v2Card {
                        SongStructureSection(
                            song: song,
                            isEditing: $isEditingStructure,
                            showingAddSection: $showingAddSection,
                            editingSection: $editingSection,
                            isReadOnly: isReadOnly
                        )
                    }
                    // 구조 하단 메모 카드 — 가로에선 악보 열의 SheetMusicSection 메모가 숨겨지므로 여기서 편집.
                    // (읽기 전용 팀 곡에선 기존 동작대로 메모 편집 숨김)
                    if !isReadOnly {
                        v2Card {
                            SongNotesSection(song: song)
                        }
                    }
                }
                .padding(.bottom, Spacing.md)
            }
            .frame(maxWidth: .infinity)
            .scrollDismissesKeyboard(.interactively)

            // 오른쪽 열: 악보 (콘티 가로처럼 악보만 크게 — 추가/메모 숨김).
            // v2Card 대신 인라인: .frame(height:)를 .background 보다 먼저 적용해야 흰 카드 배경이 열 아래까지 꽉 참
            SheetMusicSection(song: song, availableHeight: sheetHeight, landscapeFill: true, isReadOnly: isReadOnly)
                .padding(DeviceType.isIPad ? Spacing.lg : Spacing.md)
                .frame(width: rightWidth, height: sheetHeight, alignment: .top)
                .background(Color.surfaceCard)
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
                .ambientShadow(intensity: 0.5)
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    /// V2 섹션 카드 컨테이너 — 흰 배경 + ambient shadow
    @ViewBuilder
    private func v2Card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            // 콘티 sectionCard 와 동일: iPad 는 넉넉한 패딩(lg), 그림자 0.5
            .padding(DeviceType.isIPad ? Spacing.lg : Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
            .ambientShadow(intensity: 0.5)
    }
}

#Preview {
    NavigationStack {
        SongDetailView(song: Song(
            title: "Amazing Grace",
            tempo: 120,
            key: "C",
            timeSignature: "4/4"
        ))
    }
    .modelContainer(for: Song.self, inMemory: true)
}
