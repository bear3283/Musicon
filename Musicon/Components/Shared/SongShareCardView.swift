//
//  SongShareCardView.swift
//  Musicon
//
//  곡 공유용 OG 카드. ImageRenderer 로 UIImage 화하여 공유 시트/메시징 미리보기에 사용.
//  SetlistShareCardView 와 동일한 비주얼 언어(600×315, 다크 + 골드 액센트).
//

import SwiftUI

struct SongShareCardView: View {
    let songs: [Song]

    /// 단일 곡 공유용
    init(song: Song) {
        self.songs = [song]
    }

    /// 여러 곡(번들) 공유용
    init(songs: [Song]) {
        self.songs = songs
    }

    private var isBundle: Bool { songs.count > 1 }
    /// 단일 곡 레이아웃의 기준 곡 (번들이면 첫 곡 — 실제로는 bundleBody 를 그리므로 미사용)
    private var song: Song { songs[0] }

    // 앱 현재 테마 팔레트 기반 색상 (ImageRenderer 로 캡처되므로 shared 직접 참조)
    private let palette = ThemeManager.shared.current.palette
    private var cardGold: Color { palette.accent }

    /// 번들 카드에 나열할 곡 (최대 5개)
    private var displaySongs: [Song] { Array(songs.prefix(5)) }
    private var extraCount: Int { max(0, songs.count - 5) }

    /// 연속 동일 섹션을 묶어 "V → C → B" 형태로 (최대 8개)
    private var structureSummary: String {
        let sections = (song.sections ?? []).sorted { $0.order < $1.order }
        guard !sections.isEmpty else { return "" }
        var labels: [String] = []
        for s in sections {
            let label = s.customLabel ?? s.customName ?? s.type?.rawValue ?? ""
            if label.isEmpty { continue }
            if labels.last != label { labels.append(label) }
        }
        let shown = labels.prefix(8).joined(separator: " → ")
        return labels.count > 8 ? shown + " …" : shown
    }

    private var metaParts: [String] {
        var parts: [String] = []
        if let key = song.key, !key.isEmpty { parts.append(key) }
        if let tempo = song.tempo { parts.append("\(tempo) BPM") }
        if let ts = song.timeSignature, !ts.isEmpty { parts.append(ts) }
        return parts
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: [palette.surface, palette.surfaceSubtle],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                cardGold.frame(height: 3)
                Spacer()
            }

            if isBundle {
                bundleContent
                    .padding(.horizontal, 28)
                    .padding(.top, 22)
                    .padding(.bottom, 20)
            } else if !songs.isEmpty {
                singleContent
                    .padding(.horizontal, 28)
                    .padding(.top, 22)
                    .padding(.bottom, 20)
            }
        }
        .frame(width: 600, height: 315)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - 단일 곡 레이아웃

    private var singleContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 헤더: 앱 아이콘 + 이름 + (악보 표시)
            HStack(spacing: 8) {
                Image(systemName: "music.note")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(cardGold)
                Text("Musicon")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                if !song.sheetMusicImages.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text.image")
                            .font(.system(size: 11))
                        Text("악보 \(song.sheetMusicImages.count)")
                            .font(.system(size: 12, weight: .regular))
                    }
                    .foregroundStyle(cardGold.opacity(0.8))
                }
            }
            .padding(.bottom, 18)

            // 제목
            Text(song.title)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(2)
                .padding(.bottom, 14)

            // 메타: 키 · BPM · 박자
            if !metaParts.isEmpty {
                HStack(spacing: 8) {
                    ForEach(Array(metaParts.enumerated()), id: \.offset) { idx, part in
                        if idx > 0 {
                            Text("·")
                                .font(.system(size: 14))
                                .foregroundStyle(palette.textTertiary)
                        }
                        Text(part)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(cardGold.opacity(0.9))
                    }
                }
                .padding(.bottom, 14)
            }

            // 구조 요약
            if !structureSummary.isEmpty {
                Rectangle()
                    .fill(cardGold.opacity(0.25))
                    .frame(height: 1)
                    .padding(.bottom, 12)

                Text(structureSummary)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.textPrimary.opacity(0.85))
                    .lineLimit(2)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - 여러 곡(번들) 레이아웃

    private var bundleContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 헤더: 앱 아이콘 + 이름
            HStack(spacing: 8) {
                Image(systemName: "music.note")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(cardGold)
                Text("Musicon")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
            }
            .padding(.bottom, 16)

            // 제목: 곡 N개
            Text("곡 \(songs.count)개")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .padding(.bottom, 12)

            Rectangle()
                .fill(cardGold.opacity(0.25))
                .frame(height: 1)
                .padding(.bottom, 12)

            // 곡 목록
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(displaySongs.enumerated()), id: \.element.id) { idx, item in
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
    }
}

#Preview("단일 곡") {
    SongShareCardView(song: Song(title: "벚꽃 엔딩", tempo: 130, key: "C", timeSignature: "4/4"))
        .frame(width: 600, height: 315)
}

#Preview("여러 곡") {
    SongShareCardView(songs: [
        Song(title: "벚꽃 엔딩", tempo: 130, key: "C"),
        Song(title: "좋은 날", tempo: 120, key: "G"),
        Song(title: "봄날", tempo: 90, key: "D")
    ])
    .frame(width: 600, height: 315)
}
