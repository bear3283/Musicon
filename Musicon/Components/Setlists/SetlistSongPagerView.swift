//
//  SetlistSongPagerView.swift
//  Musicon
//
//  iPhone: vertical scroll — header scrolls with content, cards at natural height.
//  iPad:   horizontal pager — fixed-height pages with bottom-aligned cards.

import SwiftUI

struct SetlistSongPagerView: View {
    let setlist: Setlist
    let sortedItems: [SetlistItem]
    @Binding var isEditing: Bool
    let onDeleteItem: (SetlistItem) -> Void

    // 레이아웃 설정 (iPhone 전용, "scroll" | "pager")
    @AppStorage("setlistDetailLayout") private var setlistDetailLayout: String = "pager"

    // iPad·pager 공용 상태
    @State private var currentSongIndex = 0
    @State private var scrollPosition: Int? = 0
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        if DeviceType.isIPad {
            iPadPagerView
        } else if setlistDetailLayout == "pager" {
            iPhonePagerView
        } else {
            iPhoneScrollView
        }
    }

    // MARK: - iPhone 카드 페이저 (고정 헤더 + 남은 공간 페이저 + 자연 높이 카드)

    private var iPhonePagerView: some View {
        VStack(spacing: 0) {
            // 상단 고정 헤더
            VStack(spacing: Spacing.lg) {
                SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                Divider()
                Text(LocalizedString.setlistSongListSectionHeader.localized)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.lg)
            .padding(.bottom, Spacing.md)

            // GeometryReader 가 헤더 아래 남은 공간만 측정
            GeometryReader { geo in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 0) {
                        ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                            // 카드 자연 높이, 넘칠 경우 내부 세로 스크롤
                            ScrollView(.vertical, showsIndicators: false) {
                                SetlistSongDetailCard(
                                    index: index + 1,
                                    item: item,
                                    isEditing: isEditing,
                                    onDelete: { onDeleteItem(item) },
                                    isIPad: false
                                )
                                .padding(.horizontal, Spacing.lg)
                                .padding(.bottom, Spacing.lg)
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

    // MARK: - iPhone: 세로 스크롤 (헤더 포함)

    private var iPhoneScrollView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                // 헤더 — 스크롤과 함께 올라감
                VStack(spacing: Spacing.lg) {
                    SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
                    Divider()
                    Text(LocalizedString.setlistSongListSectionHeader.localized)
                        .font(.titleSmall)
                        .foregroundStyle(Color.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.lg)
                .padding(.bottom, Spacing.md)

                // 곡 카드 목록 — 자연스러운 높이
                LazyVStack(spacing: Spacing.lg) {
                    ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                        SetlistSongDetailCard(
                            index: index + 1,
                            item: item,
                            isEditing: isEditing,
                            onDelete: { onDeleteItem(item) },
                            isIPad: false
                        )
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.xl)
            }
        }
    }

    // MARK: - iPad: 가로 페이저 (기존 유지)

    private var iPadPagerView: some View {
        VStack(spacing: 0) {
            // 상단 슬림 헤더 — 제목은 네비게이션 바로 이동, 기본정보는 한 줄 (곡 상세와 동일 패턴)
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack(spacing: Spacing.sm) {
                    if let date = setlist.performanceDate {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar").font(.caption)
                            Text(date, format: .dateTime.month(.abbreviated).day()).font(.bodyMedium)
                        }
                        .foregroundStyle(Color.textSecondary)
                        Text("•").font(.caption).foregroundStyle(Color.textTertiary)
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "music.note.list").font(.caption)
                        Text("\((setlist.items ?? []).count)곡").font(.bodyMedium)
                    }
                    .foregroundStyle(Color.brandAccent)
                    if let notes = setlist.notes, !notes.isEmpty {
                        Text("•").font(.caption).foregroundStyle(Color.textTertiary)
                        Text(notes)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    Spacer(minLength: 0)
                }
                Divider()
                Text(LocalizedString.setlistSongListSectionHeader.localized)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Spacing.xxl)
            .padding(.top, Spacing.md)
            .padding(.bottom, Spacing.md)

            // 곡 카드 페이저 — 남은 공간 전부 사용
            GeometryReader { geo in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 0) {
                        ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                            ScrollView(.vertical, showsIndicators: false) {
                                VStack(spacing: 0) {
                                    Spacer(minLength: 0)
                                    SetlistSongDetailCard(
                                        index: index + 1,
                                        item: item,
                                        isEditing: isEditing,
                                        onDelete: { onDeleteItem(item) },
                                        isIPad: true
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

    // MARK: - Page Indicator (iPad only)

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
