//
//  SongRowView.swift
//  Musicon
//
//  Extracted from SongListView.swift
//  List row view for a single song
//

import SwiftUI
import SwiftData

struct SongRowView: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song

    var accessibilityDescription: String {
        var description = song.title

        var details: [String] = []
        if let key = song.key {
            details.append(String(format: LocalizedString.a11ySongProperty.localized, key))
        }
        if let tempo = song.tempo {
            details.append(String(format: LocalizedString.a11ySongPropertyTempo.localized, tempo))
        }
        if let timeSignature = song.timeSignature {
            details.append(String(format: LocalizedString.a11ySongPropertyTimeSignature.localized, timeSignature))
        }

        if !details.isEmpty {
            description += ", " + details.joined(separator: ", ")
        }

        return description
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: 8) {
                // 즐겨찾기 아이콘 (Phase 3)
                if song.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }

                Text(song.title)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textPrimary)

                // Share badge
                if song.isShared(in: modelContext) {
                    if let senderName = song.shareSender(in: modelContext) {
                        // Received share badge
                        HStack(spacing: 4) {
                            Image(systemName: "person.crop.circle.badge.checkmark")
                                .font(.caption)
                            Text(senderName)
                                .font(.caption2)
                        }
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Capsule())
                    } else {
                        // Shared by me badge
                        Image(systemName: "square.and.arrow.up.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color.accentGold)
                    }
                }
            }

            HStack(spacing: Spacing.sm) {
                // 유튜브 링크 아이콘 (링크가 있을 때만)
                if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                    Link(destination: URL(string: youtubeLink) ?? URL(string: "https://youtube.com")!) {
                        Image(systemName: "play.circle.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                }

                if let key = song.key {
                    Badge(key, style: .code)
                }

                if let tempo = song.tempo {
                    Badge("\(tempo) BPM", style: .tempo)
                }

                if let timeSignature = song.timeSignature {
                    Badge(timeSignature, style: .signature)
                }

                // 태그 표시 (Phase 1)
                if let tags = song.tags, !tags.isEmpty {
                    ForEach(tags.prefix(3)) { tag in
                        SimpleTagChip(name: tag.name, colorHex: tag.colorHex)
                    }
                    if tags.count > 3 {
                        Text("+\(tags.count - 3)")
                            .font(.caption2)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }
        }
        .padding(.vertical, Spacing.sm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(LocalizedString.a11ySongView.localized)
    }
}
