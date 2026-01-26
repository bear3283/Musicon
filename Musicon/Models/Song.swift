//
//  Song.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import Foundation
import SwiftData
import UIKit

@Model
final class Song {
    // CloudKit 호환: .unique 제거, 기본값 추가
    var id: UUID = UUID()
    var title: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // 음악 정보
    var tempo: Int?
    var key: String?
    var timeSignature: String?
    var notes: String?
    var youtubeLink: String?

    // ⚠️ CRITICAL WARNING: DO NOT REMOVE @Attribute(.externalStorage) ⚠️
    // 악보 이미지
    // Removing @Attribute(.externalStorage) will cause COMPLETE DATA LOSS for ALL users!
    // It changes storage location (external → inline), breaking SwiftData migration.
    // This caused v1.4 data wipe incident. See: claudedocs/DATABASE_MIGRATION_GUIDE.md
    @Attribute(.externalStorage)
    var sheetMusicImages: [Data] = []

    // 곡 구조 - CloudKit 호환: 관계는 옵셔널 배열로
    @Relationship(deleteRule: .cascade)
    var sections: [SongSection]?

    // MARK: - Annotation System (moved to feature/annotation-system branch)
    // 악보 주석 데이터 (섹션 스티커 배치 정보)
    // @Relationship(deleteRule: .cascade, inverse: \SheetMusicAnnotation.parentSong)
    // var annotations: [SheetMusicAnnotation]?

    // 관계 (SetlistItem에서 inverse 관리) - CloudKit 호환: 관계는 옵셔널 배열로
    var setlistItems: [SetlistItem]?

    // MARK: - Tag System (Phase 1)
    // 태그 관계 - CloudKit 호환: deleteRule .nullify로 태그 삭제 시 관계만 해제
    @Relationship(deleteRule: .nullify)
    var tags: [Tag]?

    // MARK: - Folder System (Phase 2)
    // 폴더 관계 - CloudKit 호환: deleteRule .nullify로 폴더 삭제 시 관계만 해제
    @Relationship(deleteRule: .nullify)
    var folder: Folder?

    // MARK: - Favorites System (Phase 3)
    // 즐겨찾기 상태
    var isFavorite: Bool = false

    init(
        id: UUID = UUID(),
        title: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        tempo: Int? = nil,
        key: String? = nil,
        timeSignature: String? = nil,
        youtubeLink: String? = nil,
        sheetMusicImages: [Data] = [],
        sections: [SongSection]? = nil
        // annotations: [SheetMusicAnnotation]? = nil  // Moved to feature/annotation-system branch
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.tempo = tempo
        self.key = key
        self.timeSignature = timeSignature
        self.youtubeLink = youtubeLink
        self.sheetMusicImages = sheetMusicImages
        self.sections = sections
        // self.annotations = annotations  // Moved to feature/annotation-system branch
    }

    // Validation
    func validate() throws {
        guard !title.isEmpty else {
            throw ValidationError.emptyTitle
        }

        if let tempo = tempo {
            guard tempo > 0 && tempo <= 300 else {
                throw ValidationError.invalidTempo
            }
        }
    }

    // 이미지 관리
    func addSheetMusicImage(_ image: UIImage) throws {
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            throw ValidationError.imageCompressionFailed
        }

        guard sheetMusicImages.count < 10 else {
            throw ValidationError.imageLimitExceeded
        }

        sheetMusicImages.append(data)
        updatedAt = Date()
    }

    func removeSheetMusicImage(at index: Int) {
        guard index >= 0 && index < sheetMusicImages.count else { return }
        sheetMusicImages.remove(at: index)
        updatedAt = Date()
    }

    func getSheetMusicImage(at index: Int) -> UIImage? {
        guard index >= 0 && index < sheetMusicImages.count else { return nil }
        return UIImage(data: sheetMusicImages[index])
    }
}
