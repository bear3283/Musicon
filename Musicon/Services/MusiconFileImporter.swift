//
//  MusiconFileImporter.swift
//  Musicon
//
//  안드로이드 콘티곰(또는 iOS)이 만든 `.musicon` 파일 가져오기.
//  형식은 MusiconFileExporter / 안드로이드 MusiconImporter와 동일.
//
//  가져오기 정책 — 안드로이드와 같게:
//  - 기존 곡·콘티를 덮어쓰지 않고 **새 항목으로 추가**한다(새 UUID). 같은 이름이 있으면 " (1)", " (2)"를 붙인다.
//  - 콘티 항목은 같은 파일 안의 곡에 연결하고, 곡 정보가 없으면 항목 정보와 images/{originalSongId}/ 악보로 곡을 새로 만든다.
//  - 안드로이드 ZipOutputStream은 DEFLATE 압축 + 데이터 디스크립터를 쓰므로 크기는 중앙 디렉터리에서 읽는다.
//

import Foundation
import SwiftData
import Compression
import UniformTypeIdentifiers

extension UTType {
    /// `.musicon` (Info.plist UTExportedTypeDeclarations와 같은 식별자)
    static let musiconFile = UTType(exportedAs: "com.bear3745.Musicon.musicon", conformingTo: .zip)
}

enum MusiconFileImporter {

    struct Summary {
        var songTitles: [String] = []
        var setlistTitles: [String] = []
        var songCount: Int { songTitles.count }
        var setlistCount: Int { setlistTitles.count }
    }

    enum ImportError: LocalizedError {
        case unreadable
        case notMusiconFile
        case empty

        var errorDescription: String? {
            switch self {
            case .unreadable:     return LocalizedString.importMusiconUnreadable.localized
            case .notMusiconFile: return LocalizedString.importMusiconInvalid.localized
            case .empty:          return LocalizedString.importMusiconEmpty.localized
            }
        }
    }

    // MARK: - Public

    /// 파일 URL(공유 시트·파일 앱·fileImporter)에서 가져와 개인 라이브러리에 추가.
    @MainActor
    static func importFile(at url: URL, into context: ModelContext) throws -> Summary {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw ImportError.unreadable }
        return try importData(data, into: context)
    }

    @MainActor
    static func importData(_ data: Data, into context: ModelContext) throws -> Summary {
        let entries: [String: Data]
        do { entries = try ZipReader.read(data) } catch { throw ImportError.notMusiconFile }

        let decoder = JSONDecoder()
        var songDTOs: [SongDTO] = []
        var singleSongID: String?
        if let d = entries["song.json"], let s = try? decoder.decode(SongDTO.self, from: d) {
            songDTOs.append(s); singleSongID = s.id
        }
        if let d = entries["songs.json"], let w = try? decoder.decode(SongsWrapper.self, from: d) {
            songDTOs.append(contentsOf: w.songs)
        }
        var setlistDTOs: [SetlistDTO] = []
        if let d = entries["setlist.json"], let s = try? decoder.decode(SetlistDTO.self, from: d) {
            setlistDTOs.append(s)
        }
        if let d = entries["setlists.json"], let w = try? decoder.decode(SetlistsWrapper.self, from: d) {
            setlistDTOs.append(contentsOf: w.setlists)
        }
        guard !songDTOs.isEmpty || !setlistDTOs.isEmpty else {
            throw entries.keys.contains(where: { $0.hasSuffix(".json") }) ? ImportError.empty : ImportError.notMusiconFile
        }

        var songNames = TitleDeduper(existing: ((try? context.fetch(FetchDescriptor<Song>())) ?? []).map(\.title))
        var setlistNames = TitleDeduper(existing: ((try? context.fetch(FetchDescriptor<Setlist>())) ?? []).map(\.title))
        var summary = Summary()

        // 1) 곡 — 파일 속 ID(대소문자 무시) → 새로 만든 Song
        var songByFileID: [String: Song] = [:]
        for dto in songDTOs {
            var images = images(for: dto.id, in: entries)
            if images.isEmpty, dto.id == singleSongID { images = defaultImages(in: entries) }
            let song = Song(
                title: songNames.unique(dto.title),
                createdAt: date(dto.createdAt),
                updatedAt: Date(),
                tempo: dto.tempo,
                key: dto.key,
                timeSignature: dto.timeSignature,
                youtubeLink: dto.youtubeLink,
                sheetMusicImages: images
            )
            song.notes = dto.notes
            song.isFavorite = dto.isFavorite
            context.insert(song)
            song.sections = dto.sections.sorted { $0.order < $1.order }.enumerated().map { idx, s in
                let section = SongSection(type: sectionType(s.type), order: idx,
                                          customLabel: s.customLabel, customName: s.customName)
                context.insert(section)
                return section
            }
            songByFileID[dto.id.lowercased()] = song
            summary.songTitles.append(song.title)
        }

        // 2) 콘티
        for dto in setlistDTOs {
            let setlist = Setlist(
                title: setlistNames.unique(dto.title),
                createdAt: date(dto.createdAt),
                updatedAt: Date(),
                performanceDate: dto.performanceDate.map(date),
                notes: dto.notes
            )
            setlist.isFavorite = dto.isFavorite
            context.insert(setlist)

            var items: [SetlistItem] = []
            for (idx, itemDTO) in dto.items.sorted(by: { $0.order < $1.order }).enumerated() {
                let songKey = itemDTO.originalSongId.lowercased()
                // 원곡이 파일에 없으면 항목 정보 + 그 ID 폴더의 악보로 곡을 새로 만든다(안드로이드 importer와 동일)
                let song: Song = songByFileID[songKey] ?? {
                    let made = Song(
                        title: songNames.unique(itemDTO.title),
                        tempo: itemDTO.tempo,
                        key: itemDTO.key,
                        timeSignature: itemDTO.timeSignature,
                        youtubeLink: itemDTO.youtubeLink,
                        sheetMusicImages: images(for: itemDTO.originalSongId, in: entries)
                    )
                    context.insert(made)
                    made.sections = itemDTO.sections.sorted { $0.order < $1.order }.enumerated().map { i, s in
                        let sec = SongSection(type: sectionType(s.type), order: i,
                                              customLabel: s.customLabel, customName: s.customName)
                        context.insert(sec)
                        return sec
                    }
                    songByFileID[songKey] = made
                    summary.songTitles.append(made.title)
                    return made
                }()

                let item = SetlistItem(
                    order: idx,
                    originalSong: song,
                    title: itemDTO.title,
                    key: itemDTO.key,
                    tempo: itemDTO.tempo,
                    timeSignature: itemDTO.timeSignature,
                    notes: itemDTO.notes,
                    youtubeLink: itemDTO.youtubeLink,
                    sheetMusicImages: song.sheetMusicImages   // iOS 콘티 항목은 악보를 복사해 들고 있다
                )
                context.insert(item)
                let sectionSource = itemDTO.sections.isEmpty
                    ? (song.sections ?? []).sorted { $0.order < $1.order }.map {
                        SectionDTO(id: "", type: MusiconFileExporter.androidSectionType($0.type),
                                   customLabel: $0.customLabel, customName: $0.customName, order: $0.order)
                      }
                    : itemDTO.sections.sorted { $0.order < $1.order }
                item.sections = sectionSource.enumerated().map { i, s in
                    let sec = SetlistItemSection(type: sectionType(s.type), order: i,
                                                 customLabel: s.customLabel, customName: s.customName)
                    context.insert(sec)
                    return sec
                }
                items.append(item)
            }
            setlist.items = items
            summary.setlistTitles.append(setlist.title)
        }

        // 저장 실패 시 이번에 넣은 항목을 되돌려 '반쯤 가져온' 상태가 자동 저장으로 남지 않게 한다
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return summary
    }

    // MARK: - DTO (안드로이드와 같은 키. 없는 키는 nil 허용)

    private struct SongsWrapper: Decodable { let songs: [SongDTO] }
    private struct SetlistsWrapper: Decodable { let setlists: [SetlistDTO] }

    struct SectionDTO: Decodable {
        let id: String
        let type: String
        let customLabel: String?
        let customName: String?
        let order: Int
    }

    private struct SongDTO: Decodable {
        let id: String
        let title: String
        let tempo: Int?
        let key: String?
        let timeSignature: String?
        let notes: String?
        let youtubeLink: String?
        let isFavorite: Bool
        let sections: [SectionDTO]
        let createdAt: Int64

        enum CodingKeys: String, CodingKey { case id, title, tempo, key, timeSignature, notes, youtubeLink, isFavorite, sections, createdAt }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            id = try c.decode(String.self, forKey: .id)
            title = try c.decode(String.self, forKey: .title)
            tempo = try c.decodeIfPresent(Int.self, forKey: .tempo)
            key = try c.decodeIfPresent(String.self, forKey: .key)
            timeSignature = try c.decodeIfPresent(String.self, forKey: .timeSignature)
            notes = try c.decodeIfPresent(String.self, forKey: .notes)
            youtubeLink = try c.decodeIfPresent(String.self, forKey: .youtubeLink)
            isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
            sections = try c.decodeIfPresent([SectionDTO].self, forKey: .sections) ?? []
            createdAt = try c.decodeIfPresent(Int64.self, forKey: .createdAt) ?? MusiconFileExporter.millis(Date())
        }
    }

    private struct SetlistItemDTO: Decodable {
        let originalSongId: String
        let title: String
        let tempo: Int?
        let key: String?
        let timeSignature: String?
        let notes: String?
        let youtubeLink: String?
        let order: Int
        let sections: [SectionDTO]

        enum CodingKeys: String, CodingKey { case originalSongId, title, tempo, key, timeSignature, notes, youtubeLink, order, sections }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            originalSongId = try c.decode(String.self, forKey: .originalSongId)
            title = try c.decode(String.self, forKey: .title)
            tempo = try c.decodeIfPresent(Int.self, forKey: .tempo)
            key = try c.decodeIfPresent(String.self, forKey: .key)
            timeSignature = try c.decodeIfPresent(String.self, forKey: .timeSignature)
            notes = try c.decodeIfPresent(String.self, forKey: .notes)
            youtubeLink = try c.decodeIfPresent(String.self, forKey: .youtubeLink)
            order = try c.decodeIfPresent(Int.self, forKey: .order) ?? 0
            sections = try c.decodeIfPresent([SectionDTO].self, forKey: .sections) ?? []
        }
    }

    private struct SetlistDTO: Decodable {
        let title: String
        let notes: String?
        let performanceDate: Int64?
        let isFavorite: Bool
        let items: [SetlistItemDTO]
        let createdAt: Int64

        enum CodingKeys: String, CodingKey { case title, notes, performanceDate, isFavorite, items, createdAt }
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            title = try c.decode(String.self, forKey: .title)
            notes = try c.decodeIfPresent(String.self, forKey: .notes)
            performanceDate = try c.decodeIfPresent(Int64.self, forKey: .performanceDate)
            isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
            items = try c.decodeIfPresent([SetlistItemDTO].self, forKey: .items) ?? []
            createdAt = try c.decodeIfPresent(Int64.self, forKey: .createdAt) ?? MusiconFileExporter.millis(Date())
        }
    }

    // MARK: - Helpers

    /// 안드로이드 enum 이름(VERSE…) → iOS SectionType. iOS가 내보낸 Tag는 CUSTOM+이름이라 custom으로 들어온다.
    static func sectionType(_ raw: String) -> SectionType {
        switch raw.uppercased() {
        case "VERSE":        return .verse
        case "CHORUS":       return .chorus
        case "PRE_CHORUS":   return .preChorus
        case "BRIDGE":       return .bridge
        case "INTRO":        return .intro
        case "OUTRO":        return .outro
        case "INSTRUMENTAL": return .instrumental
        case "TAG":          return .tag
        default:             return .custom
        }
    }

    private static func date(_ millis: Int64) -> Date {
        Date(timeIntervalSince1970: TimeInterval(millis) / 1000)
    }

    /// images/{id}/sheet_0.jpg … 0부터 연속으로(안드로이드와 동일). ID 대소문자는 무시.
    private static func images(for id: String, in entries: [String: Data]) -> [Data] {
        for candidate in [id, id.lowercased(), id.uppercased()] {
            var out: [Data] = []
            while let d = entries["images/\(candidate)/sheet_\(out.count).jpg"] { out.append(d) }
            if !out.isEmpty { return out }
        }
        return []
    }

    private static func defaultImages(in entries: [String: Data]) -> [Data] {
        var out: [Data] = []
        while let d = entries["images/sheet_\(out.count).jpg"] { out.append(d) }
        return out
    }

    /// 같은 이름이 있으면 " (1)", " (2)" — 안드로이드 가져오기와 같은 규칙.
    private struct TitleDeduper {
        var used: Set<String>
        init(existing: [String]) { used = Set(existing) }
        mutating func unique(_ title: String) -> String {
            var candidate = title
            var n = 1
            while used.contains(candidate) { candidate = "\(title) (\(n))"; n += 1 }
            used.insert(candidate)
            return candidate
        }
    }
}

// MARK: - ZIP reader (STORED + DEFLATE)

enum ZipReader {
    enum ZipError: Error { case invalid, unsupported, tooLarge }

    /// 비정상 파일 방어 — 항목 하나 200MB, 전체 1GB(악보 수백 장 백업도 충분)
    static let maxEntrySize = 200 * 1024 * 1024
    static let maxTotalSize = 1024 * 1024 * 1024

    /// 중앙 디렉터리를 기준으로 모든 파일 항목을 읽는다(데이터 디스크립터를 쓰는 ZIP도 크기를 정확히 얻기 위해).
    static func read(_ data: Data) throws -> [String: Data] {
        let bytes = [UInt8](data)
        guard bytes.count >= 22 else { throw ZipError.invalid }

        // End of central directory: 끝에서 거꾸로 서명 탐색(주석 최대 64KB)
        var eocd = -1
        var i = bytes.count - 22
        let lower = max(0, bytes.count - 22 - 65_535)
        while i >= lower {
            if le32(bytes, i) == 0x06054B50 { eocd = i; break }
            i -= 1
        }
        guard eocd >= 0 else { throw ZipError.invalid }
        let count = Int(le16(bytes, eocd + 10))
        var p = Int(le32(bytes, eocd + 16))

        var out: [String: Data] = [:]
        var total = 0
        for _ in 0..<count {
            guard p + 46 <= bytes.count, le32(bytes, p) == 0x02014B50 else { throw ZipError.invalid }
            let method = le16(bytes, p + 10)
            let compSize = Int(le32(bytes, p + 20))
            let rawSize = Int(le32(bytes, p + 24))
            let nameLen = Int(le16(bytes, p + 28))
            let extraLen = Int(le16(bytes, p + 30))
            let commentLen = Int(le16(bytes, p + 32))
            let localOffset = Int(le32(bytes, p + 42))
            guard p + 46 + nameLen <= bytes.count else { throw ZipError.invalid }
            let name = String(decoding: bytes[(p + 46)..<(p + 46 + nameLen)], as: UTF8.self)
            p += 46 + nameLen + extraLen + commentLen

            if name.hasSuffix("/") { continue }
            guard rawSize <= maxEntrySize, compSize <= maxEntrySize else { throw ZipError.tooLarge }
            total += rawSize
            guard total <= maxTotalSize else { throw ZipError.tooLarge }
            guard localOffset + 30 <= bytes.count, le32(bytes, localOffset) == 0x04034B50 else { throw ZipError.invalid }
            let start = localOffset + 30 + Int(le16(bytes, localOffset + 26)) + Int(le16(bytes, localOffset + 28))
            guard start + compSize <= bytes.count else { throw ZipError.invalid }
            let payload = Data(bytes[start..<(start + compSize)])

            switch method {
            case 0: out[name] = payload
            case 8: out[name] = try inflate(payload, expectedSize: rawSize)
            default: throw ZipError.unsupported
            }
        }
        return out
    }

    /// Raw DEFLATE 해제 — Compression의 COMPRESSION_ZLIB는 헤더 없는 raw deflate(RFC 1951)를 다룬다.
    private static func inflate(_ input: Data, expectedSize: Int) throws -> Data {
        if expectedSize == 0 { return Data() }
        let capacity = expectedSize
        var output = Data(count: capacity)
        let written = output.withUnsafeMutableBytes { dst in
            input.withUnsafeBytes { src in
                compression_decode_buffer(
                    dst.bindMemory(to: UInt8.self).baseAddress!, capacity,
                    src.bindMemory(to: UInt8.self).baseAddress!, input.count,
                    nil, COMPRESSION_ZLIB)
            }
        }
        guard written == expectedSize else { throw ZipError.invalid }
        return output
    }

    private static func le16(_ b: [UInt8], _ o: Int) -> UInt16 { UInt16(b[o]) | UInt16(b[o + 1]) << 8 }
    private static func le32(_ b: [UInt8], _ o: Int) -> UInt32 {
        UInt32(b[o]) | UInt32(b[o + 1]) << 8 | UInt32(b[o + 2]) << 16 | UInt32(b[o + 3]) << 24
    }
}
