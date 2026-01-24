//
//  RootView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData
import CloudKit

enum SidebarTab: Hashable {
    case songs
    case setlists
    case settings
}

enum MainTab: Int, CaseIterable {
    case songs = 0
    case setlists = 1
    case settings = 2

    var title: String {
        switch self {
        case .songs: return LocalizedString.tabSongs.localized
        case .setlists: return LocalizedString.tabSetlists.localized
        case .settings: return LocalizedString.tabSettings.localized
        }
    }

    var icon: String {
        switch self {
        case .songs: return "music.note"
        case .setlists: return "music.note.list"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @State private var selectedTab: SidebarTab? = nil
    @State private var navigationPath = NavigationPath()
    @State private var currentTab: MainTab = .songs

    var body: some View {
        if DeviceType.isIPad {
            // iPad: Split View
            iPadLayout()
        } else {
            // iPhone: Custom Tab View with collapsible tab bar
            iPhoneLayout()
        }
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

            SettingsView()
                .tag(MainTab.settings)
                .tabItem {
                    Label(MainTab.settings.title, systemImage: MainTab.settings.icon)
                }
        }
        .tint(Color.accentGold)
    }

    @ViewBuilder
    private func iPadLayout() -> some View {
        NavigationSplitView {
            SidebarView(selectedTab: $selectedTab)
        } detail: {
            NavigationStack(path: $navigationPath) {
                if let selectedTab = selectedTab {
                    switch selectedTab {
                    case .songs:
                        SongListContentView()
                    case .setlists:
                        SetlistListContentView()
                    case .settings:
                        SettingsContentView()
                    }
                } else {
                    ContentPlaceholderView()
                }
            }
            .onChange(of: selectedTab) { oldValue, newValue in
                // 사이드바 탭 변경 시 네비게이션 스택 초기화
                navigationPath = NavigationPath()
            }
        }
    }
}

// MARK: - iPad Sidebar
struct SidebarView: View {
    @Binding var selectedTab: SidebarTab?

    var body: some View {
        List {
            Section {
                Button {
                    selectedTab = .songs
                } label: {
                    HStack {
                        Label(LocalizedString.tabSongs.localized, systemImage: "music.note")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .songs ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .songs ? Color.accentGold.opacity(0.2) : Color.clear)

                Button {
                    selectedTab = .setlists
                } label: {
                    HStack {
                        Label(LocalizedString.tabSetlists.localized, systemImage: "music.note.list")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .setlists ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .setlists ? Color.accentGold.opacity(0.2) : Color.clear)

                Button {
                    selectedTab = .settings
                } label: {
                    HStack {
                        Label(LocalizedString.tabSettings.localized, systemImage: "gearshape")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .settings ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .settings ? Color.accentGold.opacity(0.2) : Color.clear)
            } header: {
                Text(LocalizedString.navLibrary.localized)
                    .font(.labelLarge)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .navigationTitle("Musicon")
        .tint(.accentGold)
    }
}

// MARK: - Content Views
struct SongListContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.createdAt, order: .reverse) private var songs: [Song]
    @State private var searchText = ""
    @State private var showingCreateSheet = false

    var filteredSongs: [Song] {
        if searchText.isEmpty {
            return songs
        } else {
            return songs.filter { $0.title.localizedStandardContains(searchText) }
        }
    }

    var body: some View {
        Group {
            if filteredSongs.isEmpty {
                ContentUnavailableView {
                    Label(LocalizedString.songsEmpty.localized, systemImage: "music.note")
                } description: {
                    Text(LocalizedString.songsEmptyDescription.localized)
                }
            } else {
                List {
                    ForEach(filteredSongs) { song in
                        NavigationLink(value: song) {
                            SongRowView(song: song)
                        }
                    }
                    .onDelete(perform: deleteSongs)
                }
            }
        }
        .navigationTitle(LocalizedString.songsTitle.localized)
        .searchable(text: $searchText, prompt: LocalizedString.songsSearch.localized)
        .navigationDestination(for: Song.self) { song in
            SongDetailView(song: song)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title3)
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .sheet(isPresented: $showingCreateSheet) {
            CreateSongView()
        }
    }

    private func deleteSongs(at offsets: IndexSet) {
        for index in offsets {
            let song = filteredSongs[index]
            modelContext.delete(song)
        }
    }
}

struct SetlistListContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]
    @State private var searchText = ""
    @State private var showingCreateSheet = false

    var filteredSetlists: [Setlist] {
        if searchText.isEmpty {
            return setlists
        } else {
            return setlists.filter { $0.title.localizedStandardContains(searchText) }
        }
    }

    var body: some View {
        Group {
            if filteredSetlists.isEmpty {
                ContentUnavailableView {
                    Label(LocalizedString.setlistsEmpty.localized, systemImage: "music.note.list")
                } description: {
                    Text(LocalizedString.setlistsEmptyDescription.localized)
                }
            } else {
                List {
                    ForEach(filteredSetlists) { setlist in
                        NavigationLink(value: setlist) {
                            SetlistRowView(setlist: setlist)
                        }
                    }
                    .onDelete(perform: deleteSetlists)
                }
            }
        }
        .navigationTitle(LocalizedString.setlistsTitle.localized)
        .searchable(text: $searchText, prompt: LocalizedString.setlistsSearch.localized)
        .navigationDestination(for: Setlist.self) { setlist in
            SetlistDetailView(setlist: setlist)
        }
        .navigationDestination(for: Song.self) { song in
            SongDetailView(song: song)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingCreateSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title3)
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .sheet(isPresented: $showingCreateSheet) {
            CreateSetlistView()
        }
    }

    private func deleteSetlists(at offsets: IndexSet) {
        for index in offsets {
            let setlist = filteredSetlists[index]
            modelContext.delete(setlist)
        }
    }
}

struct SettingsContentView: View {
    @StateObject private var cloudKitManager = CloudKitManager.shared

    var body: some View {
        List {
            // 섹션 관리
            Section {
                NavigationLink {
                    UnifiedSectionManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "music.note.list")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("섹션 관리")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text("기본 섹션 및 커스텀 섹션 관리")
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    SectionTemplateListView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "square.stack")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("섹션 세트")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text("자주 사용하는 섹션 구조 관리")
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }
            } footer: {
                Text("섹션 타입과 자주 사용하는 섹션 구조 세트를 관리할 수 있습니다")
            }

            // iCloud 동기화 섹션
            Section {
                Button {
                    if cloudKitManager.accountStatus != .available {
                        cloudKitManager.openSettings()
                    } else {
                        Task {
                            await cloudKitManager.checkAccountStatus()
                        }
                    }
                } label: {
                    HStack {
                        Label("iCloud 동기화", systemImage: "icloud")
                            .foregroundStyle(Color.textPrimary)

                        Spacer()

                        Label(
                            cloudKitManager.statusDescription(cloudKitManager.accountStatus),
                            systemImage: cloudKitManager.statusIcon(cloudKitManager.accountStatus)
                        )
                        .font(.caption)
                        .foregroundStyle(cloudKitManager.statusColor(cloudKitManager.accountStatus))

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } footer: {
                Text(cloudKitManager.userMessage(cloudKitManager.accountStatus))
            }

            // 앱 정보 섹션
            Section {
                HStack {
                    Text("앱 버전")
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                        .foregroundStyle(Color.textPrimary)
                }
            } header: {
                Text("앱 정보")
            }

            // 문의하기 섹션
            Section {
                // 이메일 문의
                Button {
                    sendEmail()
                } label: {
                    HStack {
                        Label("이메일 문의", systemImage: "envelope")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // 앱 리뷰 작성
                Button {
                    openAppStoreReview()
                } label: {
                    HStack {
                        Label("App Store 리뷰 작성", systemImage: "star")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } header: {
                Text("지원")
            } footer: {
                Text("문의사항이나 개선 제안이 있으시면 언제든지 연락주세요")
            }
        }
        .navigationTitle(LocalizedString.tabSettings.localized)
    }

    // 이메일 문의
    private func sendEmail() {
        let email = "eunkwanbear@gmail.com"
        let subject = "[Musicon] 문의하기"
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let body = """


        ---
        앱 버전: \(appVersion)
        디바이스: \(UIDevice.current.model)
        iOS 버전: \(UIDevice.current.systemVersion)
        """

        let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        if let url = URL(string: "mailto:\(email)?subject=\(encodedSubject)&body=\(encodedBody)") {
            UIApplication.shared.open(url)
        }
    }

    // App Store 리뷰 요청
    private func openAppStoreReview() {
        AppReviewManager.shared.requestReview()
    }
}

// MARK: - Placeholder Views
struct ContentPlaceholderView: View {
    var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "music.note.list")
                .font(.system(size: 60, weight: .light))
                .foregroundStyle(Color.accentGold.opacity(0.6))

            Text(LocalizedString.navStart.localized)
                .font(.titleLarge)
                .foregroundStyle(Color.textPrimary)

            Text(LocalizedString.navStartDescription.localized)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.backgroundSecondary)
    }
}

#Preview {
    RootView()
        .modelContainer(for: [Song.self, Setlist.self], inMemory: true)
}
