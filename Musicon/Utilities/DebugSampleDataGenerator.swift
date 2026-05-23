//
//  DebugSampleDataGenerator.swift
//  Musicon
//
//  DEBUG 전용: 선택한 언어로 샘플 곡/콘티를 생성 (App Store 스크린샷 촬영용).
//  태그·폴더·유튜브 링크를 다양하게 포함한다.
//  생성한 객체의 UUID를 UserDefaults 에 추적해, 사용자의 실제 데이터는 건드리지 않고
//  생성분만 안전하게 삭제/재생성한다.
//  ⚠️ 실 저장소(CloudKit 동기화)에 기록되므로 시뮬레이터 촬영용으로만 사용할 것.
//  릴리스 빌드에는 포함되지 않는다 (#if DEBUG).
//

#if DEBUG
import Foundation
import SwiftData
import UIKit
import PencilKit

@MainActor
enum DebugSampleDataGenerator {

    // MARK: - 추적 키 (생성분만 안전 삭제)

    private static let songIDsKey    = "debugSample.songIDs"
    private static let setlistIDsKey = "debugSample.setlistIDs"
    private static let tagIDsKey     = "debugSample.tagIDs"
    private static let folderIDsKey  = "debugSample.folderIDs"

    // MARK: - 공개 API

    /// 현재 선택 언어로 샘플 데이터를 생성. 이전에 생성한 디버그 데이터는 먼저 삭제한다.
    static func generate(language: DebugLanguage, context: ModelContext) {
        clear(context: context)

        let content = SampleContent.forLanguage(language)
        let sheet = SampleDataLoader.generatePlaceholderSheetMusic()

        // 1) 폴더
        let folders = content.folderNames.enumerated().map { idx, name -> Folder in
            let f = Folder(name: name, iconName: folderIcons[idx % folderIcons.count],
                           colorHex: paletteHex[idx % paletteHex.count])
            f.sortOrder = idx
            context.insert(f)
            return f
        }

        // 2) 태그
        let tags = content.tagNames.enumerated().map { idx, name -> Tag in
            let t = Tag(name: name, colorHex: paletteHex[(idx + 2) % paletteHex.count])
            context.insert(t)
            return t
        }

        // 3) 곡 (구조 + 태그 + 폴더 + 유튜브 다양하게)
        let songs = content.songs.enumerated().map { idx, cfg -> Song in
            let song = Song(
                title: cfg.title,
                tempo: cfg.tempo,
                key: cfg.key,
                timeSignature: cfg.timeSignature,
                youtubeLink: cfg.youtube,
                sheetMusicImages: idx % 4 == 3 ? [] : [sheet]   // 일부는 악보 없이 (다양성)
            )
            // 구조
            let structure = structures[idx % structures.count]
            song.sections = structure.enumerated().map { sIdx, type in
                let s = SongSection(type: type, order: sIdx)
                s.song = song
                return s
            }
            // 태그: 1~2개 순환 배정
            var assigned: [Tag] = [tags[idx % tags.count]]
            if idx % 3 == 0 { assigned.append(tags[(idx + 2) % tags.count]) }
            song.tags = assigned
            // 폴더: 일부만 배정 (다양성)
            if idx % 5 != 4 {
                song.folder = folders[idx % folders.count]
            }
            song.isFavorite = (idx % 4 == 0)
            context.insert(song)
            return song
        }

        // 3-b) 쇼케이스: 첫 곡에 구조 핀 + 코드 핀 + 필기를 미리 배치 (악보 공연 모드 스크린샷용)
        // 콘티 1번이 이 곡(index 0)을 포함하므로, clone 시 핀/필기가 콘티 항목으로 복사됨.
        if let showcase = songs.first, !showcase.sheetMusicImages.isEmpty {
            decorateShowcase(showcase)
        }

        // 4) 콘티 (곡을 클론해 항목 구성 + 태그/폴더)
        let setlists = content.setlists.enumerated().map { idx, cfg -> Setlist in
            let setlist = Setlist(
                title: cfg.title,
                performanceDate: Calendar.current.date(byAdding: .day, value: cfg.dayOffset, to: Date()),
                notes: cfg.notes
            )
            let chosen = cfg.songIndices.compactMap { songs.indices.contains($0) ? songs[$0] : nil }
            setlist.items = chosen.enumerated().map { order, song in
                let item = SetlistItem(order: order, cloneFrom: song)
                item.setlist = setlist
                return item
            }
            setlist.tags = [tags[idx % tags.count]]
            setlist.folder = folders[idx % folders.count]
            setlist.isFavorite = (idx == 0)
            context.insert(setlist)
            return setlist
        }

        try? context.save()

        // 추적 저장
        store(songs.map(\.id),    key: songIDsKey)
        store(setlists.map(\.id), key: setlistIDsKey)
        store(tags.map(\.id),     key: tagIDsKey)
        store(folders.map(\.id),  key: folderIDsKey)
    }

    // MARK: - 쇼케이스 핀/필기 (악보 공연 모드 강조용)

    /// 첫 곡의 1번 악보 이미지에 구조 핀·코드 핀·필기를 배치.
    /// 좌표는 모두 0~1 정규화 (이미지 크기 무관).
    private static func decorateShowcase(_ song: Song) {
        // 구조 핀 (V / C / B) — 좌측에 섹션 표시
        song.sectionPins = [
            SectionPin(imageIndex: 0, label: "V", colorHex: "#3B82F6", normalizedX: 0.07, normalizedY: 0.16),
            SectionPin(imageIndex: 0, label: "C", colorHex: "#D9A521", normalizedX: 0.07, normalizedY: 0.40),
            SectionPin(imageIndex: 0, label: "B", colorHex: "#EF4444", normalizedX: 0.07, normalizedY: 0.64)
        ]
        // 코드 핀 — 보표 위 코드 표시
        song.chordPins = [
            ChordPin(imageIndex: 0, chords: ["G"],       normalizedX: 0.22, normalizedY: 0.13),
            ChordPin(imageIndex: 0, chords: ["C", "Am"], normalizedX: 0.52, normalizedY: 0.37),
            ChordPin(imageIndex: 0, chords: ["D", "D/F#"], normalizedX: 0.78, normalizedY: 0.37)
        ]
        // 필기 — 빨간 펜으로 강조 (원 + 밑줄)
        let canvas = CGSize(width: 400, height: 550)   // 악보(800×1100)와 동일 비율 기준
        song.setAnnotationCanvasSize(canvas, forImageIndex: 0)
        song.setAnnotation(makeShowcaseAnnotation(in: canvas), forImageIndex: 0)
    }

    /// 강조용 PKDrawing 생성 (원형 + 밑줄). 캔버스 좌표계는 `canvas` 기준.
    private static func makeShowcaseAnnotation(in canvas: CGSize) -> PKDrawing {
        let ink = PKInk(.pen, color: UIColor.systemRed.withAlphaComponent(0.9))

        func makeStroke(_ points: [CGPoint]) -> PKStroke {
            let strokePoints = points.enumerated().map { i, p in
                PKStrokePoint(location: p,
                              timeOffset: TimeInterval(i) * 0.02,
                              size: CGSize(width: 5, height: 5),
                              opacity: 1, force: 1, azimuth: 0, altitude: .pi / 2)
            }
            return PKStroke(ink: ink, path: PKStrokePath(controlPoints: strokePoints, creationDate: Date()))
        }

        // 코드 핀(0.52, 0.37) 부근을 둥글게 강조
        let cx = canvas.width * 0.52, cy = canvas.height * 0.37, r = canvas.width * 0.12
        let circle = (0...24).map { i -> CGPoint in
            let a = Double(i) / 24 * 2 * .pi
            return CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r * 0.7)
        }
        // 하단 보표 밑줄
        let underline = [
            CGPoint(x: canvas.width * 0.15, y: canvas.height * 0.60),
            CGPoint(x: canvas.width * 0.45, y: canvas.height * 0.605),
            CGPoint(x: canvas.width * 0.78, y: canvas.height * 0.60)
        ]
        return PKDrawing(strokes: [makeStroke(circle), makeStroke(underline)])
    }

    /// 이전에 생성한 디버그 샘플 데이터만 삭제 (사용자 실제 데이터는 보존).
    static func clear(context: ModelContext) {
        deleteTracked(FetchDescriptor<Setlist>(), ids: tracked(setlistIDsKey), context: context)
        deleteTracked(FetchDescriptor<Song>(),    ids: tracked(songIDsKey),    context: context)
        deleteTracked(FetchDescriptor<Tag>(),     ids: tracked(tagIDsKey),     context: context)
        deleteTracked(FetchDescriptor<Folder>(),  ids: tracked(folderIDsKey),  context: context)
        try? context.save()

        for key in [songIDsKey, setlistIDsKey, tagIDsKey, folderIDsKey] {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    /// 추적된 디버그 데이터가 존재하는지 여부 (버튼 활성/비활성용)
    static var hasGeneratedData: Bool {
        !tracked(songIDsKey).isEmpty || !tracked(setlistIDsKey).isEmpty
    }

    // MARK: - 삭제 헬퍼

    private static func deleteTracked<T: PersistentModel>(
        _ descriptor: FetchDescriptor<T>, ids: Set<UUID>, context: ModelContext
    ) where T: HasUUID {
        guard !ids.isEmpty, let all = try? context.fetch(descriptor) else { return }
        for object in all where ids.contains(object.uuid) {
            context.delete(object)
        }
    }

    // MARK: - 추적 저장/조회

    private static func store(_ ids: [UUID], key: String) {
        UserDefaults.standard.set(ids.map(\.uuidString), forKey: key)
    }

    private static func tracked(_ key: String) -> Set<UUID> {
        let strings = UserDefaults.standard.stringArray(forKey: key) ?? []
        return Set(strings.compactMap(UUID.init(uuidString:)))
    }

    // MARK: - 스타일 상수

    private static let paletteHex = ["#D9A521", "#3B82F6", "#10B981", "#EF4444", "#8B5CF6", "#F59E0B"]
    private static let folderIcons = ["folder.fill", "music.note.house.fill", "star.fill", "calendar"]

    /// 곡 구조 다양화용 (순환 사용)
    private static let structures: [[SectionType]] = [
        [.intro, .verse, .verse, .chorus, .chorus, .verse, .chorus, .chorus, .outro],
        [.intro, .verse, .chorus, .verse, .chorus, .bridge, .chorus, .outro],
        [.verse, .verse, .chorus, .verse, .chorus, .chorus],
        [.intro, .verse, .preChorus, .chorus, .verse, .preChorus, .chorus, .bridge, .chorus],
        [.verse, .chorus, .verse, .chorus, .bridge, .chorus]
    ]
}

// MARK: - UUID 추출 프로토콜 (모델 공통 id)

protocol HasUUID { var uuid: UUID { get } }
extension Song:    HasUUID { var uuid: UUID { id } }
extension Setlist: HasUUID { var uuid: UUID { id } }
extension Tag:     HasUUID { var uuid: UUID { id } }
extension Folder:  HasUUID { var uuid: UUID { id } }

// MARK: - 언어별 샘플 콘텐츠

private struct SampleContent {
    struct SongConfig {
        let title: String
        let key: String
        let tempo: Int
        let timeSignature: String
        let youtube: String?
    }
    struct SetlistConfig {
        let title: String
        let notes: String?
        let dayOffset: Int
        let songIndices: [Int]
    }

    let songs: [SongConfig]
    let tagNames: [String]
    let folderNames: [String]
    let setlists: [SetlistConfig]

    static func forLanguage(_ language: DebugLanguage) -> SampleContent {
        switch language {
        case .korean:       return korean
        case .english:      return english
        case .spanish:      return spanish
        case .portugueseBR: return portuguese
        }
    }

    // 유튜브: 표시 검증용 플레이스홀더 watch URL (영상 일치는 보장 안 함)
    private static func yt(_ id: String) -> String { "https://www.youtube.com/watch?v=\(id)" }

    // MARK: 한국어
    static let korean = SampleContent(
        songs: [
            .init(title: "예수 우리 왕이여",     key: "G",  tempo: 130, timeSignature: "4/4", youtube: yt("dQw4w9WgXcQ")),
            .init(title: "하늘 위에 주님 밖에",   key: "Bb", tempo: 95,  timeSignature: "4/4", youtube: nil),
            .init(title: "아바 아버지",          key: "E",  tempo: 76,  timeSignature: "4/4", youtube: yt("kxopViU98Xo")),
            .init(title: "주 안에 있는 나에게",   key: "A",  tempo: 120, timeSignature: "4/4", youtube: nil),
            .init(title: "은혜",                key: "F",  tempo: 65,  timeSignature: "6/8", youtube: yt("hT_nvWreIhg")),
            .init(title: "주님의 마음을 품으리",  key: "C",  tempo: 88,  timeSignature: "4/4", youtube: nil),
            .init(title: "나의 맘 받으소서",     key: "D",  tempo: 72,  timeSignature: "4/4", youtube: yt("9bZkp7q19f0")),
            .init(title: "마라나타",            key: "A",  tempo: 140, timeSignature: "4/4", youtube: nil),
            .init(title: "십자가",              key: "G",  tempo: 70,  timeSignature: "4/4", youtube: yt("3JZ_D3ELwOQ")),
            .init(title: "주께 가오니",          key: "D",  tempo: 68,  timeSignature: "4/4", youtube: nil)
        ],
        tagNames: ["빠른곡", "느린곡", "경배", "찬양", "오프닝"],
        folderNames: ["주일 예배", "수요 예배", "청년부"],
        setlists: [
            .init(title: "주일 오전 예배", notes: "오전 11시 예배", dayOffset: 0, songIndices: [0, 1, 4, 5, 6]),
            .init(title: "청년 예배",     notes: "금요 저녁 8시",  dayOffset: 5, songIndices: [7, 8, 9, 2])
        ]
    )

    // MARK: English
    static let english = SampleContent(
        songs: [
            .init(title: "Amazing Grace",        key: "G", tempo: 70, timeSignature: "3/4", youtube: yt("CDdvReNKKuk")),
            .init(title: "How Great Is Our God",  key: "A", tempo: 80, timeSignature: "4/4", youtube: nil),
            .init(title: "10,000 Reasons",        key: "G", tempo: 73, timeSignature: "4/4", youtube: yt("DXDGE_lRI0E")),
            .init(title: "Oceans",                key: "D", tempo: 70, timeSignature: "4/4", youtube: nil),
            .init(title: "What a Beautiful Name",  key: "D", tempo: 68, timeSignature: "4/4", youtube: yt("nQWFzMvCfLE")),
            .init(title: "Goodness of God",       key: "A", tempo: 78, timeSignature: "4/4", youtube: nil),
            .init(title: "Build My Life",         key: "E", tempo: 70, timeSignature: "4/4", youtube: yt("uw0Bd5gJZjA")),
            .init(title: "King of Kings",         key: "D", tempo: 72, timeSignature: "4/4", youtube: nil),
            .init(title: "Reckless Love",         key: "B", tempo: 68, timeSignature: "4/4", youtube: yt("Sc6SSHuZvQE")),
            .init(title: "Cornerstone",           key: "C", tempo: 72, timeSignature: "4/4", youtube: nil)
        ],
        tagNames: ["Fast", "Slow", "Worship", "Praise", "Opening"],
        folderNames: ["Sunday Service", "Midweek", "Youth"],
        setlists: [
            .init(title: "Sunday Morning", notes: "11 AM Service",    dayOffset: 0, songIndices: [0, 1, 4, 5, 6]),
            .init(title: "Youth Night",    notes: "Friday 8 PM",      dayOffset: 5, songIndices: [7, 8, 9, 2])
        ]
    )

    // MARK: Español
    static let spanish = SampleContent(
        songs: [
            .init(title: "Cuán Grande Es Dios",    key: "A",  tempo: 80, timeSignature: "4/4", youtube: yt("RH4Wh6BUTzc")),
            .init(title: "Océanos",                key: "D",  tempo: 70, timeSignature: "4/4", youtube: nil),
            .init(title: "Renuévame",              key: "F",  tempo: 72, timeSignature: "4/4", youtube: yt("9bZkp7q19f0")),
            .init(title: "Tu Fidelidad",           key: "G",  tempo: 75, timeSignature: "4/4", youtube: nil),
            .init(title: "Digno Es el Cordero",    key: "C",  tempo: 72, timeSignature: "4/4", youtube: yt("hT_nvWreIhg")),
            .init(title: "Al Que Está Sentado",    key: "D",  tempo: 78, timeSignature: "4/4", youtube: nil),
            .init(title: "Grande Es Tu Fidelidad",  key: "Eb", tempo: 68, timeSignature: "3/4", youtube: yt("kxopViU98Xo")),
            .init(title: "Cristo Basta",           key: "A",  tempo: 74, timeSignature: "4/4", youtube: nil),
            .init(title: "Hosanna",                key: "E",  tempo: 80, timeSignature: "4/4", youtube: yt("3JZ_D3ELwOQ")),
            .init(title: "Tu Amor No Tiene Fin",    key: "G",  tempo: 72, timeSignature: "4/4", youtube: nil)
        ],
        tagNames: ["Rápido", "Lento", "Adoración", "Alabanza", "Apertura"],
        folderNames: ["Servicio Dominical", "Entre Semana", "Jóvenes"],
        setlists: [
            .init(title: "Servicio Dominical", notes: "Servicio 11 AM",  dayOffset: 0, songIndices: [0, 1, 4, 5, 6]),
            .init(title: "Noche de Jóvenes",   notes: "Viernes 8 PM",    dayOffset: 5, songIndices: [7, 8, 9, 2])
        ]
    )

    // MARK: Português (BR)
    static let portuguese = SampleContent(
        songs: [
            .init(title: "Quão Grande É o Meu Deus", key: "A", tempo: 80, timeSignature: "4/4", youtube: yt("RH4Wh6BUTzc")),
            .init(title: "Oceanos",                  key: "D", tempo: 70, timeSignature: "4/4", youtube: nil),
            .init(title: "Bondade de Deus",          key: "A", tempo: 78, timeSignature: "4/4", youtube: yt("nQWFzMvCfLE")),
            .init(title: "Ousado Amor",              key: "B", tempo: 68, timeSignature: "4/4", youtube: nil),
            .init(title: "A Ti a Glória",            key: "G", tempo: 72, timeSignature: "4/4", youtube: yt("uw0Bd5gJZjA")),
            .init(title: "Teu Santo Nome",           key: "D", tempo: 70, timeSignature: "4/4", youtube: nil),
            .init(title: "Lugar Secreto",            key: "C", tempo: 66, timeSignature: "6/8", youtube: yt("Sc6SSHuZvQE")),
            .init(title: "Deus de Promessas",        key: "E", tempo: 75, timeSignature: "4/4", youtube: nil),
            .init(title: "Tua Graça Me Basta",       key: "G", tempo: 72, timeSignature: "4/4", youtube: yt("DXDGE_lRI0E")),
            .init(title: "Santo Espírito",           key: "D", tempo: 74, timeSignature: "4/4", youtube: nil)
        ],
        tagNames: ["Rápido", "Lento", "Adoração", "Louvor", "Abertura"],
        folderNames: ["Culto de Domingo", "Meio de Semana", "Jovens"],
        setlists: [
            .init(title: "Culto de Domingo", notes: "Culto das 11h",  dayOffset: 0, songIndices: [0, 1, 4, 5, 6]),
            .init(title: "Noite de Jovens",  notes: "Sexta 20h",      dayOffset: 5, songIndices: [7, 8, 9, 2])
        ]
    )
}
#endif
