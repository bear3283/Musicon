//
//  SetlistDetailView.swift
//  Musicon
//
//  V2 — brandSurface 배경, V2 빈 상태, 카드 셸, 햅틱/모션 토큰 통일.
//  내부 컴포넌트(SetlistInfoSection, SetlistSongSimpleCard 등)는 그대로.
//

import SwiftUI
import SwiftData
import CloudKit

struct SetlistDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let setlist: Setlist
    /// 읽기 전용(팀 콘티 표시 등) — 편집/공유/PDF/추가 숨김, 곡 펼침·악보 표시는 유지. 기본 false.
    var isReadOnly: Bool = false

    @State private var androidExportFile: ExportedFile?
    @State private var androidExportError: String?
    @State private var vm = SetlistDetailViewModel()
    @State private var showingChordView = false
    @State private var showShareSuccess = false
    // iPhone 가로: 제목 정보를 네비바(principal)로 올림 (곡 상세와 통일)
    @State private var isLandscape: Bool = {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return false }
        return scene.interfaceOrientation.isLandscape
    }()

    @AppStorage("shareIncludeAnnotations") private var shareIncludeAnnotations: Bool = true
    @AppStorage("shareIncludePins") private var shareIncludePins: Bool = true

    /// 마지막으로 고른 PDF 레이아웃. 메뉴에 체크로 표시된다.
    /// 예전엔 호출부마다 .landscape2Column을 하드코딩해서, 매번 다시 고르는 것처럼 느껴졌다.
    @AppStorage("pdfExportLayout") private var lastPDFLayout: String = PDFLayout.landscape2Column.rawValue

    // iPad: 사이드바 토글로 detail 열 폭이 바뀌면 페이저 내부 GeometryReader가 stale 되어 우측 넘침.
    // onGeometryChange 로 detail 열의 실제 폭을 측정해 페이저에 직접 전달 → 페이지 폭을 이 값으로 강제.
    // (재생성 없이 값만 갱신되므로 스크롤 위치 유지)
    @State private var detailWidth: CGFloat = 0

    var sortedItems: [SetlistItem] {
        (setlist.items ?? []).sorted { $0.order < $1.order }
    }

    var setlistShareTitle: String {
        if let date = setlist.performanceDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "M/d"
            formatter.locale = Locale(identifier: "ko_KR")
            return "\(setlist.title) (\(formatter.string(from: date)))"
        }
        return setlist.title
    }

    var hasSheetMusic: Bool {
        sortedItems.contains { !$0.sheetMusicImages.isEmpty }
    }

    /// 네비바 제목에 올릴 "포함된 곡" — 제목 나열, 없으면 곡수
    private var includedSongsText: String {
        let titles = sortedItems
            .map(\.title)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        if titles.isEmpty {
            return LocalizedString.setlistSongCountShort.localized(sortedItems.count)
        }
        return titles.joined(separator: " · ")
    }

    /// iPhone 가로 네비바 principal — 이름·날짜·포함곡 (각 부분 글씨 다르게)
    @ViewBuilder
    private var landscapeNavTitle: some View {
        VStack(spacing: 1) {
            // 콘티 이름 — 가장 굵고 크게
            Text(setlist.title)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)

            HStack(spacing: 5) {
                // 날짜 — 보조색 caption
                if let date = setlist.performanceDate {
                    Text(date, format: .dateTime.month(.abbreviated).day())
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                    Text("·")
                        .font(.caption2)
                        .foregroundStyle(Color.textTertiary)
                }
                // 포함된 곡 — 가장 옅은 caption2
                Text(includedSongsText)
                    .font(.caption2)
                    .foregroundStyle(Color.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        .frame(maxWidth: 460)
    }

    // MARK: - V2 Empty / Add Components

    var emptyStateView: some View {
        VStack(spacing: Spacing.lg) {
            ZStack {
                StaffLinesPattern(opacity: 0.08)
                    .frame(width: 220)

                Image(systemName: "music.note.list")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(Color.brandAccent)
            }
            .frame(height: 80)

            VStack(spacing: Spacing.sm) {
                Text(LocalizedString.setlistSongsEmpty.localized)
                    .font(.sectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text(LocalizedString.setlistSongsEmptyDescription.localized)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xl)
    }

    var addSongButton: some View {
        Button {
            vm.showingAddSong = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                Text(LocalizedString.setlistSongsAdd.localized)
                    .font(.cardTitle)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(maxWidth: .infinity)
            .background(LinearGradient.accentGlow)
            .clipShape(Capsule())
            .ambientShadow(color: .brandAccent, intensity: 1.0)
        }
        .accessibilityLabel(LocalizedString.setlistSongsAdd.localized)
        .accessibilityHint(LocalizedString.setlistSongsAdd.localized)
        .sensoryFeedback(MusiconHaptic.impact, trigger: vm.showingAddSong)
    }

    var body: some View {
        @Bindable var vm = vm

        // ZStack+ignoresSafeArea 로 감싸면 내용이 '전체 화면 폭'으로 측정돼, 사이드바를 열어 detail 열이
        // 좁아질 때 페이저가 우측으로 넘침. → 내용은 detail 열 폭을 지키고 배경만 전체로 깔리도록 .background 패턴 사용.
        Group {
            if vm.isEditing {
                editingListView
            } else if sortedItems.isEmpty {
                emptyContentView
            } else {
                songPagerView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.brandSurface.ignoresSafeArea())
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            if abs(newWidth - detailWidth) > 0.5 { detailWidth = newWidth }
        }
        .navigationTitle(!vm.isEditing ? setlist.title : "")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Color.brandAccent)
        // iPhone 가로: 탭바 숨겨 카드가 하단까지 꽉 차도록
        .toolbar((!DeviceType.isIPad && isLandscape) ? .hidden : .automatic, for: .tabBar)
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
            isLandscape = scene.interfaceOrientation.isLandscape
        }
        .toolbar {
            // iPhone 가로: 이름·날짜·포함곡을 네비바 제목으로 (곡 상세와 통일)
            if !DeviceType.isIPad && isLandscape && !vm.isEditing && !sortedItems.isEmpty {
                ToolbarItem(placement: .principal) {
                    landscapeNavTitle
                }
            }
            if isReadOnly {
                // 읽기 전용(팀 콘티): 보기 기능만 — 코드 미리보기 + 악보 전체보기
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(MusiconMotion.sheet) { showingChordView.toggle() }
                        } label: {
                            Image(systemName: "pianokeys")
                        }
                        .foregroundStyle(showingChordView ? Color.brandAccent : Color.brandAccent.opacity(0.6))
                        .accessibilityLabel(LocalizedString.chordPreviewTitle.localized)

                        Button { vm.showingSheetMusicView = true } label: {
                            Image(systemName: "music.note.list")
                        }
                        .foregroundStyle(hasSheetMusic ? Color.brandAccent : Color.textTertiary)
                        .disabled(!hasSheetMusic)
                        .accessibilityLabel(LocalizedString.setlistSheetMusicView.localized)
                    }
                }
            } else if vm.isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(MusiconMotion.transition) {
                            vm.isEditing = false
                        }
                    } label: {
                        Text(LocalizedString.actionDone.localized)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.brandAccent)
                    }
                    .accessibilityLabel(LocalizedString.actionDone.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistEditHintEnabled.localized)
                    .sensoryFeedback(MusiconHaptic.selection, trigger: vm.isEditing)
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    if DeviceType.isIPad {
                        HStack(spacing: 12) {
                            Button {
                                withAnimation(MusiconMotion.sheet) {
                                    showingChordView.toggle()
                                }
                            } label: {
                                Image(systemName: "pianokeys")
                                    .symbolEffect(.bounce, value: showingChordView)
                            }
                            .foregroundStyle(showingChordView ? Color.brandAccent : Color.brandAccent.opacity(0.6))
                            .accessibilityLabel(LocalizedString.chordPreviewTitle.localized)
                            .sensoryFeedback(MusiconHaptic.lightImpact, trigger: showingChordView)

                            Button { vm.showingSheetMusicView = true } label: {
                                Image(systemName: "music.note.list")
                            }
                            .foregroundStyle(hasSheetMusic ? Color.brandAccent : Color.textTertiary)
                            .disabled(!hasSheetMusic)
                            .accessibilityLabel(LocalizedString.setlistSheetMusicView.localized)
                            .accessibilityHint(hasSheetMusic ? "" : LocalizedString.a11ySetlistSheetMusicDisabled.localized)
                            .sensoryFeedback(MusiconHaptic.lightImpact, trigger: vm.showingSheetMusicView)

                            pdfMenu

                            Button {
                                Task {
                                    await vm.createOrPresentShare(
                                        setlist: setlist,
                                        sortedItems: sortedItems,
                                        includeAnnotations: shareIncludeAnnotations,
                                        includePins: shareIncludePins,
                                        modelContext: modelContext
                                    )
                                }
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                            }
                            .foregroundStyle(Color.brandAccent)
                            .sensoryFeedback(MusiconHaptic.impact, trigger: vm.showingShareActivity)

                            Button {
                                withAnimation(MusiconMotion.transition) {
                                    vm.isEditing = true
                                }
                            } label: {
                                Image(systemName: "pencil")
                            }
                            .foregroundStyle(Color.brandAccent)
                            .accessibilityLabel(LocalizedString.actionEdit.localized)
                            .sensoryFeedback(MusiconHaptic.selection, trigger: vm.isEditing)
                        }
                    } else {
                        Menu {
                            Button {
                                withAnimation(MusiconMotion.transition) { vm.isEditing = true }
                            } label: {
                                Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
                            }

                            Button {
                                withAnimation(MusiconMotion.sheet) { showingChordView.toggle() }
                            } label: {
                                Label(LocalizedString.chordPreviewTitle.localized, systemImage: "pianokeys")
                            }

                            Button {
                                vm.showingSheetMusicView = true
                            } label: {
                                Label(LocalizedString.setlistSheetMusicView.localized, systemImage: "music.note.list")
                            }
                            .disabled(!hasSheetMusic)

                            Menu {
                                pdfLayoutButtons
                            } label: {
                                Label(LocalizedString.actionExportPDF.localized, systemImage: "doc")
                            }

                            Button {
                                Task {
                                    await vm.createOrPresentShare(
                                        setlist: setlist,
                                        sortedItems: sortedItems,
                                        includeAnnotations: shareIncludeAnnotations,
                                        includePins: shareIncludePins,
                                        modelContext: modelContext
                                    )
                                }
                            } label: {
                                Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(Color.brandAccent)
                        }
                        .sensoryFeedback(MusiconHaptic.lightImpact, trigger: vm.showingSheetMusicView)
                    }
                }
            }
        }
        .alert(LocalizedString.setlistDuplicateAlertTitle.localized, isPresented: $vm.showingDuplicateSuccess) {
            Button(LocalizedString.setlistDuplicateAlertConfirm.localized, role: .cancel) {}
        } message: {
            if let title = vm.duplicatedSetlistTitle {
                Text(LocalizedString.setlistDuplicateSuccessMessage.localized(title))
            }
        }
        .sheet(isPresented: $vm.showingAddSong) {
            AddSongToSetlistView(setlist: setlist)
        }
        .musiconFileExportPresenter(file: $androidExportFile, error: $androidExportError)
        // 공연 시트(전체 악보)를 아래에서 올라오는 창으로 통일 (악보 단일 뷰어와 동일한 표시 방식)
        // fullScreenCover 안에서는 자체 NavigationStack 이 있어야 툴바·완료 버튼이 표시됨
        .fullScreenCover(isPresented: $vm.showingSheetMusicView) {
            NavigationStack {
                SetlistSheetMusicView(setlist: setlist)
            }
        }
        .sheet(isPresented: $vm.showingShareSheet) {
            if let pdfURL = vm.pdfURL {
                ShareSheet(items: [pdfURL])
            }
        }
        .alert(LocalizedString.alertPDFExportErrorTitle.localized, isPresented: $vm.showingExportError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertPDFExportErrorMessage.localized)
        }
        .sheet(isPresented: $vm.showingShareActivity) {
            if let shareURL = vm.shareURLToPresent {
                ShareActivityView(
                    url: shareURL,
                    title: setlistShareTitle,
                    subtitle: LocalizedString.setlistShareFromApp.localized,
                    previewImage: vm.shareCardImage,
                    detailImage: vm.shareDetailImage,
                    youtubeLinks: sortedItems.compactMap { $0.youtubeLink }
                        .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                    onComplete: { completed in
                        vm.showingShareActivity = false
                        vm.shareURLToPresent = nil
                        vm.shareCardImage = nil
                        vm.shareDetailImage = nil
                        if completed { showShareSuccess = true }
                    }
                )
            }
        }
        .alert(LocalizedString.setlistShareSuccessTitle.localized, isPresented: $showShareSuccess) {
            Button(LocalizedString.actionConfirm.localized) { dismiss() }
        } message: {
            Text(LocalizedString.setlistShareSuccessMessage.localized)
        }
        .overlay {
            if showingChordView {
                FloatingChordPreviewView(
                    isPresented: $showingChordView,
                    initialRoot: sortedItems.first?.key.flatMap { $0.isEmpty ? nil : $0 } ?? "C"
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $vm.showDuplicateOptionsSheet) {
            DuplicateOptionsSheet(
                includePins: $vm.duplicateIncludePins,
                includeAnnotations: $vm.duplicateIncludeAnnotations
            ) {
                vm.duplicateSetlist(
                    setlist,
                    sortedItems: sortedItems,
                    includePins: vm.duplicateIncludePins,
                    includeAnnotations: vm.duplicateIncludeAnnotations,
                    modelContext: modelContext
                )
            }
        }
        .alert(LocalizedString.setlistShareErrorTitle.localized, isPresented: .constant(vm.sharingError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                vm.sharingError = nil
            }
        } message: {
            if let error = vm.sharingError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(error.localizedDescription)
                    if let recoverySuggestion = (error as? CloudKitSharingService.SharingError)?.recoverySuggestion {
                        Text(recoverySuggestion).font(.caption)
                    }
                }
            }
        }
        .overlay {
            if vm.isExportingPDF || vm.isCreatingShare {
                ZStack {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(1.8)
                        .tint(.brandAccent)
                }
                .transition(.opacity)
            }
        }
        .animation(MusiconMotion.info, value: vm.isExportingPDF)
        .animation(MusiconMotion.info, value: vm.isCreatingShare)
        .environment(\.editMode, vm.isEditing ? .constant(.active) : .constant(.inactive))
    }

    // MARK: - Sub Views

    /// PDF 레이아웃 선택 버튼. 두 메뉴(툴바·컨텍스트)가 공유한다.
    @ViewBuilder
    private var pdfLayoutButtons: some View {
        ForEach(PDFLayout.allCases, id: \.self) { layout in
            Button {
                lastPDFLayout = layout.rawValue
                vm.exportToPDF(setlist: setlist, layout: layout, modelContext: modelContext)
            } label: {
                Label(
                    layout.displayName,
                    systemImage: lastPDFLayout == layout.rawValue ? "checkmark" : layout.icon
                )
            }
        }
        // 안드로이드 콘티곰이 가져올 수 있는 데이터 파일(곡 정보·구조·악보 포함)
        Section(LocalizedString.exportAndroidSection.localized) {
            Button {
                do { androidExportFile = ExportedFile(url: try MusiconFileExporter.exportSetlist(setlist)) }
                catch { androidExportError = error.localizedDescription }
            } label: {
                Label(LocalizedString.exportAndroidFile.localized, systemImage: "arrow.up.doc")
            }
        }
    }

    private var pdfMenu: some View {
        Menu {
            pdfLayoutButtons
        } label: {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "doc").font(.body)
                Text("PDF")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 2)
                    .padding(.vertical, 1)
                    .background(Color.brandAccent, in: RoundedRectangle(cornerRadius: 2))
                    .offset(x: 4, y: 3)
            }
        }
        .foregroundStyle(Color.brandAccent)
        .accessibilityLabel(LocalizedString.actionExportPDF.localized)
    }

    /// 편집 모드: List 카드화 — onMove 호환성 위해 listRowBackground 만 변경
    private var editingListView: some View {
        @Bindable var vm = vm
        return List {
            SetlistInfoSection(setlist: setlist, isEditing: $vm.isEditing)
                .listRowInsets(EdgeInsets(top: Spacing.lg, leading: Spacing.md, bottom: 0, trailing: Spacing.md))
                .listRowBackground(
                    RoundedRectangle(cornerRadius: CornerRadius.large)
                        .fill(Color.surfaceCard)
                        .ambientShadow(intensity: 0.7)
                        .padding(.vertical, 1)
                )
                .listRowSeparator(.hidden)

            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                SetlistSongSimpleCard(
                    index: index + 1,
                    item: item,
                    onDelete: { vm.deleteItem(item, sortedItems: sortedItems, setlist: setlist, modelContext: modelContext) }
                )
                .listRowInsets(EdgeInsets(top: 0, leading: Spacing.md, bottom: 0, trailing: Spacing.md))
                .listRowBackground(
                    RoundedRectangle(cornerRadius: CornerRadius.medium)
                        .fill(Color.surfaceCard)
                        .ambientShadow(intensity: 0.6)
                        .padding(.vertical, 1)
                )
                .listRowSeparator(.hidden)
            }
            .onMove { from, to in
                vm.moveItem(from: from, to: to, sortedItems: sortedItems, setlist: setlist, modelContext: modelContext)
            }

            addSongButton
                .listRowInsets(EdgeInsets(top: Spacing.sm, leading: Spacing.md, bottom: Spacing.sm, trailing: Spacing.md))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    /// 곡 없을 때 — V2 카드 + 빈 상태
    private var emptyContentView: some View {
        @Bindable var vm = vm
        return ScrollView {
            VStack(spacing: Spacing.md) {
                v2Card {
                    SetlistInfoSection(setlist: setlist, isEditing: $vm.isEditing)
                }

                v2Card {
                    VStack(spacing: Spacing.lg) {
                        emptyStateView
                        addSongButton
                    }
                }
            }
            .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.md)
        }
    }

    private var songPagerView: some View {
        @Bindable var vm = vm
        return SetlistSongPagerView(
            setlist: setlist,
            sortedItems: sortedItems,
            isEditing: $vm.isEditing,
            containerWidth: detailWidth,
            onDeleteItem: { vm.deleteItem($0, sortedItems: sortedItems, setlist: setlist, modelContext: modelContext) }
        )
    }

    /// V2 섹션 카드 컨테이너
    @ViewBuilder
    private func v2Card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
            .ambientShadow(intensity: 0.7)
    }
}

// MARK: - Duplicate Options Sheet (V2)

struct DuplicateOptionsSheet: View {
    @Binding var includePins: Bool
    @Binding var includeAnnotations: Bool
    // 곡/콘티 양쪽에서 재사용 — 기본값은 콘티 문구
    var navigationTitle: String = LocalizedString.setlistDuplicate.localized
    var footerText: String = LocalizedString.setlistDuplicateFooter.localized
    let onDuplicate: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $includePins) {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(LocalizedString.setlistDuplicateSectionPins.localized)
                                    .font(.cardTitle)
                                    .foregroundStyle(Color.textPrimary)
                                Text(LocalizedString.setlistDuplicateSectionPinsDesc.localized)
                                    .font(.cardCaption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        } icon: {
                            Image(systemName: "mappin")
                                .foregroundStyle(Color.brandAccent)
                        }
                    }
                    .tint(Color.brandAccent)

                    Toggle(isOn: $includeAnnotations) {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(LocalizedString.setlistDuplicateAnnotations.localized)
                                    .font(.cardTitle)
                                    .foregroundStyle(Color.textPrimary)
                                Text(LocalizedString.setlistDuplicateAnnotationsDesc.localized)
                                    .font(.cardCaption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        } icon: {
                            Image(systemName: "pencil.tip")
                                .foregroundStyle(Color.brandAccent)
                        }
                    }
                    .tint(Color.brandAccent)
                } header: {
                    Text(LocalizedString.setlistDuplicateHeader.localized)
                        .font(.labelLarge)
                } footer: {
                    Text(footerText)
                        .font(.cardCaption)
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                        .foregroundStyle(Color.brandAccent)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.setlistDuplicateAction.localized) {
                        onDuplicate()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.brandAccent)
                }
            }
        }
        .presentationDetents([.medium])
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
