//
//  CloudKitSharingService+ShareManagement.swift
//  Musicon
//
//  공유 수락/삭제/조회 및 유지보수
//  - acceptShare: CKShare 초대 수락 + 로컬 DB 저장
//  - deleteShare: 공유 삭제
//  - fetchShare: CKShare 조회
//  - getShareURL: 공유 URL 조회 (재시도 포함)
//  - getSharedContentType: 슬러그로 콘텐츠 타입 판별
//  - cleanupDuplicateShareMetadata: 중복 메타데이터 정리
//

import Foundation
import CloudKit
import SwiftData

extension CloudKitSharingService {

    // MARK: - Share Acceptance

    /// CKShare 초대 수락 → 공유된 곡/콘티를 로컬 DB에 저장
    func acceptShare(_ shareMetadata: CKShare.Metadata, modelContext: ModelContext) async throws {

        isSharing = true
        defer { isSharing = false }

        do {
            let share = try await container.accept(shareMetadata)

            guard let recordID = shareMetadata.hierarchicalRootRecordID else {
                throw SharingError.invalidData(reason: LocalizedString.shareErrorNoShareRecordID.localized)
            }
            let record = try await sharedDatabase.record(for: recordID)

            switch record.recordType {
            case CloudKitRecordConverter.RecordType.song.rawValue:
                try await importSharedSong(record, share: share, modelContext: modelContext)

            case CloudKitRecordConverter.RecordType.setlist.rawValue:
                try await importSharedSetlist(recordID, share: share, modelContext: modelContext)

            default:
                throw SharingError.unsupportedRecordType
            }

        } catch {
            sharingError = error
            throw error
        }
    }

    // MARK: - Private Import Helpers (CKShare 기반)

    /// 공유된 곡을 로컬 DB에 저장 (acceptShare 내부 헬퍼)
    fileprivate func importSharedSong(_ record: CKRecord, share: CKShare, modelContext: ModelContext) async throws {
        guard let songData = CloudKitRecordConverter.songDataFromRecord(record) else {
            throw SharingError.conversionFailed
        }

        let song = Song(
            title: songData["title"] as? String ?? "Untitled",
            tempo: songData["tempo"] as? Int,
            key: songData["key"] as? String,
            timeSignature: songData["timeSignature"] as? String,
            youtubeLink: songData["youtubeLink"] as? String
        )
        song.notes = songData["notes"] as? String
        song.sectionPinsJSON = songData["sectionPinsJSON"] as? String

        if let sheetMusicImages = songData["sheetMusicImages"] as? [Data] {
            song.sheetMusicImages = sheetMusicImages
        }

        if let annotations = songData["annotationDataPerImage"] as? [Data] {
            song.annotationDataPerImage = annotations
        }

        modelContext.insert(song)

        if let sectionsData = songData["sectionsData"] as? [[String: Any]] {
            for sectionDict in sectionsData {
                guard let orderInt = sectionDict["order"] as? Int,
                      let typeString = sectionDict["type"] as? String,
                      let sectionType = SectionType(rawValue: typeString) else { continue }

                let section = SongSection(
                    type: sectionType,
                    order: orderInt,
                    customLabel: sectionDict["customLabel"] as? String,
                    customName: sectionDict["customName"] as? String
                )
                section.song = song
                modelContext.insert(section)
            }
        }

        let metadata = ShareMetadata(
            sharedEntityID: song.id,
            sharedEntityType: .song,
            shareRecordName: share.recordID.recordName,
            senderName: share.owner.userIdentity.nameComponents?.formatted(),
            isOwner: false
        )
        if let shareURL = share.url?.absoluteString {
            metadata.shareURL = shareURL
        }

        modelContext.insert(metadata)
        try modelContext.save()
    }

    /// 공유된 콘티를 로컬 DB에 저장 (acceptShare 내부 헬퍼)
    fileprivate func importSharedSetlist(_ rootRecordID: CKRecord.ID, share: CKShare, modelContext: ModelContext) async throws {
        let query = CKQuery(
            recordType: CloudKitRecordConverter.RecordType.setlistItem.rawValue,
            predicate: NSPredicate(value: true)
        )
        let (matchResults, _) = try await sharedDatabase.records(matching: query)

        var allRecords: [CKRecord] = []
        let rootRecord = try await sharedDatabase.record(for: rootRecordID)
        allRecords.append(rootRecord)

        for (_, result) in matchResults {
            if case .success(let record) = result {
                allRecords.append(record)
            }
        }

        guard let setlistData = CloudKitRecordConverter.setlistDataFromRecords(allRecords) else {
            throw SharingError.conversionFailed
        }

        let setlist = Setlist(
            title: setlistData["title"] as? String ?? "Untitled",
            performanceDate: setlistData["performanceDate"] as? Date,
            notes: setlistData["notes"] as? String
        )

        modelContext.insert(setlist)

        if let itemsData = setlistData["items"] as? [[String: Any]] {
            for itemData in itemsData {
                let item = SetlistItem(
                    order: itemData["order"] as? Int ?? 0,
                    title: itemData["title"] as? String ?? "Untitled",
                    key: itemData["key"] as? String,
                    tempo: itemData["tempo"] as? Int,
                    timeSignature: itemData["timeSignature"] as? String,
                    notes: itemData["notes"] as? String,
                    youtubeLink: itemData["youtubeLink"] as? String
                )

                if let sheetMusicImages = itemData["sheetMusicImages"] as? [Data] {
                    item.sheetMusicImages = sheetMusicImages
                }
                item.sectionPinsJSON = itemData["sectionPinsJSON"] as? String

                if let annotations = itemData["annotationDataPerImage"] as? [Data] {
                    item.annotationDataPerImage = annotations
                }

                item.setlist = setlist
                modelContext.insert(item)

                if let sectionsData = itemData["sectionsData"] as? [[String: Any]] {
                    for sectionDict in sectionsData {
                        guard let orderInt = sectionDict["order"] as? Int,
                              let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString) else { continue }

                        let section = SetlistItemSection(
                            type: sectionType,
                            order: orderInt,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.setlistItem = item
                        modelContext.insert(section)
                    }
                }
            }
        }

        let metadata = ShareMetadata(
            sharedEntityID: setlist.id,
            sharedEntityType: .setlist,
            shareRecordName: share.recordID.recordName,
            senderName: share.owner.userIdentity.nameComponents?.formatted(),
            isOwner: false
        )
        if let shareURL = share.url?.absoluteString {
            metadata.shareURL = shareURL
        }

        modelContext.insert(metadata)
        try modelContext.save()
    }

    // MARK: - Share Management

    /// 공유 삭제 (CKShare 삭제 + ShareMetadata 제거)
    func deleteShare(shareRecordName: String, modelContext: ModelContext) async throws {

        isSharing = true
        defer { isSharing = false }

        let recordID = CKRecord.ID(recordName: shareRecordName)

        do {
            _ = try await privateDatabase.deleteRecord(withID: recordID)

            let descriptor = FetchDescriptor<ShareMetadata>(
                predicate: #Predicate { $0.shareRecordName == shareRecordName }
            )

            if let metadata = try modelContext.fetch(descriptor).first {
                modelContext.delete(metadata)
                try modelContext.save()
            }

        } catch {
            sharingError = error
            throw error
        }
    }

    /// 엔티티의 기존 CKShare 조회
    func fetchShare(for entityID: UUID, modelContext: ModelContext) async throws -> CKShare? {
        let descriptor = FetchDescriptor<ShareMetadata>(
            predicate: #Predicate { $0.sharedEntityID == entityID && $0.isOwner == true }
        )

        guard let metadata = try modelContext.fetch(descriptor).first,
              let shareRecordName = metadata.shareRecordName else {
            return nil
        }

        let recordID = CKRecord.ID(recordName: shareRecordName)

        do {
            let record = try await privateDatabase.record(for: recordID)
            return record as? CKShare
        } catch {
            return nil
        }
    }

    /// 엔티티의 공유 URL 조회 (CloudKit URL 생성 대기, 최대 15회 × 2초 = 30초)
    func getShareURL(for entityID: UUID, modelContext: ModelContext) async throws -> URL {

        let descriptor = FetchDescriptor<ShareMetadata>(
            predicate: #Predicate { $0.sharedEntityID == entityID && $0.isOwner == true }
        )

        guard let metadata = try modelContext.fetch(descriptor).first else {
            throw SharingError.notFound
        }

        // 캐시된 URL이 있으면 즉시 반환
        if let cachedURL = metadata.shareURL, let url = URL(string: cachedURL) {
            return url
        }

        guard let shareRecordName = metadata.shareRecordName else {
            throw SharingError.invalidData(reason: LocalizedString.shareErrorNoShareRecordName.localized)
        }

        let recordID = CKRecord.ID(recordName: shareRecordName)

        // URL이 아직 없는 경우(CloudKit 생성 지연)와 네트워크 에러를 분리해서 처리
        var networkErrorCount = 0
        for attempt in 1...15 {
            do {
                let record = try await privateDatabase.record(for: recordID)

                guard let share = record as? CKShare else {
                    throw SharingError.unsupportedRecordType
                }

                if let shareURL = share.url {
                    metadata.shareURL = shareURL.absoluteString
                    return shareURL
                }

                // CloudKit이 URL을 아직 생성 중 — 2초 대기 후 재시도
                if attempt < 15 {
                    try await Task.sleep(nanoseconds: 2_000_000_000)
                }
            } catch let error as SharingError {
                throw error
            } catch {
                // 네트워크 에러는 최대 3회까지만 재시도
                networkErrorCount += 1
                if networkErrorCount >= 3 {
                    throw handleCloudKitError(error)
                }
                try await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }

        throw SharingError.invalidData(reason: LocalizedString.shareErrorNoShareURL.localized)
    }

    /// 슬러그로 공유 콘텐츠 타입 판별 (.song / .setlist / .songBundle)
    /// 네트워크 오류와 "레코드 없음"을 분리해서 처리
    func getSharedContentType(slug: String) async throws -> SharedEntityType {

        if ShareURLHelper.isSetlistBundleSlug(slug) {
            let predicate = NSPredicate(format: "shareSlug == %@", slug)
            let query = CKQuery(recordType: "PublicSharedSetlistBundle", predicate: predicate)
            do {
                let (bundleResults, _) = try await publicDatabase.records(matching: query, desiredKeys: ["shareSlug"])
                if !bundleResults.isEmpty { return .setlistBundle }
            } catch {
                if isNetworkError(error) { throw SharingError.networkError }
            }
        }

        if ShareURLHelper.isBundleSlug(slug) {
            let predicate = NSPredicate(format: "shareSlug == %@", slug)
            let query = CKQuery(recordType: "PublicSharedSongBundle", predicate: predicate)
            do {
                let (bundleResults, _) = try await publicDatabase.records(matching: query, desiredKeys: ["shareSlug"])
                if !bundleResults.isEmpty { return .songBundle }
            } catch {
                if isNetworkError(error) { throw SharingError.networkError }
                // 레코드 타입 없음 또는 기타 → 다음 쿼리 시도
            }
        }

        let isLegacy = UUID(uuidString: slug) != nil
        let fieldName = isLegacy ? "shareToken" : "shareSlug"

        let songPredicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let songQuery = CKQuery(recordType: "PublicSharedSong", predicate: songPredicate)
        do {
            let (songResults, _) = try await publicDatabase.records(matching: songQuery, desiredKeys: [fieldName])
            if !songResults.isEmpty { return .song }
        } catch {
            if isNetworkError(error) { throw SharingError.networkError }
            // 레코드 없음 또는 기타 → 다음 쿼리 시도
        }

        let setlistPredicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let setlistQuery = CKQuery(recordType: "PublicSharedSetlist", predicate: setlistPredicate)
        do {
            let (setlistResults, _) = try await publicDatabase.records(matching: setlistQuery, desiredKeys: [fieldName])
            if !setlistResults.isEmpty { return .setlist }
        } catch {
            if isNetworkError(error) { throw SharingError.networkError }
        }

        throw SharingError.notFound
    }

    /// CKError가 네트워크 연결 문제인지 확인
    private func isNetworkError(_ error: Error) -> Bool {
        guard let ckError = error as? CKError else { return false }
        return ckError.code == .networkUnavailable
            || ckError.code == .networkFailure
            || ckError.code == .serverResponseLost
    }

    // MARK: - Maintenance

    /// 중복 ShareMetadata 정리 (Song/Setlist 데이터에는 영향 없음)
    func cleanupDuplicateShareMetadata(modelContext: ModelContext) async throws {

        let allMetadata = try modelContext.fetch(FetchDescriptor<ShareMetadata>())

        let grouped = Dictionary(grouping: allMetadata) { metadata -> String in
            let idString = metadata.sharedEntityID?.uuidString ?? "nil"
            let ownerString = metadata.isOwner ? "owner" : "participant"
            return "\(idString)_\(ownerString)"
        }

        for (_, metadatas) in grouped where metadatas.count > 1 {
            let sorted = metadatas.sorted { $0.receivedAt > $1.receivedAt }
            for duplicate in sorted.dropFirst() {
                modelContext.delete(duplicate)
            }
        }

        try modelContext.save()
    }
}
