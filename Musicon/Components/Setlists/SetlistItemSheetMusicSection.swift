//
//  SetlistItemSheetMusicSection.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Sheet music section for setlist items with full-page scroll integration
//

import SwiftUI

struct SetlistItemSheetMusicSection: View {
    let item: SetlistItem
    var availableHeight: CGFloat? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // 헤더만 패딩 적용
            Text("악보")
                .font(.titleMedium)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

            if item.sheetMusicImages.isEmpty {
                Text("악보가 없습니다")
                    .foregroundStyle(Color.textSecondary)
                    .font(.bodyMedium)
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            } else {
                // 가로 스크롤로 악보 표시 - 전체 화면 너비 사용
                let imageHeight: CGFloat = availableHeight ?? (DeviceType.isIPad ? 800 : 600)

                GeometryReader { geometry in
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: Spacing.md) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: geometry.size.width, height: imageHeight)
                                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                                        .shadow(radius: 2)
                                }
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                }
                .frame(height: imageHeight)
            }
        }
    }
}
