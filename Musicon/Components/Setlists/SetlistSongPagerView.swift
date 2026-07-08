//
//  SetlistSongPagerView.swift
//  Musicon
//
//  iPhone: vertical scroll — header scrolls with content, cards at natural height.
//  iPad:   horizontal pager — fixed-height pages with top-aligned cards.

import SwiftUI

struct SetlistSongPagerView: View {
    let setlist: Setlist
    let sortedItems: [SetlistItem]
    @Binding var isEditing: Bool
    /// iPad: 상위(SetlistDetailView)에서 onGeometryChange 로 측정한 detail 열 실제 폭.
    /// 페이저 내부 GeometryReader 가 사이드바 토글 시 stale 되므로 이 값으로 페이지 폭을 강제. 0이면 geo 폴백.
    var containerWidth: CGFloat = 0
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
        } else {
            iPhoneAdaptiveView
        }
    }

    // MARK: - iPhone: 방향 적응 (가로 = 2열 페이저, 세로 = 설정값)

    private var iPhoneAdaptiveView: some View {
        GeometryReader { outer in
            let isLandscape = outer.size.width > outer.size.height
            Group {
                if isLandscape {
                    iPhoneLandscapePagerView
                } else if setlistDetailLayout == "pager" {
                    iPhonePagerView
                } else {
                    iPhoneScrollView
                }
            }
        }
    }

    // MARK: - iPhone 카드 페이저 (고정 헤더 + 남은 공간 페이저 + 자연 높이 카드)

    private var iPhonePagerView: some View {
        VStack(spacing: 0) {
            // 상단 고정 헤더
            VStack(spacing: Spacing.lg) {
                SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
            }
            .padding(.horizontal, Spacing.sm)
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
                                .padding(.horizontal, Spacing.sm)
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

    // MARK: - iPhone 가로: 슬림 헤더(이름·날짜·곡수) + 2열 카드 페이저

    private var iPhoneLandscapePagerView: some View {
        // 헤더(이름·날짜·포함곡)는 네비바 제목으로 올라가므로 본문은 카드 페이저만
        VStack(spacing: 0) {
            GeometryReader { geo in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 0) {
                        ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                            SetlistSongDetailCard(
                                index: index + 1,
                                item: item,
                                isEditing: isEditing,
                                onDelete: { onDeleteItem(item) },
                                isIPad: false,
                                iPhoneLandscape: true,
                                availableSize: CGSize(
                                    width: geo.size.width - Spacing.md * 2,
                                    // 카드 body 의 .padding(.vertical, Spacing.sm) 만큼 빼 페이지 높이 초과 방지
                                    height: geo.size.height - Spacing.sm * 2
                                )
                            )
                            .padding(.horizontal, Spacing.md)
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
                .overlay(alignment: .bottom) { pageIndicatorOverlay }
                .animation(.easeInOut(duration: 0.3), value: showPageIndicator)
            }
        }
    }

    // 페이지 인디케이터 (가로 페이저 공용)
    @ViewBuilder
    private var pageIndicatorOverlay: some View {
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

    // MARK: - iPhone: 세로 스크롤 (헤더 포함)

    private var iPhoneScrollView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                // 헤더 — 스크롤과 함께 올라감
                VStack(spacing: Spacing.lg) {
                    SetlistInfoSection(setlist: setlist, isEditing: $isEditing)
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
                .padding(.horizontal, Spacing.sm)
                .padding(.bottom, Spacing.xl)
            }
        }
    }

    // MARK: - iPad: 가로 페이저 (기존 유지)

    private var iPadPagerView: some View {
        VStack(spacing: 0) {
            // 상단 슬림 헤더 — 제목은 네비게이션 바, 여기는 날짜 + 곡 제목을 한 행으로 (공간 확보)
            HStack(spacing: Spacing.sm) {
                if let date = setlist.performanceDate {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").font(.caption)
                        Text(date, format: .dateTime.year().month(.abbreviated).day())
                            .font(.bodyMedium)
                    }
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize()
                    Text("·").font(.caption).foregroundStyle(Color.textTertiary)
                }
                let titles = sortedItems.map(\.title).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
                if !titles.isEmpty {
                    Text(titles.joined(separator: " · "))
                        .font(.bodyMedium)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.xxl)
            .padding(.top, Spacing.md)
            .padding(.bottom, Spacing.md)

            // 곡 카드 페이저 — 남은 공간 전부 사용
            GeometryReader { geo in
                // 페이지 폭: 상위에서 넘긴 detail 실제 폭(containerWidth) 우선. geo 는 사이드바 토글 시
                // stale/scene 폭이 될 수 있어 신뢰 불가 → containerWidth 로 강제(0이면 geo 폴백).
                let pageWidth = containerWidth > 0 ? containerWidth : geo.size.width
                let isLandscapePage = pageWidth > geo.size.height
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 0) {
                        ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                            Group {
                                if isLandscapePage {
                                    // 가로: 뷰포트에 딱 맞춤 → 세로 스크롤 없음(곡 상세처럼 2열이 화면 안에 들어옴)
                                    SetlistSongDetailCard(
                                        index: index + 1,
                                        item: item,
                                        isEditing: isEditing,
                                        onDelete: { onDeleteItem(item) },
                                        isIPad: true,
                                        availableSize: CGSize(
                                            width: pageWidth,
                                            // 카드 body 의 .padding(.vertical, Spacing.sm) 만큼 빼 페이지 높이 초과 방지
                                            height: geo.size.height - Spacing.sm * 2
                                        )
                                    )
                                } else {
                                    // 세로: 긴 카드 → 세로 스크롤 유지
                                    ScrollView(.vertical, showsIndicators: false) {
                                        VStack(spacing: 0) {
                                            SetlistSongDetailCard(
                                                index: index + 1,
                                                item: item,
                                                isEditing: isEditing,
                                                onDelete: { onDeleteItem(item) },
                                                isIPad: true
                                            )
                                            .padding(.bottom, Spacing.lg)
                                        }
                                        .frame(minHeight: geo.size.height, alignment: .top)
                                    }
                                }
                            }
                            // 페이지 폭을 detail 실제 폭으로 고정 → 사이드바 열려 detail 이 좁아져도 넘치지 않음
                            .frame(width: pageWidth, height: geo.size.height)
                            .clipped()  // 페이지 밖(옆 페이지·detail 영역 밖)으로 안 그려지게
                            .id(index)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $scrollPosition)
                // ScrollView 자체도 detail 폭으로 제한(leading 정렬) → geo 가 넓어도 우측으로 안 번짐
                .frame(width: pageWidth, height: geo.size.height, alignment: .leading)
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
