//
//  TeamContentRowViews.swift
//  Musicon
//
//  팀 자료실 곡/콘티 행 — 개인 곡(SongRowView)·콘티(SetlistRowView) 카드와 동일한 시각 레이아웃.
//  팀 모델(TeamSong/TeamSetlist)을 직접 읽어 안전(태그/공유/즐겨찾기는 팀에 없으므로 제외).
//  목록과 상세가 변환 컨테이너를 공유하는 취약점을 피하기 위해 별도 행 뷰로 구성.
//

import SwiftUI

// MARK: - 팀 곡 행 (SongRowView 미러)

struct TeamSongRowView: View {
    let song: TeamSong

    private var metaString: String {
        var parts: [String] = []
        if let key = song.key { parts.append(key) }
        if let tempo = song.tempo { parts.append("\(tempo) BPM") }
        if let ts = song.timeSignature { parts.append(ts) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: Spacing.md) {
            // 좌측 액센트 바(개인 카드와 동일 위치 — 팀엔 즐겨찾기 없어 항상 clear)
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.clear)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: Spacing.sm) {
                    Text(song.title)
                        .font(.cardTitle)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)

                    if let youtubeLink = song.youtubeLink, !youtubeLink.isEmpty {
                        Link(destination: URL(string: youtubeLink) ?? URL(string: "https://youtube.com")!) {
                            Image(systemName: "play.circle.fill")
                                .font(.body)
                                .foregroundStyle(.red.opacity(0.85))
                        }
                    }

                    Spacer()
                }

                if !metaString.isEmpty {
                    Text(metaString)
                        .font(.cardSubtitle)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
        .padding(.vertical, Spacing.md)
        .padding(.horizontal, Spacing.md)
    }
}

// MARK: - 팀 콘티 행 (SetlistRowView 미러)

struct TeamSetlistRowView: View {
    let setlist: TeamSetlist

    private var orderedTitles: [String] {
        (setlist.items ?? [])
            .sorted { $0.order < $1.order }
            .map { $0.title }
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private var countText: String {
        let n = (setlist.items ?? []).count
        return n == 1
            ? LocalizedString.songsCountSingular.localized(n)
            : LocalizedString.songsCount.localized(n)
    }

    private var subtitleText: String {
        orderedTitles.isEmpty ? countText : orderedTitles.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: Spacing.md) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.clear)
                .frame(width: 3)

            VStack(alignment: .leading, spacing: 6) {
                // 공연 날짜 배지(있을 때만)
                if let date = setlist.performanceDate {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 10, weight: .semibold))
                        Text(date, style: .date)
                            .font(.cardCaption)
                    }
                    .foregroundStyle(Color.brandAccent)
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, 3)
                    .background(Color.brandAccent.opacity(0.12))
                    .clipShape(Capsule())
                }

                HStack(spacing: Spacing.sm) {
                    Text(setlist.title)
                        .font(.cardTitle)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                    Spacer()
                }

                // 메타 — 곡 목록(이름) 또는 곡 수
                HStack(spacing: 4) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 11, weight: .medium))
                    Text(subtitleText)
                        .font(.cardSubtitle)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .foregroundStyle(Color.textSecondary)
            }
        }
        .padding(.vertical, Spacing.md)
        .padding(.horizontal, Spacing.md)
    }
}
