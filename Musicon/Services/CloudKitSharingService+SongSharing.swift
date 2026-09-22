//
//  CloudKitSharingService+SongSharing.swift
//  Musicon
//
//  곡(Song) 관련 CloudKit 공유/내보내기/가져오기
//  - createShareForSong: CKShare 기반 Private 공유
//  - exportSongToPublic: Public DB 스냅샷 내보내기
//  - exportSongBundleToPublic: 여러 곡 번들 내보내기
//  - importSongFromPublic: Public DB에서 가져오기
//  - importSongBundleFromPublic: 번들에서 여러 곡 가져오기
//

import Foundation
import CloudKit
import SwiftData

extension CloudKitSharingService {

    // MARK: - Song Share Creation (Private DB)

    /// Create a CKShare for a Song (private sharing)
    func createShareForSong(_ song: Song, modelContext: ModelContext) async throws -> (CKShare, CKRecord) {

        isSharing = true
        defer { isSharing = false }

        try await validateSharingPrerequisites()
        try validateSong(song)

        guard let record = CloudKitRecordConverter.recordFromSong(song) else {
            throw SharingError.conversionFailed
        }

        do {
            let share = CKShare(rootRecord: record)
            share[CKShare.SystemFieldKey.title] = song.title as CKRecordValue
            share.publicPermission = .none

            // Apple requirement: rootRecord와 CKShare를 동일 operation으로 저장
            let (savedRecords, _) = try await privateDatabase.modifyRecords(
                saving: [record, share],
                deleting: []
            )

            guard let savedRecordResult = savedRecords[record.recordID],
                  case .success(let savedRecord) = savedRecordResult else {
                throw SharingError.saveFailed
            }

            guard let savedShareResult = savedRecords[share.recordID],
                  case .success(let savedShare) = savedShareResult,
                  let ckShare = savedShare as? CKShare else {
                throw SharingError.saveFailed
            }

            // ShareMetadata 저장 (중복 방지)
            let allMetadata = try modelContext.fetch(FetchDescriptor<ShareMetadata>())
            let existingMetadata = allMetadata.filter {
                $0.sharedEntityID == song.id && $0.isOwner == true
            }

            if existingMetadata.isEmpty {
                let shareMetadata = ShareMetadata(
                    sharedEntityID: song.id,
                    sharedEntityType: .song,
                    shareRecordName: ckShare.recordID.recordName,
                    isOwner: true
                )
                modelContext.insert(shareMetadata)
            } else if let existing = existingMetadata.first {
                existing.shareURL = ckShare.url?.absoluteString
                existing.shareRecordName = ckShare.recordID.recordName
            }

            try modelContext.save()

            return (ckShare, savedRecord)

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Song Export (Public DB)

    /// Public DB에 곡 스냅샷을 내보내고 공유 URL 반환
    func exportSongToPublic(song: Song, modelContext: ModelContext) async throws -> URL {

        isSharing = true
        defer { isSharing = false }

        try await validateSharingPrerequisites()
        try validateSong(song)

        let record = CKRecord(recordType: "PublicSharedSong")
        let shareToken = UUID().uuidString
        let (shareURL, shareSlug) = ShareURLHelper.generateSongShareURL(title: song.title)

        record["title"] = song.title as CKRecordValue
        record["tempo"] = song.tempo as CKRecordValue?
        record["key"] = song.key as CKRecordValue?
        record["timeSignature"] = song.timeSignature as CKRecordValue?
        record["youtubeLink"] = song.youtubeLink as CKRecordValue?
        record["notes"] = song.notes as CKRecordValue?
        record["shareToken"] = shareToken as CKRecordValue
        record["shareSlug"] = shareSlug as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue

        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        do {
            if !song.sheetMusicImages.isEmpty {
                let assets = try createAssets(from: song.sheetMusicImages)
                record["sheetMusicAssets"] = assets as CKRecordValue
            }

            if let sections = song.sections, !sections.isEmpty {
                let sectionsJSON = try serializeSections(sections)
                record["sectionsJSON"] = sectionsJSON as CKRecordValue
            }

            let savedRecord = try await publicDatabase.save(record)

            let metadata = ShareMetadata(
                sharedEntityID: song.id,
                sharedEntityType: .song,
                shareRecordName: savedRecord.recordID.recordName,
                isOwner: true
            )
            metadata.shareURL = shareURL
            metadata.receivedAt = Date()

            modelContext.insert(metadata)
            try modelContext.save()

            guard let url = URL(string: shareURL) else {
                throw SharingError.invalidData(reason: "Invalid share URL: \(shareURL)")
            }
            return url

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Song Bundle Export

    /// 여러 곡을 번들로 Public DB에 내보내기
    func exportSongBundleToPublic(songs: [Song], modelContext: ModelContext) async throws -> URL {

        guard !songs.isEmpty else {
            throw SharingError.invalidData(reason: LocalizedString.shareErrorNoSongsToShare.localized)
        }

        isSharing = true
        defer { isSharing = false }

        try await validateSharingPrerequisites()
        for song in songs { try validateSong(song) }

        let record = CKRecord(recordType: "PublicSharedSongBundle")
        let shareToken = UUID().uuidString
        let songTitles = songs.map { $0.title }
        let (shareURL, shareSlug) = ShareURLHelper.generateSongBundleShareURL(songTitles: songTitles)

        record["songCount"] = songs.count as CKRecordValue
        record["shareToken"] = shareToken as CKRecordValue
        record["shareSlug"] = shareSlug as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue

        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        var songsData: [[String: Any]] = []
        var allSheetMusicImages: [Data] = []

        for song in songs {
            var songDict: [String: Any] = [
                "title": song.title,
                "tempo": song.tempo as Any,
                "key": song.key as Any,
                "timeSignature": song.timeSignature as Any,
                "notes": song.notes as Any,
                "youtubeLink": song.youtubeLink as Any,
                "sheetMusicCount": song.sheetMusicImages.count
            ]

            if let sections = song.sections, !sections.isEmpty {
                let sectionsData = sections.compactMap { section -> [String: Any]? in
                    guard let type = section.type else { return nil }
                    return [
                        "type": type.rawValue,
                        "order": section.order,
                        "customLabel": section.customLabel as Any,
                        "customName": section.customName as Any
                    ]
                }
                songDict["sections"] = sectionsData
            }

            songsData.append(songDict)
            allSheetMusicImages.append(contentsOf: song.sheetMusicImages)
        }

        do {
            let songsJSON = try JSONSerialization.data(withJSONObject: songsData)
            record["songsJSON"] = songsJSON as CKRecordValue
        } catch {
            throw SharingError.conversionFailed
        }

        do {
            if !allSheetMusicImages.isEmpty {
                let assets = try createAssets(from: allSheetMusicImages)
                record["sheetMusicAssets"] = assets as CKRecordValue
            }

            _ = try await publicDatabase.save(record)

            guard let url = URL(string: shareURL) else {
                throw SharingError.invalidData(reason: "Invalid share URL: \(shareURL)")
            }
            return url

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Song Import (Public DB)

    /// Public DB에서 공유된 곡 가져오기
    func importSongFromPublic(slug: String, into modelContext: ModelContext) async throws -> Song {

        isSharing = true
        defer { isSharing = false }

        let isLegacy = UUID(uuidString: slug) != nil
        let fieldName = isLegacy ? "shareToken" : "shareSlug"

        let predicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let query = CKQuery(recordType: "PublicSharedSong", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            if let expiresAt = record["expiresAt"] as? Date, expiresAt < Date() {
                throw SharingError.invalidData(reason: LocalizedString.shareErrorLinkExpired.localized)
            }

            let song = Song(
                title: record["title"] as? String ?? "Untitled",
                tempo: record["tempo"] as? Int,
                key: record["key"] as? String,
                timeSignature: record["timeSignature"] as? String,
                youtubeLink: record["youtubeLink"] as? String
            )
            song.notes = record["notes"] as? String

            if let assets = record["sheetMusicAssets"] as? [CKAsset],
               let images = try? loadImages(from: assets) {
                song.sheetMusicImages = images
            }

            modelContext.insert(song)

            if let sectionsJSON = record["sectionsJSON"] as? Data,
               let sectionsArray = try? deserializeSections(sectionsJSON) {
                for sectionDict in sectionsArray {
                    guard let typeString = sectionDict["type"] as? String,
                          let sectionType = SectionType(rawValue: typeString),
                          let order = sectionDict["order"] as? Int else { continue }

                    let section = SongSection(
                        type: sectionType,
                        order: order,
                        customLabel: sectionDict["customLabel"] as? String,
                        customName: sectionDict["customName"] as? String
                    )
                    section.song = song
                    modelContext.insert(section)
                }
            }

            try modelContext.save()

            return song

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Song Bundle Import

    /// Public DB에서 공유된 곡 번들 가져오기
    func importSongBundleFromPublic(slug: String, into modelContext: ModelContext) async throws -> [Song] {
        isSharing = true
        defer { isSharing = false }

        // 저장된 shareSlug 는 "bundle/" 접두사를 포함한다(export + getSharedContentType 와 동일).
        // 접두사를 떼면 저장값과 불일치하여 notFound 가 발생하므로 전체 슬러그로 조회한다.
        let predicate = NSPredicate(format: "shareSlug == %@", slug)
        let query = CKQuery(recordType: "PublicSharedSongBundle", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            if let expiresAt = record["expiresAt"] as? Date, expiresAt < Date() {
                throw SharingError.invalidData(reason: LocalizedString.shareErrorLinkExpired.localized)
            }

            guard let songsJSON = record["songsJSON"] as? Data else {
                throw SharingError.conversionFailed
            }

            let songsArray = (try? JSONSerialization.jsonObject(with: songsJSON) as? [[String: Any]]) ?? []

            var allImages: [Data] = []
            if let assets = record["sheetMusicAssets"] as? [CKAsset],
               let images = try? loadImages(from: assets) {
                allImages = images
            }

            var imageIndex = 0
            var importedSongs: [Song] = []

            for songDict in songsArray {
                let song = Song(
                    title: songDict["title"] as? String ?? "Untitled",
                    tempo: songDict["tempo"] as? Int,
                    key: songDict["key"] as? String,
                    timeSignature: songDict["timeSignature"] as? String,
                    youtubeLink: songDict["youtubeLink"] as? String
                )
                song.notes = songDict["notes"] as? String

                let sheetMusicCount = songDict["sheetMusicCount"] as? Int ?? 0
                if sheetMusicCount > 0 && imageIndex + sheetMusicCount <= allImages.count {
                    song.sheetMusicImages = Array(allImages[imageIndex..<imageIndex + sheetMusicCount])
                    imageIndex += sheetMusicCount
                }

                modelContext.insert(song)

                if let sectionsData = songDict["sections"] as? [[String: Any]] {
                    for sectionDict in sectionsData {
                        guard let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString),
                              let order = sectionDict["order"] as? Int else { continue }

                        let section = SongSection(
                            type: sectionType,
                            order: order,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.song = song
                        modelContext.insert(section)
                    }
                }

                importedSongs.append(song)
            }

            try modelContext.save()

            return importedSongs

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }
}
