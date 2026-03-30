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
    case chords
    case settings
}

enum MainTab: Int, CaseIterable {
    case songs = 0
    case setlists = 1
    case chords = 2
    case settings = 3

    var title: String {
        switch self {
        case .songs: return LocalizedString.tabSongs.localized
        case .setlists: return LocalizedString.tabSetlists.localized
        case .chords: return "코드"
        case .settings: return LocalizedString.tabSettings.localized
        }
    }

    var icon: String {
        switch self {
        case .songs: return "music.note"
        case .setlists: return "music.note.list"
        case .chords: return "music.quarternote.3"
        case .settings: return "gearshape"
        }
    }
}

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var selectedTab: SidebarTab? = .songs
    @State private var navigationPath = NavigationPath()
    @State private var currentTab: MainTab = .songs

    var body: some View {
        Group {
            if DeviceType.isIPad {
                iPadLayout()
            } else {
                iPhoneLayout()
            }
        }
        .fullScreenCover(isPresented: .init(
            get: { !hasCompletedOnboarding },
            set: { if !$0 { hasCompletedOnboarding = true } }
        )) {
            OnboardingView()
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

            ChordTabView()
                .tag(MainTab.chords)
                .tabItem {
                    Label(MainTab.chords.title, systemImage: MainTab.chords.icon)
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
                    case .chords:
                        ChordTabView()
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
                    selectedTab = .chords
                } label: {
                    HStack {
                        Label("코드", systemImage: "music.quarternote.3")
                            .font(.bodyLarge)
                            .foregroundStyle(selectedTab == .chords ? Color.accentGold : Color.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .listRowBackground(selectedTab == .chords ? Color.accentGold.opacity(0.2) : Color.clear)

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

// MARK: - Placeholder View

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
