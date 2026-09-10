//
//  AnnotationAssetProbe.swift
//  Musicon
//
//  디버그 전용 — 개인 데이터의 `annotationDataPerImage`가 CloudKit export 시
//  CKAsset 경로를 타는지 확인하는 프로브.
//
//  ⚠️ 배경 (2026-09-03 점검):
//  Song·SetlistItem 은 `sheetMusicImages` 와 `annotationDataPerImage` 둘 다 똑같이
//  @Attribute(.externalStorage) 인데, Production 스키마는 비대칭이다:
//    · CD_sheetMusicImages       BYTES + CD_sheetMusicImages_ckAsset  ASSET  ← 있음
//    · CD_annotationDataPerImage BYTES + (동반 ASSET 필드 없음)              ← 없음
//
//  NSPersistentCloudKitContainer 는 바이너리가 일정 크기를 넘으면 `_ckAsset` 동반
//  필드로 옮긴다. 악보 이미지는 커서 개발 중 그 경로를 탔지만 필기 데이터는 항상
//  작아서 한 번도 안 탄 것으로 보인다. Production 은 필드를 자동 생성하지 않으므로,
//  사용자가 필기를 많이 해서 임계값을 넘기면 **그 곡 전체의 export 가 실패**할 수 있다.
//  (필기만 누락되는 게 아니라 곡 레코드가 통째로 안 올라감 — 팀 스키마 건보다 위험)
//
//  이 프로브는 진단이자 처방이다. 개발 빌드(=Development 환경)에서 큰 필기 데이터를
//  가진 곡을 만들면, 필드가 필요한 경우 Development 스키마에 자동 생성된다.
//  → 대시보드에서 CD_annotationDataPerImage_ckAsset 이 생겼는지 확인 → Deploy.
//
//  프로브 데이터는 제목으로 식별해 재실행 시 갈아치우고, 확인 후 지우면 된다.
//

#if DEBUG

import Foundation
import SwiftData

enum AnnotationAssetProbe {

    /// 프로브가 만든 데이터 식별용 제목. 이 접두사로 찾아 지운다.
    static let titlePrefix = "⚙️ SchemaProbe"

    /// 기본 필기 크기. CloudKit 레코드의 비-에셋 데이터 한도(1MB)를 확실히 넘겨
    /// CKAsset 경로를 강제한다.
    static let defaultBytes = 2 * 1024 * 1024

    /// 큰 `annotationDataPerImage` 를 가진 Song + SetlistItem 을 만든다.
    /// 두 타입 모두 Production 에 `_ckAsset` 동반 필드가 없어 같은 위험을 공유한다.
    ///
    /// - Note: 랜덤 바이트를 쓴다. 유효한 PKDrawing 이 아니라 앱에서 읽으면 빈 드로잉으로
    ///   폴백하지만(`try? PKDrawing(data:)`), CloudKit export 경로 판단에는 영향이 없고
    ///   압축으로 크기가 줄어들 여지도 없앤다.
    @MainActor
    @discardableResult
    static func run(context: ModelContext, bytes: Int = defaultBytes) throws -> String {
        try deleteExisting(context: context)

        let blob = Data((0..<bytes).map { _ in UInt8.random(in: 0...255) })

        let song = Song(title: "\(titlePrefix) 곡")
        song.annotationDataPerImage = [blob]
        context.insert(song)

        let setlist = Setlist(title: "\(titlePrefix) 콘티")
        let item = SetlistItem(order: 0, title: "\(titlePrefix) 콘티 곡")
        item.annotationDataPerImage = [blob]
        item.setlist = setlist
        setlist.items = [item]
        context.insert(setlist)

        try context.save()

        let mb = String(format: "%.1f", Double(bytes) / 1024 / 1024)
        let msg = "필기 \(mb)MB 짜리 Song·SetlistItem 생성. CloudKit export 후 대시보드 Development에서 "
            + "CD_Song / CD_SetlistItem 에 CD_annotationDataPerImage_ckAsset 이 생겼는지 확인하세요."
        print("[AnnotationProbe] \(msg)")
        return msg
    }

    /// 프로브가 만든 데이터 정리. 확인이 끝나면 호출.
    @MainActor
    @discardableResult
    static func deleteExisting(context: ModelContext) throws -> Int {
        var removed = 0
        let songs = (try? context.fetch(FetchDescriptor<Song>())) ?? []
        for s in songs where s.title.hasPrefix(titlePrefix) {
            context.delete(s); removed += 1
        }
        let setlists = (try? context.fetch(FetchDescriptor<Setlist>())) ?? []
        for sl in setlists where sl.title.hasPrefix(titlePrefix) {
            context.delete(sl); removed += 1
        }
        if removed > 0 { try context.save() }
        return removed
    }
}

#endif
