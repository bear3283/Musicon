//
//  SampleDataLoader.swift
//  Musicon
//
//  UI Test / 스크린샷 자동화용 샘플 데이터 시딩.
//  -UITestMode launch argument 가 켜져 있을 때만 호출됨.
//  실제 사용자 데이터에는 영향 없음 (in-memory 컨테이너 사용).
//

import Foundation
import SwiftData
import UIKit

@MainActor
enum SampleDataLoader {

    /// 모든 샘플 데이터를 주입. 기존 데이터가 있으면 skip.
    static func populateIfNeeded(_ context: ModelContext) {
        // 이미 데이터가 있는지 확인
        let existing = try? context.fetch(FetchDescriptor<Song>())
        guard (existing?.count ?? 0) == 0 else { return }

        let songs = makeSongs()
        for song in songs {
            context.insert(song)
        }

        let setlists = makeSetlists(from: songs)
        for setlist in setlists {
            context.insert(setlist)
        }

        try? context.save()
    }

    // MARK: - Songs

    private static func makeSongs() -> [Song] {
        let sheetMusic = generatePlaceholderSheetMusic()

        let configs: [(title: String, key: String, tempo: Int, ts: String, structure: [SectionType])] = [
            ("예수 우리 왕이여", "G",  130, "4/4", [.intro, .verse, .verse, .chorus, .chorus, .verse, .chorus, .chorus, .outro]),
            ("하늘 위에 주님 밖에", "Bb", 95, "4/4", [.intro, .verse, .chorus, .verse, .chorus, .bridge, .chorus, .outro]),
            ("아바 아버지", "E", 76, "4/4", [.verse, .verse, .chorus, .verse, .chorus, .chorus]),
            ("주 안에 있는 나에게", "A", 120, "4/4", [.intro, .verse, .chorus, .verse, .chorus, .bridge, .chorus]),
            ("은혜", "F", 65, "6/8", [.verse, .verse, .chorus, .chorus, .verse, .chorus, .chorus]),
            ("주님의 마음을 품으리", "C", 88, "4/4", [.intro, .verse, .chorus, .verse, .chorus]),
            ("나의 맘 받으소서", "D", 72, "4/4", [.verse, .chorus, .verse, .chorus, .bridge, .chorus])
        ]

        return configs.map { config in
            let song = Song(
                title: config.title,
                tempo: config.tempo,
                key: config.key,
                timeSignature: config.ts,
                sheetMusicImages: [sheetMusic]
            )
            var sections: [SongSection] = []
            for (idx, type) in config.structure.enumerated() {
                let section = SongSection(type: type, order: idx)
                section.song = song
                sections.append(section)
            }
            song.sections = sections
            return song
        }
    }

    // MARK: - Setlists

    private static func makeSetlists(from songs: [Song]) -> [Setlist] {
        let setlist = Setlist(
            title: "주일 예배",
            performanceDate: Date(),
            notes: "오전 11시 예배"
        )

        let selectedSongs = Array(songs.prefix(5))
        var items: [SetlistItem] = []
        for (idx, song) in selectedSongs.enumerated() {
            let item = SetlistItem(order: idx, cloneFrom: song)
            item.setlist = setlist
            items.append(item)
        }
        setlist.items = items

        let secondSetlist = Setlist(
            title: "수요 예배",
            performanceDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()),
            notes: nil
        )
        let secondSongs = Array(songs.suffix(3))
        var secondItems: [SetlistItem] = []
        for (idx, song) in secondSongs.enumerated() {
            let item = SetlistItem(order: idx, cloneFrom: song)
            item.setlist = secondSetlist
            secondItems.append(item)
        }
        secondSetlist.items = secondItems

        return [setlist, secondSetlist]
    }

    // MARK: - Placeholder Sheet Music

    /// 5선 보표 + 음표 모티프의 placeholder 악보 이미지 (스크린샷용)
    private static func generatePlaceholderSheetMusic() -> Data {
        let size = CGSize(width: 800, height: 1100)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            // 흰 배경
            cg.setFillColor(UIColor.white.cgColor)
            cg.fill(CGRect(origin: .zero, size: size))

            // 제목 영역
            let title = "Sample Sheet Music"
            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 28, weight: .bold),
                .foregroundColor: UIColor.black
            ]
            title.draw(at: CGPoint(x: 40, y: 40), withAttributes: titleAttr)

            // 5선 보표 4세트
            cg.setStrokeColor(UIColor.black.cgColor)
            cg.setLineWidth(1.2)
            let staffSpacing: CGFloat = 12
            let setSpacing: CGFloat = 180
            for s in 0..<4 {
                let baseY = 140 + CGFloat(s) * setSpacing
                for line in 0..<5 {
                    let y = baseY + CGFloat(line) * staffSpacing
                    cg.move(to: CGPoint(x: 50, y: y))
                    cg.addLine(to: CGPoint(x: size.width - 50, y: y))
                }
                cg.strokePath()

                // 마디줄
                for bar in 0...4 {
                    let x = 50 + CGFloat(bar) * (size.width - 100) / 4
                    cg.move(to: CGPoint(x: x, y: baseY))
                    cg.addLine(to: CGPoint(x: x, y: baseY + staffSpacing * 4))
                }
                cg.strokePath()
            }

            // 음표 모티프 (실제 음표는 아니지만 시각적 채움)
            cg.setFillColor(UIColor.black.cgColor)
            for s in 0..<4 {
                let baseY = 140 + CGFloat(s) * setSpacing + staffSpacing * 2
                for n in 0..<8 {
                    let x = 80 + CGFloat(n) * 85
                    let yOffset = CGFloat(((n * 7) % 5 - 2)) * staffSpacing * 0.5
                    let noteRect = CGRect(x: x, y: baseY + yOffset - 4, width: 9, height: 7)
                    cg.fillEllipse(in: noteRect)
                    // stem
                    cg.setStrokeColor(UIColor.black.cgColor)
                    cg.setLineWidth(1.0)
                    cg.move(to: CGPoint(x: noteRect.maxX, y: noteRect.midY))
                    cg.addLine(to: CGPoint(x: noteRect.maxX, y: noteRect.midY - 28))
                    cg.strokePath()
                }
            }
        }
        return image.pngData() ?? Data()
    }
}
