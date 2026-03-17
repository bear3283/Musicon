//
//  SetlistItemDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//  Updated on 2025-11-01 - Componentized and fixed scroll UX
//

import SwiftUI
import SwiftData

// Component now imported from Components/Setlists/
// - SetlistItemSheetMusicSection (with scroll UX fix)

struct SetlistItemDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem

    @State private var isEditing = true
    @State private var showingOriginalSong = false

    var sortedItems: [SetlistItem] {
        (item.setlist?.items ?? []).sorted { $0.order < $1.order }
    }

    var currentOrder: Int {
        sortedItems.firstIndex(where: { $0.id == item.id }).map { $0 + 1 } ?? 1
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    // 패딩이 필요한 상단 섹션들
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        // 순서 + 곡 정보 (한 행에 배치)
                        SetlistItemOrderAndInfoSection(
                            order: currentOrder,
                            total: sortedItems.count,
                            item: item,
                            isEditing: $isEditing
                        )

                        Divider()

                        // 곡 구조 섹션
                        SetlistItemStructureSection(item: item, isEditing: $isEditing)

                        Divider()
                    }
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

                    // 악보 섹션 - 전체 너비 사용 (패딩 없음)
                    SetlistItemSheetMusicSection(item: item)

                    // 패딩이 필요한 하단 섹션들
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        Divider()

                        // 콘티 메모 섹션
                        SetlistItemNotesSection(item: item)
                    }
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .tint(.accentGold)
            .toolbar {
                // 원곡 바로가기 버튼 (원곡이 있을 때만)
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
