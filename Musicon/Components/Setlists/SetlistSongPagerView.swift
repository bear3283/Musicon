//
//  SetlistSongPagerView.swift
//  Musicon
//
//  Horizontal pager view for browsing setlist songs.
//  Each card is bottom-aligned in a fixed-height page,
//  so switching cards does not cause vertical position jumps.

import SwiftUI

struct SetlistSongPagerView: View {
    let setlist: Setlist
    let sortedItems: [SetlistItem]
    @Binding var isEditing: Bool
    let onDeleteItem: (SetlistItem) -> Void

    @State private var currentSongIndex = 0
    @State private var scrollPosition: Int? = 0
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            // ── 상단 고정 헤더
            VStack(spacing: Spacing.lg) {
                SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                Divider()
                Text(LocalizedString.setlistSongListSectionHeader.localized)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            .padding(.top, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            .padding(.bottom, Spacing.md)

            // ── 곡 카드 페이저 — 남은 공간 전부 사용
            GeometryReader { geo in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 0) {
                        ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                            // 각 페이지: 카드는 하단 고정, 넘칠 경우 세로 스크롤
                            ScrollView(.vertical, showsIndicators: false) {
                                VStack(spacing: 0) {
                                    Spacer(minLength: 0)
                                    SetlistSongDetailCard(
                                        index: index + 1,
                                        item: item,
                                        isEditing: isEditing,
                                        onDelete: { onDeleteItem(item) },
                                        isIPad: DeviceType.isIPad
                                    )
                                    .padding(.bottom, Spacing.lg)
                                }
                                .frame(minHeight: geo.size.height)
                            }
                            .frame(width: geo.size.width, height: geo.size.height)
                            .id(index)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $scrollPosition)
                .frame(height: geo.size.height)
                .onAppear { showIndicatorTemporarily() }
                .onChange(of: scrollPosition) { _, newIndex in
                    if let idx = newIndex {
                        currentSongIndex = idx
                        showIndicatorTemporarily()
                    }
                }
                .overlay(alignment: .bottom) {
                    if showPageIndicator && sortedItems.count > 1 {
                        HStack(spacing: 6) {
                            ForEach(0..<sortedItems.count, id: \.self) { i in
                                Circle()
                                    .fill(i == currentSongIndex ? Color.accentGold : Color.accentGold.opacity(0.3))
                                    .frame(
                                        width: i == currentSongIndex ? 8 : 6,
                                        height: i == currentSongIndex ? 8 : 6
                                    )
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.bottom, 8)
                        .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.3), value: showPageIndicator)
            }
        }
    }

    // MARK: - Page Indicator

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation { showPageIndicator = true }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation { showPageIndicator = false }
            }
        }
    }
}
