//
//  SetlistSongPagerView.swift
//  Musicon
//
//  Horizontal pager view for browsing setlist songs.
//  Extracted from SetlistDetailView to reduce view size.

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
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 0).id("scrollTop")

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

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 0) {
                            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                                SetlistSongDetailCard(
                                    index: index + 1,
                                    item: item,
                                    isEditing: isEditing,
                                    onDelete: { onDeleteItem(item) },
                                    isIPad: DeviceType.isIPad
                                )
                                .frame(width: pageWidth)
                                .id(index)
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.paging)
                    .scrollPosition(id: $scrollPosition)
                    .frame(height: estimatedCardHeight(for: sortedItems.indices.contains(currentSongIndex) ? sortedItems[currentSongIndex] : nil))
                    .onAppear { showIndicatorTemporarily() }
                    .onChange(of: scrollPosition) { _, newIndex in
                        if let idx = newIndex {
                            currentSongIndex = idx
                            showIndicatorTemporarily()
                            proxy.scrollTo("scrollTop", anchor: .top)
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
    }

    // MARK: - Layout Helpers

    private var pageWidth: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
    }

    private func estimatedCardHeight(for item: SetlistItem?) -> CGFloat {
        guard let item = item else { return 400 }
        let cardPadding: CGFloat = 32
        let sectionSpacing = Spacing.lg
        var height: CGFloat = cardPadding

        height += 50 + sectionSpacing
        height += 30 + sectionSpacing

        if !(item.sections ?? []).isEmpty {
            height += 70 + sectionSpacing
        }

        if !item.sheetMusicImages.isEmpty,
           let firstData = item.sheetMusicImages.first,
           let uiImage = UIImage(data: firstData) {
            let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg
            let imageWidth = pageWidth - cardPadding - (paddingOffset * 2)
            let aspectRatio = uiImage.size.width / uiImage.size.height
            height += 28 + Spacing.sm + (imageWidth / aspectRatio) + sectionSpacing

            if let notes = item.notes, !notes.isEmpty {
                height += 28 + 60 + sectionSpacing
            }
        }

        return height
    }

    // MARK: - Page Indicator

    private func showIndicatorTemporarily() {
        hideTask?.cancel()

        withAnimation {
            showPageIndicator = true
        }

        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation {
                    showPageIndicator = false
                }
            }
        }
    }
}
