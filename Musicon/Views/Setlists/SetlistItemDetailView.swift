//
//  SetlistItemDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//  Updated on 2026-03-26 — Tab 기반 3섹션 UX (악보/구조/정보)
//

import SwiftUI
import SwiftData

struct SetlistItemDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem

    @State private var selectedTab: Int = 0
    @State private var showingOriginalSong = false

    var sortedItems: [SetlistItem] {
        (item.setlist?.items ?? []).sorted { $0.order < $1.order }
    }

    var currentOrder: Int {
        sortedItems.firstIndex(where: { $0.id == item.id }).map { $0 + 1 } ?? 1
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $selectedTab) {
                // MARK: - 탭 1: 악보
                SetlistItemSheetMusicSection(item: item)
                    .tag(0)
                    .tabItem {
                        Label(LocalizedString.sheetMusicSectionTitle.localized, systemImage: "music.note.list")
                    }

                // MARK: - 탭 2: 구조
                ScrollView {
                    SetlistItemStructureSection(item: item)
                        .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                        .padding(.vertical, Spacing.xl)
                }
                .scrollDismissesKeyboard(.interactively)
                .tag(1)
                .tabItem {
                    Label(LocalizedString.songStructure.localized, systemImage: "list.bullet.rectangle")
                }

                // MARK: - 탭 3: 정보
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        SetlistItemOrderAndInfoSection(
                            order: currentOrder,
                            total: sortedItems.count,
                            item: item
                        )

                        Divider()

                        SetlistItemNotesSection(item: item)
                    }
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                    .padding(.vertical, Spacing.xl)
                }
                .scrollDismissesKeyboard(.interactively)
                .tag(2)
                .tabItem {
                    Label(LocalizedString.songInfo.localized, systemImage: "info.circle")
                }
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .tint(.accentGold)
            .toolbar {
                if item.originalSong != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showingOriginalSong = true
                        } label: {
                            Label(LocalizedString.setlistItemOriginalSongView.localized, systemImage: "music.note")
                                .labelStyle(.titleAndIcon)
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel(LocalizedString.setlistItemOriginalSongView.localized)
                        .accessibilityHint(LocalizedString.setlistItemOriginalSongHintNav.localized)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .navigationDestination(isPresented: $showingOriginalSong) {
                if let song = item.originalSong {
                    SongDetailView(song: song)
                }
            }
        }
    }
}


#Preview {
    let song = Song(title: "Amazing Grace", tempo: 120, key: "C", timeSignature: "4/4")
    let item = SetlistItem(order: 0, cloneFrom: song)

    return SetlistItemDetailView(item: item)
        .modelContainer(for: [Song.self, Setlist.self, SetlistItem.self, SetlistItemSection.self], inMemory: true)
}
