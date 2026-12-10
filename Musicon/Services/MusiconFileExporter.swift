//
//  MusiconFileExporter.swift
//  Musicon
//
//  안드로이드 콘티곰과 주고받는 `.musicon` 파일 내보내기.
//  형식은 안드로이드 앱의 MusiconExporter/MusiconImporter(com.musicon.data.export)와 1:1로 맞춘다:
//
//    곡 1개   : song.json            + images/sheet_N.jpg
//    콘티     : setlist.json + songs.json + images/{곡ID}/sheet_N.jpg
//    전체 백업 : songs.json + setlists.json + metadata.json + images/{곡ID}/sheet_N.jpg
//
//  - 날짜는 epoch 밀리초(Long), 섹션 type은 안드로이드 enum 이름(VERSE, PRE_CHORUS …)
//  - iOS 전용 데이터(태그·폴더·핀·필기)는 안드로이드에 대응 필드가 없어 담지 않는다
//    (iOS 'Tag' 섹션은 안드로이드에 없으므로 CUSTOM + 이름으로 보낸다)
//  - 악보는 안드로이드가 .jpg로 읽으므로 JPEG로 재인코딩
//

import Foundation
import UIKit

enum MusiconFileExporter {

    // MARK: - Public API

    static func exportSong(_ song: Song) throws -> URL {
        var zip = ZipWriter()
        try zip.add("song.json", json(SongDTO(song)))
        for (i, data) in jpegImages(song.sheetMusicImages).enumerated() {
            zip.add("images/sheet_\(i).jpg", data)
        }
        return try write(zip, name: "song_\(sanitize(song.title))")
    }

    static func exportSetlist(_ setlist: Setlist) throws -> URL {
        let items = (setlist.items ?? []).sorted { $0.order < $1.order }
        var zip = ZipWriter()
        try zip.add("setlist.json", json(SetlistDTO(setlist, items: items)))

        // 콘티가 가리키는 원곡(중복 제거)을 songs.json에 함께 — 안드로이드가 곡을 먼저 만들고 항목을 잇는다.
        var seen = Set<UUID>()
        let songs = items.compactMap(\.originalSong).filter { seen.insert($0.id).inserted }
        if !songs.isEmpty {
            try zip.add("songs.json", json(SongsWrapper(songs: songs.map(SongDTO.init))))
        }
        for song in songs {
            addImages(song.sheetMusicImages, folder: song.id, to: &zip)
        }
        // 원곡이 지워진 항목은 항목 자신의 ID를 곡 ID로 쓰고 악보를 그 폴더에 둔다
        // → 안드로이드 importer가 setlistSongImages로 곡을 새로 만들어 연결.
        for item in items where item.originalSong == nil {
            addImages(item.sheetMusicImages, folder: item.id, to: &zip)
        }
        return try write(zip, name: "setlist_\(sanitize(setlist.title))")
    }

    static func exportLibrary(songs: [Song], setlists: [Setlist]) throws -> URL {
        var zip = ZipWriter()
        try zip.add("songs.json", json(SongsWrapper(songs: songs.map(SongDTO.init))))
        try zip.add("setlists.json", json(SetlistsWrapper(setlists: setlists.map {
            SetlistDTO($0, items: ($0.items ?? []).sorted { $0.order < $1.order })
        })))
        for song in songs {
            addImages(song.sheetMusicImages, folder: song.id, to: &zip)
        }
        for setlist in setlists {
            for item in setlist.items ?? [] where item.originalSong == nil {
                addImages(item.sheetMusicImages, folder: item.id, to: &zip)
            }
        }
        try zip.add("metadata.json", json(MetadataDTO(
            version: 1,
            exportDate: millis(Date()),
            songCount: songs.count,
            setlistCount: setlists.count
        )))
        return try write(zip, name: "musicon_backup")
    }

    // MARK: - DTO (안드로이드 @Serializable 클래스와 필드명 동일)

    private struct MetadataDTO: Encodable {
        let version: Int
        let exportDate: Int64
        let songCount: Int
        let setlistCount: Int
    }

    private struct SongsWrapper: Encodable { let songs: [SongDTO] }
    private struct SetlistsWrapper: Encodable { let setlists: [SetlistDTO] }

    private struct SectionDTO: Encodable {
        // 안드로이드(kotlinx.serialization)는 nullable 필드도 키가 있어야 한다 → nil을 null로 명시 기록
        private enum CodingKeys: String, CodingKey { case id, type, customLabel, customName, order }
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(type, forKey: .type)
            try c.encode(customLabel, forKey: .customLabel)
            try c.encode(customName, forKey: .customName)
            try c.encode(order, forKey: .order)
        }

        let id: String
        let type: String
        let customLabel: String?
        let customName: String?
        let order: Int

        init(id: UUID, type: SectionType?, customLabel: String?, customName: String?, order: Int) {
            let mapped = MusiconFileExporter.androidSectionType(type)
            self.id = id.androidID
            self.type = mapped
            self.customLabel = customLabel
            // 안드로이드에 없는 타입(Tag)을 CUSTOM으로 보낼 땐 이름이 사라지지 않게 채운다
            if type == .tag, (customName ?? "").isEmpty {
                self.customName = SectionType.tag.displayName
            } else {
                self.customName = customName
            }
            self.order = order
        }
    }

    private struct SongDTO: Encodable {
        // 안드로이드(kotlinx.serialization)는 nullable 필드도 키가 있어야 한다 → nil을 null로 명시 기록
        private enum CodingKeys: String, CodingKey { case id, title, tempo, key, timeSignature, notes, youtubeLink, isFavorite, sections, createdAt, updatedAt, imageCount }
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(title, forKey: .title)
            try c.encode(tempo, forKey: .tempo)
            try c.encode(key, forKey: .key)
            try c.encode(timeSignature, forKey: .timeSignature)
            try c.encode(notes, forKey: .notes)
            try c.encode(youtubeLink, forKey: .youtubeLink)
            try c.encode(isFavorite, forKey: .isFavorite)
            try c.encode(sections, forKey: .sections)
            try c.encode(createdAt, forKey: .createdAt)
            try c.encode(updatedAt, forKey: .updatedAt)
            try c.encode(imageCount, forKey: .imageCount)
        }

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
        let updatedAt: Int64
        let imageCount: Int

        init(_ song: Song) {
            id = song.id.androidID
            title = song.title
            tempo = song.tempo
            key = song.key
            timeSignature = song.timeSignature
            notes = song.notes
            youtubeLink = song.youtubeLink
            isFavorite = song.isFavorite
            sections = (song.sections ?? []).sorted { $0.order < $1.order }.map {
                SectionDTO(id: $0.id, type: $0.type, customLabel: $0.customLabel, customName: $0.customName, order: $0.order)
            }
            createdAt = MusiconFileExporter.millis(song.createdAt)
            updatedAt = MusiconFileExporter.millis(song.updatedAt)
            imageCount = song.sheetMusicImages.count
        }
    }

    private struct SetlistItemDTO: Encodable {
        // 안드로이드(kotlinx.serialization)는 nullable 필드도 키가 있어야 한다 → nil을 null로 명시 기록
        private enum CodingKeys: String, CodingKey { case id, originalSongId, title, tempo, key, timeSignature, notes, youtubeLink, order, sections }
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(originalSongId, forKey: .originalSongId)
            try c.encode(title, forKey: .title)
            try c.encode(tempo, forKey: .tempo)
            try c.encode(key, forKey: .key)
            try c.encode(timeSignature, forKey: .timeSignature)
            try c.encode(notes, forKey: .notes)
            try c.encode(youtubeLink, forKey: .youtubeLink)
            try c.encode(order, forKey: .order)
            try c.encode(sections, forKey: .sections)
        }

        let id: String
        let originalSongId: String
        let title: String
        let tempo: Int?
        let key: String?
        let timeSignature: String?
        let notes: String?
        let youtubeLink: String?
        let order: Int
        let sections: [SectionDTO]

        init(_ item: SetlistItem, order: Int) {
            id = item.id.androidID
            originalSongId = (item.originalSong?.id ?? item.id).androidID
            title = item.title
            tempo = item.tempo
            key = item.key
            timeSignature = item.timeSignature
            notes = item.notes
            youtubeLink = item.youtubeLink
            self.order = order
            sections = (item.sections ?? []).sorted { $0.order < $1.order }.map {
                SectionDTO(id: $0.id, type: $0.type, customLabel: $0.customLabel, customName: $0.customName, order: $0.order)
            }
        }
    }

    private struct SetlistDTO: Encodable {
        // 안드로이드(kotlinx.serialization)는 nullable 필드도 키가 있어야 한다 → nil을 null로 명시 기록
        private enum CodingKeys: String, CodingKey { case id, title, notes, performanceDate, isFavorite, items, createdAt, updatedAt }
        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(id, forKey: .id)
            try c.encode(title, forKey: .title)
            try c.encode(notes, forKey: .notes)
            try c.encode(performanceDate, forKey: .performanceDate)
            try c.encode(isFavorite, forKey: .isFavorite)
            try c.encode(items, forKey: .items)
            try c.encode(createdAt, forKey: .createdAt)
            try c.encode(updatedAt, forKey: .updatedAt)
        }

        let id: String
        let title: String
        let notes: String?
        let performanceDate: Int64?
        let isFavorite: Bool
        let items: [SetlistItemDTO]
        let createdAt: Int64
        let updatedAt: Int64

        init(_ setlist: Setlist, items sorted: [SetlistItem]) {
            id = setlist.id.androidID
            title = setlist.title
            notes = setlist.notes
            performanceDate = setlist.performanceDate.map(MusiconFileExporter.millis)
            isFavorite = setlist.isFavorite
            // order는 0부터 연속으로 다시 매긴다(iOS 쪽 order에 빈 번호가 있어도 안드로이드 정렬이 안정적이도록)
            items = sorted.enumerated().map { SetlistItemDTO($0.element, order: $0.offset) }
            createdAt = MusiconFileExporter.millis(setlist.createdAt)
            updatedAt = MusiconFileExporter.millis(setlist.updatedAt)
        }
    }

    // MARK: - Helpers

    static func androidSectionType(_ type: SectionType?) -> String {
        switch type ?? .verse {
        case .verse:        return "VERSE"
        case .chorus:       return "CHORUS"
        case .preChorus:    return "PRE_CHORUS"
        case .bridge:       return "BRIDGE"
        case .intro:        return "INTRO"
        case .outro:        return "OUTRO"
        case .instrumental: return "INSTRUMENTAL"
        case .tag, .custom: return "CUSTOM"
        }
    }

    static func millis(_ date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    private static func json<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }

    /// 안드로이드는 images/…/sheet_N.jpg 를 0부터 연속으로 읽다가 빈 번호에서 멈춘다 →
    /// 변환 실패한 이미지는 건너뛰되 번호는 연속으로 다시 매긴다.
    private static func jpegImages(_ images: [Data]) -> [Data] {
        images.compactMap { data in
            if data.starts(with: [0xFF, 0xD8, 0xFF]) { return data }   // 이미 JPEG
            return UIImage(data: data)?.jpegData(compressionQuality: 0.85)
        }
    }

    private static func addImages(_ images: [Data], folder: UUID, to zip: inout ZipWriter) {
        for (i, data) in jpegImages(images).enumerated() {
            zip.add("images/\(folder.androidID)/sheet_\(i).jpg", data)
        }
    }

    /// 안드로이드 sanitizeFileName과 같은 규칙(영문·숫자·한글 외 '_', 50자).
    private static func sanitize(_ name: String) -> String {
        let mapped = name.unicodeScalars.map { scalar -> Character in
            let v = scalar.value
            let ok = (0x30...0x39).contains(v) || (0x41...0x5A).contains(v) || (0x61...0x7A).contains(v)
                || (0xAC00...0xD7A3).contains(v)
            return ok ? Character(scalar) : "_"
        }
        let s = String(mapped.prefix(50))
        return s.isEmpty ? "untitled" : s
    }

    private static func write(_ zip: ZipWriter, name: String) throws -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd_HHmmss"
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("MusiconExport", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("\(name)_\(formatter.string(from: Date())).musicon")
        try zip.finalize().write(to: url, options: .atomic)
        return url
    }
}

// MARK: - Minimal ZIP writer (STORED, 압축 없음)

/// 외부 라이브러리 없이 ZIP 생성. 악보 JPEG는 이미 압축돼 있어 STORED로도 크기 차이가 거의 없다.
/// 로컬 헤더에 CRC·크기를 직접 기록(데이터 디스크립터 미사용) → Java ZipInputStream이 STORED 항목을 읽을 수 있다.
struct ZipWriter {
    private var body = Data()
    private var central = Data()
    private var count: UInt16 = 0

    mutating func add(_ path: String, _ data: Data) {
        let name = Data(path.utf8)
        let crc = CRC32.checksum(data)
        let offset = UInt32(body.count)
        let size = UInt32(data.count)

        // Local file header
        body.append(le32: 0x04034B50)
        body.append(le16: 20)          // version needed
        body.append(le16: 0x0800)      // flags: UTF-8 names
        body.append(le16: 0)           // method: stored
        body.append(le16: 0)           // mod time
        body.append(le16: 0x21)        // mod date (1980-01-01)
        body.append(le32: crc)
        body.append(le32: size)        // compressed
        body.append(le32: size)        // uncompressed
        body.append(le16: UInt16(name.count))
        body.append(le16: 0)           // extra len
        body.append(name)
        body.append(data)

        // Central directory header
        central.append(le32: 0x02014B50)
        central.append(le16: 20)       // version made by
        central.append(le16: 20)       // version needed
        central.append(le16: 0x0800)
        central.append(le16: 0)
        central.append(le16: 0)
        central.append(le16: 0x21)
        central.append(le32: crc)
        central.append(le32: size)
        central.append(le32: size)
        central.append(le16: UInt16(name.count))
        central.append(le16: 0)        // extra
        central.append(le16: 0)        // comment
        central.append(le16: 0)        // disk start
        central.append(le16: 0)        // internal attrs
        central.append(le32: 0)        // external attrs
        central.append(le32: offset)
        central.append(name)
        count += 1
    }

    func finalize() -> Data {
        var out = body
        let cdOffset = UInt32(out.count)
        out.append(central)
        out.append(le32: 0x06054B50)
        out.append(le16: 0)
        out.append(le16: 0)
        out.append(le16: count)
        out.append(le16: count)
        out.append(le32: UInt32(central.count))
        out.append(le32: cdOffset)
        out.append(le16: 0)
        return out
    }
}

private enum CRC32 {
    private static let table: [UInt32] = (0..<256).map { i -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 { c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1 }
        return c
    }

    static func checksum(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        data.withUnsafeBytes { buf in
            for byte in buf {
                crc = table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
            }
        }
        return crc ^ 0xFFFFFFFF
    }
}

private extension UUID {
    /// 안드로이드(java.util.UUID.toString)와 같은 소문자 표기 — 대문자면 importer의 악보 경로 매칭이 깨진다.
    var androidID: String { uuidString.lowercased() }
}

private extension Data {
    mutating func append(le16 v: UInt16) { Swift.withUnsafeBytes(of: v.littleEndian) { append(contentsOf: $0) } }
    mutating func append(le32 v: UInt32) { Swift.withUnsafeBytes(of: v.littleEndian) { append(contentsOf: $0) } }
}

// MARK: - SwiftUI 공용: 내보낸 파일을 공유 시트로 띄우기

import SwiftUI

/// 공유 시트에 띄울 내보내기 파일(URL은 Identifiable이 아니라 감싼다).
struct ExportedFile: Identifiable {
    let id = UUID()
    let url: URL
}

extension View {
    /// `.musicon` 내보내기 결과를 공유 시트로, 실패는 알림으로 표시.
    func musiconFileExportPresenter(file: Binding<ExportedFile?>, error: Binding<String?>) -> some View {
        self
            .sheet(item: file) { f in
                ShareSheet(items: [f.url])
            }
            .alert(LocalizedString.exportAndroidFailed.localized,
                   isPresented: Binding(get: { error.wrappedValue != nil }, set: { if !$0 { error.wrappedValue = nil } })) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) { error.wrappedValue = nil }
            } message: {
                Text(error.wrappedValue ?? "")
            }
    }
}
