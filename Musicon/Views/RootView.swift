//
//  RootView.swift
//  Musicon
//
//  V2 — iOS 26 기본 TabView (자동 Liquid Glass) + V2 정체성 (tint, 햅틱)
//  iPad Sidebar 는 V2 캡슐 selection 패턴 적용
//

import SwiftUI
import SwiftData

extension Notification.Name {
    /// 공유 가져오기 완료 후 해당 목록 탭으로 이동 (userInfo["songs"]: Bool)
    static let musiconNavigateToList = Notification.Name("musiconNavigateToList")
}

enum SidebarTab: Hashable {
    case songs
    case setlists
    case team
    case settings
}

enum MainTab: Int, CaseIterable {
    case songs = 0
    case setlists = 1
    case team = 2
    case settings = 3

    var title: String {
        switch self {
        case .songs: return LocalizedString.tabSongs.localized
        case .setlists: return LocalizedString.tabSetlists.localized
        case .team: return LocalizedString.teamTabTitle.localized  // 현지화 키는 P7(다국어 단계)에서 LocalizedString으로 전환
        case .settings: return LocalizedString.tabSettings.localized
        }
    }

    var icon: String {
        switch self {
        case .songs: return "music.note"
        case .setlists: return "music.note.list"
        case .team: return "person.3"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var selectedTab: SidebarTab? = .songs
    @State private var navigationPath = NavigationPath()
    @State private var currentTab: MainTab = .songs
    @State private var themeManager = ThemeManager.shared

    // 팀 초대 수락 피드백(S5)
    @State private var acceptedTeamName: String?
    @State private var shareFailedMessage: String?

    #if DEBUG
    /// `-TeamSchemaSeed` 실행 인자로 시딩 화면을 바로 띄운다.
    /// 탭 이동 없이 한 줄로 실행할 수 있어야 스키마 배포가 반복 가능한 작업이 된다:
    /// `xcrun simctl launch <udid> com.bear3745.Musicon -TeamSchemaSeed`
    @State private var showingSchemaSeed = ProcessInfo.processInfo.arguments.contains("-TeamSchemaSeed")
        || ProcessInfo.processInfo.arguments.contains("-TeamSchemaSeedRun")

    /// `-AnnotationProbeRun` / `-AnnotationProbeClean` — 개인 데이터의 필기 CKAsset 필드 프로브.
    /// 자세한 배경은 AnnotationAssetProbe 참조.
    @State private var probeResult: String?
    #endif

    var body: some View {
        Group {
            if DeviceType.isIPad {
                iPadLayout()
            } else {
                iPhoneLayout()
            }
        }
        .id(themeManager.current)
        .preferredColorScheme(themeManager.current.isDark ? .dark : .light)
        .fullScreenCover(isPresented: .init(
            get: { !hasCompletedOnboarding },
            set: { if !$0 { hasCompletedOnboarding = true } }
        )) {
            OnboardingView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .musiconNavigateToList)) { note in
            guard let toSongs = note.userInfo?["songs"] as? Bool else { return }
            currentTab = toSongs ? .songs : .setlists
            selectedTab = toSongs ? .songs : .setlists
        }
        // 팀 초대 수락 결과 알럿(S5) — 찬양팀 탭으로 이동 유도
        .onReceive(NotificationCenter.default.publisher(for: .musiconTeamShareAccepted)) { note in
            acceptedTeamName = (note.userInfo?["teamName"] as? String) ?? LocalizedString.teamTabTitle.localized
        }
        .onReceive(NotificationCenter.default.publisher(for: .musiconTeamShareFailed)) { note in
            shareFailedMessage = (note.userInfo?["error"] as? String) ?? LocalizedString.teamJoinFailFallback.localized
        }
        .alert(LocalizedString.teamJoinSuccessTitle.localized, isPresented: Binding(
            get: { acceptedTeamName != nil }, set: { if !$0 { acceptedTeamName = nil } }
        )) {
            Button(LocalizedString.teamJoinViewAction.localized) {
                currentTab = .team
                selectedTab = .team
                acceptedTeamName = nil
            }
            Button(LocalizedString.actionConfirm.localized, role: .cancel) { acceptedTeamName = nil }
        } message: {
            Text(LocalizedString.teamJoinSuccessMessage.localized(acceptedTeamName ?? ""))
        }
        .alert(LocalizedString.teamJoinFailTitle.localized, isPresented: Binding(
            get: { shareFailedMessage != nil }, set: { if !$0 { shareFailedMessage = nil } }
        )) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) { shareFailedMessage = nil }
        } message: {
            Text(shareFailedMessage ?? "")
        }
        #if DEBUG
        .sheet(isPresented: $showingSchemaSeed) {
            TeamSchemaSeedView()
        }
        .task {
            let args = ProcessInfo.processInfo.arguments
            let ctx = MusiconApp.sharedModelContainer.mainContext
            do {
                // 시뮬레이터 UI 검증용(텍스트 입력 없이) — 내가 팀장인 팀 + 공유받아 팀원인 팀을 만든다.
                // -UITestMode와 함께 쓰면 팀 저장소가 메모리 전용이라 실제 데이터에 영향 없음.
                if args.contains("-UITestTeamSeed") {
                    let teamCtx = TeamDataStore.container.mainContext
                    if ((try? teamCtx.fetch(FetchDescriptor<WorshipTeam>())) ?? []).isEmpty {
                        let mine = try TeamService(context: teamCtx).createTeam(name: "Sunday Team")
                        let song = TeamSong(teamID: mine.id, title: "Amazing Grace", key: "G")
                        teamCtx.insert(song)
                        let shared = WorshipTeam(name: "Youth Band", ownerUserID: "owner-x")
                        shared.sharedZoneOwnerName = "owner-x"
                        teamCtx.insert(shared)
                        teamCtx.insert(TeamMembership(teamID: shared.id, userID: "owner-x", displayName: "Leader Kim", role: .leader))
                        teamCtx.insert(TeamMembership(teamID: shared.id, userID: TeamCurrentUser.id, displayName: "Me", role: .member))
                        try teamCtx.save()
                    }
                }
                // -UITestOpenTeam N : 찬양팀 탭을 열고 N번째 팀(이름순) 상세로 바로 이동
                if let i = args.firstIndex(of: "-UITestOpenTeam"), i + 1 < args.count, let n = Int(args[i + 1]) {
                    currentTab = .team
                    selectedTab = .team
                    let teams = ((try? TeamDataStore.container.mainContext.fetch(FetchDescriptor<WorshipTeam>(sortBy: [SortDescriptor(\.name)]))) ?? [])
                    if teams.indices.contains(n) {
                        try? await Task.sleep(for: .milliseconds(400))
                        navigationPath.append(teams[n])
                    }
                }
                // -UITestImportMusicon <path> : .musicon 가져오기 경로 검증(-UITestMode와 함께 → 메모리 전용 저장소)
                if let i = args.firstIndex(of: "-UITestImportMusicon"), i + 1 < args.count {
                    let s = try MusiconFileImporter.importFile(at: URL(fileURLWithPath: args[i + 1]), into: ctx)
                    print("[MusiconImport] songs=\(s.songTitles) setlists=\(s.setlistTitles)")
                    for song in try ctx.fetch(FetchDescriptor<Song>()) {
                        let secs = (song.sections ?? []).sorted { $0.order < $1.order }
                            .map { "\($0.type?.rawValue ?? "?")\($0.customLabel ?? "")\($0.customName.map { "(\($0))" } ?? "")" }
                        print("[MusiconImport] song \(song.title) key=\(song.key ?? "-") bpm=\(song.tempo ?? 0) images=\(song.sheetMusicImages.count) sections=\(secs)")
                    }
                    for sl in try ctx.fetch(FetchDescriptor<Setlist>()) {
                        for item in (sl.items ?? []) {
                            print("[MusiconImport] setlist \(sl.title) fav=\(sl.isFavorite) date=\(sl.performanceDate.map { "\($0)" } ?? "-") item=\(item.title) linked=\(item.originalSong?.title ?? "nil") images=\(item.sheetMusicImages.count) sections=\((item.sections ?? []).count)")
                        }
                    }
                }
                if args.contains("-AnnotationProbeClean") {
                    let n = try AnnotationAssetProbe.deleteExisting(context: ctx)
                    print("[AnnotationProbe] 정리 완료: \(n)개 삭제")
                } else if args.contains("-AnnotationProbeRun") {
                    probeResult = try AnnotationAssetProbe.run(context: ctx)
                }
            } catch {
                print("[AnnotationProbe] ❌ 실패: \(error)")
            }
        }
        #endif
    }

    @ViewBuilder
    private func iPhoneLayout() -> some View {
        TabView(selection: $currentTab) {
            SongListView()
                .tag(MainTab.songs)
                .tabItem {
                    Label(MainTab.songs.title, systemImage: MainTab.songs.icon)
                }

            SetlistListView()
                .tag(MainTab.setlists)
                .tabItem {
                    Label(MainTab.setlists.title, systemImage: MainTab.setlists.icon)
                }

            TeamListView()
                .modelContainer(TeamDataStore.container)  // 저장소 B 주입
                .tag(MainTab.team)
                .tabItem {
                    Label(MainTab.team.title, systemImage: MainTab.team.icon)
                }

            SettingsView()
                .tag(MainTab.settings)
                .tabItem {
                    Label(MainTab.settings.title, systemImage: MainTab.settings.icon)
                }
        }
        .tint(Color.brandAccent)
        // iOS 26+: TabView 가 자동으로 Liquid Glass 적용됨.
        // 탭 전환 시 햅틱으로 "센서블함" 추가
        .sensoryFeedback(MusiconHaptic.selection, trigger: currentTab)
    }

    @ViewBuilder
    private func iPadLayout() -> some View {
        NavigationSplitView {
            SidebarView(selectedTab: $selectedTab)
                // 사이드바 폭 축소 (기본 ~320 → 본문 영역 확대)
                .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 300)
        } detail: {
            NavigationStack(path: $navigationPath) {
                if let selectedTab = selectedTab {
                    switch selectedTab {
                    case .songs:
                        SongListContentView()
                    case .setlists:
                        SetlistListContentView()
                    case .team:
                        // iPad: detail의 NavigationStack 재사용 → 중첩 방지
                        TeamListView(embedInNavigationStack: false)
                            .modelContainer(TeamDataStore.container)
                    case .settings:
                        SettingsContentView()
                    }
                } else {
                    ContentPlaceholderView()
                }
            }
            .onChange(of: selectedTab) { oldValue, newValue in
                navigationPath = NavigationPath()
            }
        }
        // 사이드바를 detail 위에 겹치지 않고 나란히 배치 → 상세 콘텐츠가 사이드바 밑으로 들어가지 않음
        .navigationSplitViewStyle(.balanced)
    }
}

// MARK: - iPad Sidebar (V2)

struct SidebarView: View {
    @Binding var selectedTab: SidebarTab?

    private struct SidebarItem: Identifiable {
        let id: SidebarTab
        let title: String
        let icon: String
    }

    private var items: [SidebarItem] {
        [
            SidebarItem(id: .songs,    title: LocalizedString.tabSongs.localized,    icon: "music.note"),
            SidebarItem(id: .setlists, title: LocalizedString.tabSetlists.localized, icon: "music.note.list"),
            SidebarItem(id: .team,     title: LocalizedString.teamTabTitle.localized,                              icon: "person.3.fill"),
            SidebarItem(id: .settings, title: LocalizedString.tabSettings.localized, icon: "gearshape"),
        ]
    }

    var body: some View {
        List {
            Section {
                ForEach(items) { item in
                    Button {
                        withAnimation(MusiconMotion.snap) {
                            selectedTab = item.id
                        }
                    } label: {
                        sidebarRow(item: item)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 2, leading: Spacing.sm, bottom: 2, trailing: Spacing.sm))
                }
            } header: {
                Text(LocalizedString.navLibrary.localized)
                    .font(.labelLarge)
                    .foregroundStyle(Color.textSecondary)
                    .textCase(nil)
                    .padding(.leading, Spacing.sm)
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .background(Color.brandSurface)
        .navigationTitle("Musicon")
        .tint(.brandAccent)
        .sensoryFeedback(MusiconHaptic.selection, trigger: selectedTab)
    }

    @ViewBuilder
    private func sidebarRow(item: SidebarItem) -> some View {
        let isActive = selectedTab == item.id

        HStack(spacing: Spacing.md) {
            Image(systemName: item.icon)
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 24)
                .foregroundStyle(isActive ? Color.brandAccent : Color.textSecondary)

            Text(item.title)
                .font(.cardTitle)
                .foregroundStyle(isActive ? Color.brandPrimary : Color.textPrimary)

            Spacer()
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.medium)
                .fill(isActive ? Color.brandAccent.opacity(0.15) : Color.clear)
        )
        .contentShape(Rectangle())
    }
}

// MARK: - Placeholder (V2)

struct ContentPlaceholderView: View {
    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            VStack(spacing: Spacing.lg) {
                ZStack {
                    StaffLinesPattern(opacity: 0.08)
                        .frame(width: 240)

                    Image(systemName: "music.note.list")
                        .font(.system(size: 56, weight: .light))
                        .foregroundStyle(Color.brandAccent)
                }
                .frame(height: 80)

                VStack(spacing: Spacing.sm) {
                    Text(LocalizedString.navStart.localized)
                        .font(.sectionTitle)
                        .foregroundStyle(Color.textPrimary)

                    Text(LocalizedString.navStartDescription.localized)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: [Song.self, Setlist.self], inMemory: true)
}
 
