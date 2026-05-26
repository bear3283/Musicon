//
//  SongShareCardView.swift
//  Musicon
//
//  곡 공유용 OG 카드. ImageRenderer 로 UIImage 화하여 공유 시트/메시징 미리보기에 사용.
//  SetlistShareCardView 와 동일한 비주얼 언어(600×315, 다크 + 골드 액센트).
//

import SwiftUI

struct SongShareCardView: View {
    let song: Song

    private let cardGold = Color(red: 0.85, green: 0.65, blue: 0.13)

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
                colors: [
                    Color(red: 0.10, green: 0.10, blue: 0.14),
                    Color(red: 0.07, green: 0.07, blue: 0.10)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                cardGold.frame(height: 3)
                Spacer()
            }

            VStack(alignment: .leading, spacing: 0) {
                // 헤더: 앱 아이콘 + 이름 + (악보 표시)
                HStack(spacing: 8) {
                    Image(systemName: "music.note")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(cardGold)
                    Text("Musicon")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.5))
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
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .padding(.bottom, 14)

                // 메타: 키 · BPM · 박자
                if !metaParts.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(Array(metaParts.enumerated()), id: \.offset) { idx, part in
                            if idx > 0 {
                                Text("·")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.3))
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
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(2)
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
    SongShareCardView(song: Song(title: "벚꽃 엔딩", tempo: 130, key: "C", timeSignature: "4/4"))
        .frame(width: 600, height: 315)
}
