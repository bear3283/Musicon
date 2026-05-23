//
//  SongRowView.swift
//  Musicon
//
//  V2 — 카드 콘텐츠 (List 셀 내부에서 렌더링)
//

import SwiftUI
import SwiftData

struct SongRowView: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song

    // MARK: - Computed

    private var metaString: String {
        var parts: [String] = []
        if let key = song.key { parts.append(key) }
        if let tempo = song.tempo { parts.append("\(tempo) BPM") }
        if let ts = song.timeSignature { parts.append(ts) }
        return parts.joined(separator: " · ")
    }

    private var senderName: String? {
        song.shareSender(in: modelContext)
    }

    private var accessibilityDescription: String {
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

    // MARK: - Body

    var body: some View {
        HStack(spacing: Spacing.md) {
            // 좌측 즐겨찾기 액센트 바 — 별 아이콘 대신 미세한 사이드 라인
            RoundedRectangle(cornerRadius: 2)
                .fill(song.isFavorite ? Color.brandAccent : Color.clear)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 6) {
                // 제목 + 공유 배지 + 유튜브
                HStack(spacing: Spacing.sm) {
                    Text(song.title)
                        .font(.cardTitle)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)

                    if song.isShared(in: modelContext) {
                        if let sender = senderName {
                            HStack(spacing: 4) {
                                Image(systemName: "person.crop.circle.badge.checkmark")
                                    .font(.caption2)
                                Text(sender)
                                    .font(.cardCaption)
                            }
                            .foregroundStyle(Color.codeBlue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.codeBlue.opacity(0.1))
                            .clipShape(Capsule())
                        } else {
                            Image(systemName: "square.and.arrow.up.circle.fill")
                                .font(.caption)
                                .foregroundStyle(Color.brandAccent)
                        }
                    }

                    // 유튜브 표시 — 제목 바로 옆에 두어 시선이 닿게 (오른쪽 끝 X)
                    if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                        Link(destination: URL(string: youtubeLink) ?? URL(string: "https://youtube.com")!) {
                            Image(systemName: "play.circle.fill")
                                .font(.body)
                                .foregroundStyle(.red.opacity(0.85))
                        }
                    }

                    Spacer()
                }

                // 메타 정보 — Badge 묶음 대신 한 줄 텍스트
                if !metaString.isEmpty {
                    Text(metaString)
                        .font(.cardSubtitle)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                // 태그 — 컬러 도트 + 이름
                if let tags = song.tags, !tags.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(tags.prefix(3)) { tag in
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(Color(hex: tag.colorHex))
                                    .frame(width: 6, height: 6)
                                Text(tag.name)
                                    .font(.cardCaption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                        if tags.count > 3 {
                            Text("+\(tags.count - 3)")
                                .font(.cardCaption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                }
            }
        }
        .padding(.vertical, Spacing.md)
        .padding(.horizontal, Spacing.md)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(LocalizedString.a11ySongView.localized)
    }
}
