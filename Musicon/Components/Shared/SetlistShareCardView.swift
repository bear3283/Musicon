//
//  SetlistShareCardView.swift
//  Musicon
//
//  Share card view rendered to UIImage via ImageRenderer for OG Image sharing

import SwiftUI

/// Fixed-size card view for generating a share preview image.
/// Rendered at 600×315 (2× = 1200×630px, standard OG image size).
struct SetlistShareCardView: View {
    let setlist: Setlist
    let sortedItems: [SetlistItem]

    private var displayItems: [SetlistItem] { Array(sortedItems.prefix(5)) }
    private var extraCount: Int { max(0, sortedItems.count - 5) }

    private var formattedDate: String? {
        guard let date = setlist.performanceDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy. M. d"
        return formatter.string(from: date)
    }

    // 앱 현재 테마 팔레트 기반 색상 (ImageRenderer 로 캡처되므로 shared 직접 참조)
    private let palette = ThemeManager.shared.current.palette
    private var cardGold: Color { palette.accent }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Background gradient — 테마 surface 계열
            LinearGradient(
                colors: [palette.surface, palette.surfaceSubtle],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Gold accent line at top
            VStack(spacing: 0) {
                cardGold.frame(height: 3)
                Spacer()
            }

            VStack(alignment: .leading, spacing: 0) {
                // Header: app icon + name
                HStack(spacing: 8) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(cardGold)
                    Text("Musicon")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    if let dateStr = formattedDate {
                        Text(dateStr)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(cardGold.opacity(0.8))
                    }
                }
                .padding(.bottom, 16)

                // Title
                Text(setlist.title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(2)
                    .padding(.bottom, 12)

                // Divider
                Rectangle()
                    .fill(cardGold.opacity(0.25))
                    .frame(height: 1)
                    .padding(.bottom, 12)

                // Song list
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(displayItems.enumerated()), id: \.element.id) { idx, item in
                        HStack(alignment: .center, spacing: 10) {
                            Text("\(idx + 1)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(cardGold)
                                .frame(width: 18, alignment: .trailing)

                            Text(item.title)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(palette.textPrimary.opacity(0.9))
                                .lineLimit(1)

                            if let key = item.key, !key.isEmpty {
                                Text(key)
                                    .font(.system(size: 11, weight: .regular))
                                    .foregroundStyle(cardGold.opacity(0.7))
                            }
                        }
                    }

                    if extraCount > 0 {
                        Text("+\(extraCount) more")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(palette.textTertiary)
                            .padding(.top, 2)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 28)
            .padding(.top, 22)
            .padding(.bottom, 20)
        }
        .frame(width: 600, height: 315)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    let setlist = Setlist(title: "주일 예배", performanceDate: Date())
    SetlistShareCardView(setlist: setlist, sortedItems: [])
        .frame(width: 600, height: 315)
}
