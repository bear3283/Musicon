//
//  SongDetailView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

struct SongDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song

    @State private var isEditing = false
    @State private var showingCloudKitShare = false

    var body: some View {
        GeometryReader { outerGeometry in
            ScrollView {
                if DeviceType.isIPad {
                    // iPad: 2단 레이아웃
                    iPadLayout(screenHeight: outerGeometry.size.height)
                } else {
                    // iPhone: 세로 레이아웃
                    iPhoneLayout(screenHeight: outerGeometry.size.height)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(DeviceType.isIPad ? .inline : .large)
        .tint(.accentGold)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    // CloudKit 공유 버튼
                    Button {
                        showingCloudKitShare = true
                    } label: {
                        Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                            .labelStyle(.iconOnly)
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.a11ySongShareCloudKit.localized)
                    .accessibilityHint(LocalizedString.a11ySongShareCloudKitHint.localized)

                    // 편집 버튼
                    Button {
                        isEditing.toggle()
                    } label: {
                        if isEditing {
                            Text(LocalizedString.actionDone.localized)
                                .fontWeight(.semibold)
                        } else {
                            Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
                                .labelStyle(.iconOnly)
                        }
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(isEditing ? LocalizedString.actionDone.localized : LocalizedString.actionEdit.localized)
                    .accessibilityHint(isEditing ? LocalizedString.a11ySongEditHintEnabled.localized : LocalizedString.a11ySongEditHintDisabled.localized)
                }
            }
        }
        .alert(LocalizedString.alertShareComingSoonTitle.localized, isPresented: $showingCloudKitShare) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertShareComingSoonMessage.localized)
        }
    }

    @ViewBuilder
    private func iPhoneLayout(screenHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // 곡 정보 섹션
            SongInfoSection(song: song, isEditing: $isEditing)

            Divider()

            // 곡 구조 섹션
            SongStructureSection(song: song, isEditing: $isEditing)

            Divider()

            // 악보 섹션
            SheetMusicSection(song: song, availableHeight: 520)
        }
        .padding()
    }

    @ViewBuilder
    private func iPadLayout(screenHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // 곡 정보 섹션 (전체 너비)
            SongInfoSection(song: song, isEditing: $isEditing)

            Divider()

            // 곡 구조 섹션 (전체 너비)
            SongStructureSection(song: song, isEditing: $isEditing)

            Divider()

            // 악보 섹션 (전체 너비 - 크게 표시)
            SheetMusicSection(song: song, availableHeight: 720)
        }
        .padding(Spacing.xxl)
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
