//
//  RootView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

enum SidebarTab: Hashable {
    case songs
    case setlists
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
    @State private var showingSettings = false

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
            } header: {
                Text(LocalizedString.navLibrary.localized)
                    .font(.labelLarge)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .navigationTitle("Musicon")
        .tint(.accentGold)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.title3)
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .fullScreenCover(isPresented: $showingSettings) {
            SettingsView()
        }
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
