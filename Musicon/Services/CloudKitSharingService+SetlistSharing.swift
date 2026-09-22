//
//  CloudKitSharingService+SetlistSharing.swift
//  Musicon
//
//  콘티(Setlist) 관련 CloudKit 공유/내보내기/가져오기
//  - createShareForSetlist: CKShare 기반 Private 공유
//  - exportSetlistToPublic: Public DB 스냅샷 내보내기
//  - importSetlistFromPublic: Public DB에서 가져오기
//

import Foundation
import CloudKit
import SwiftData

extension CloudKitSharingService {

    // MARK: - Setlist Share Creation (Private DB)

    /// Create a CKShare for a Setlist (private sharing)
    func createShareForSetlist(_ setlist: Setlist, modelContext: ModelContext) async throws -> (CKShare, CKRecord) {

        isSharing = true
        defer { isSharing = false }

        try await validateSharingPrerequisites()
        try validateSetlist(setlist)

        guard let records = CloudKitRecordConverter.recordsFromSetlist(setlist),
              let setlistRecord = records.first else {
            throw SharingError.conversionFailed
        }

        do {
            let share = CKShare(rootRecord: setlistRecord)
            share[CKShare.SystemFieldKey.title] = setlist.title as CKRecordValue
            share.publicPermission = .none

            // Apple requirement: 모든 레코드 + CKShare를 동일 operation으로 저장
            let allRecords = records + [share]
            let (savedRecords, _) = try await privateDatabase.modifyRecords(
                saving: allRecords,
                deleting: []
            )

            var successfulRecords: [CKRecord] = []
            for (_, result) in savedRecords {
                if case .success(let record) = result {
                    successfulRecords.append(record)
                }
            }

            guard let savedSetlistRecord = successfulRecords.first(where: { $0.recordID == setlistRecord.recordID }) else {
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
                $0.sharedEntityID == setlist.id && $0.isOwner == true
            }

            if existingMetadata.isEmpty {
                let shareMetadata = ShareMetadata(
                    sharedEntityID: setlist.id,
                    sharedEntityType: .setlist,
                    shareRecordName: ckShare.recordID.recordName,
                    isOwner: true
                )
                modelContext.insert(shareMetadata)
            } else if let existing = existingMetadata.first {
                existing.shareURL = ckShare.url?.absoluteString
                existing.shareRecordName = ckShare.recordID.recordName
            }

            try modelContext.save()

            return (ckShare, savedSetlistRecord)

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Setlist Export (Public DB)

    /// Public DB에 콘티 스냅샷을 내보내고 공유 URL 반환
    func exportSetlistToPublic(
        setlist: Setlist,
        modelContext: ModelContext,
        includeAnnotations: Bool = true,
        includePins: Bool = true
    ) async throws -> URL {

        isSharing = true
        defer { isSharing = false }

        try await validateSharingPrerequisites()
        try validateSetlist(setlist)

        let record = CKRecord(recordType: "PublicSharedSetlist")
        let shareToken = UUID().uuidString

        guard let items = setlist.items else {
            throw SharingError.emptySetlist
        }

        let songTitles = items.map { $0.title }
        let (shareURL, shareSlug) = ShareURLHelper.generateSetlistShareURL(
            setlistTitle: setlist.title,
            songTitles: songTitles
        )

        record["title"] = setlist.title as CKRecordValue
        record["performanceDate"] = setlist.performanceDate as CKRecordValue?
        record["notes"] = setlist.notes as CKRecordValue?
        record["shareToken"] = shareToken as CKRecordValue
        record["shareSlug"] = shareSlug as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue

        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        var itemsData: [[String: Any]] = []
        var allSheetMusicImages: [Data] = []

        for item in items {
            var itemDict: [String: Any] = [
                "order": item.order,
                "title": item.title,
                "key": item.key as Any,
                "tempo": item.tempo as Any,
                "timeSignature": item.timeSignature as Any,
                "notes": item.notes as Any,
                "youtubeLink": item.youtubeLink as Any,
                "sheetMusicCount": item.sheetMusicImages.count
            ]

            if let sections = item.sections, !sections.isEmpty {
                let sectionsData = sections.compactMap { section -> [String: Any]? in
                    guard let type = section.type else { return nil }
                    return [
                        "type": type.rawValue,
                        "order": section.order,
                        "customLabel": section.customLabel as Any,
                        "customName": section.customName as Any
                    ]
                }
                itemDict["sections"] = sectionsData
            }

            if includePins, let pinsJSON = item.sectionPinsJSON {
                itemDict["sectionPinsJSON"] = pinsJSON
            }

            itemsData.append(itemDict)
            allSheetMusicImages.append(contentsOf: item.sheetMusicImages)
        }

        do {
            let itemsJSON = try JSONSerialization.data(withJSONObject: itemsData)
            record["itemsJSON"] = itemsJSON as CKRecordValue
        } catch {
            throw SharingError.conversionFailed
        }

        do {
            if !allSheetMusicImages.isEmpty {
                let assets = try createAssets(from: allSheetMusicImages)
                record["sheetMusicAssets"] = assets as CKRecordValue
            }

            let savedRecord = try await publicDatabase.save(record)

            let metadata = ShareMetadata(
                sharedEntityID: setlist.id,
                sharedEntityType: .setlist,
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

    // MARK: - Setlist Import (Public DB)

    /// Public DB에서 공유된 콘티 가져오기
    func importSetlistFromPublic(slug: String, into modelContext: ModelContext) async throws -> Setlist {

        isSharing = true
        defer { isSharing = false }

        let isLegacy = UUID(uuidString: slug) != nil
        let fieldName = isLegacy ? "shareToken" : "shareSlug"

        let predicate = NSPredicate(format: "%K == %@", fieldName, slug)
        let query = CKQuery(recordType: "PublicSharedSetlist", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            if let expiresAt = record["expiresAt"] as? Date, expiresAt < Date() {
                throw SharingError.invalidData(reason: LocalizedString.shareErrorLinkExpired.localized)
            }

            let setlist = Setlist(
                title: record["title"] as? String ?? "Untitled",
                performanceDate: record["performanceDate"] as? Date,
                notes: record["notes"] as? String
            )

            modelContext.insert(setlist)

            guard let itemsJSON = record["itemsJSON"] as? Data else {
                throw SharingError.conversionFailed
            }

            let itemsArray = (try? JSONSerialization.jsonObject(with: itemsJSON) as? [[String: Any]]) ?? []

            var allImages: [Data] = []
            if let assets = record["sheetMusicAssets"] as? [CKAsset],
               let images = try? loadImages(from: assets) {
                allImages = images
            }

            var imageIndex = 0

            for itemDict in itemsArray {
                let item = SetlistItem(
                    order: itemDict["order"] as? Int ?? 0,
                    title: itemDict["title"] as? String ?? "Untitled",
                    key: itemDict["key"] as? String,
                    tempo: itemDict["tempo"] as? Int,
                    timeSignature: itemDict["timeSignature"] as? String,
                    notes: itemDict["notes"] as? String,
                    youtubeLink: itemDict["youtubeLink"] as? String
                )

                let sheetMusicCount = itemDict["sheetMusicCount"] as? Int ?? 0
                if sheetMusicCount > 0 && imageIndex + sheetMusicCount <= allImages.count {
                    item.sheetMusicImages = Array(allImages[imageIndex..<imageIndex + sheetMusicCount])
                    imageIndex += sheetMusicCount
                }

                item.setlist = setlist
                modelContext.insert(item)

                if let sectionsData = itemDict["sections"] as? [[String: Any]] {
                    for sectionDict in sectionsData {
                        guard let typeString = sectionDict["type"] as? String,
                              let sectionType = SectionType(rawValue: typeString),
                              let order = sectionDict["order"] as? Int else { continue }

                        let section = SetlistItemSection(
                            type: sectionType,
                            order: order,
                            customLabel: sectionDict["customLabel"] as? String,
                            customName: sectionDict["customName"] as? String
                        )
                        section.setlistItem = item
                        modelContext.insert(section)
                    }
                }
            }

            try modelContext.save()

            return setlist

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }

    // MARK: - Setlist Bundle Export (다중 콘티)

    /// 여러 콘티를 번들로 Public DB에 내보내기
    func exportSetlistBundleToPublic(setlists: [Setlist], modelContext: ModelContext) async throws -> URL {
        guard !setlists.isEmpty else { throw SharingError.emptySetlist }

        isSharing = true
        defer { isSharing = false }

        try await validateSharingPrerequisites()
        for setlist in setlists { try validateSetlist(setlist) }

        let record = CKRecord(recordType: "PublicSharedSetlistBundle")
        let shareToken = UUID().uuidString
        let setlistTitles = setlists.map { $0.title }
        let (shareURL, shareSlug) = ShareURLHelper.generateSetlistBundleShareURL(setlistTitles: setlistTitles)

        record["setlistCount"] = setlists.count as CKRecordValue
        record["shareToken"] = shareToken as CKRecordValue
        record["shareSlug"] = shareSlug as CKRecordValue
        record["sharedAt"] = Date() as CKRecordValue
        if let expiresAt = Calendar.current.date(byAdding: .day, value: 30, to: Date()) {
            record["expiresAt"] = expiresAt as CKRecordValue
        }

        var setlistsData: [[String: Any]] = []
        var allSheetMusicImages: [Data] = []

        for setlist in setlists {
            var itemsData: [[String: Any]] = []
            let items = (setlist.items ?? []).sorted { $0.order < $1.order }
            for item in items {
                var itemDict: [String: Any] = [
                    "order": item.order,
                    "title": item.title,
                    "key": item.key as Any,
                    "tempo": item.tempo as Any,
                    "timeSignature": item.timeSignature as Any,
                    "notes": item.notes as Any,
                    "youtubeLink": item.youtubeLink as Any,
                    "sheetMusicCount": item.sheetMusicImages.count
                ]
                if let sections = item.sections, !sections.isEmpty {
                    itemDict["sections"] = sections.compactMap { section -> [String: Any]? in
                        guard let type = section.type else { return nil }
                        return [
                            "type": type.rawValue,
                            "order": section.order,
                            "customLabel": section.customLabel as Any,
                            "customName": section.customName as Any
                        ]
                    }
                }
                itemsData.append(itemDict)
                allSheetMusicImages.append(contentsOf: item.sheetMusicImages)
            }

            var setlistDict: [String: Any] = [
                "title": setlist.title,
                "notes": setlist.notes as Any,
                "items": itemsData
            ]
            // JSON 은 Date 직렬화 불가 → epoch(Double) 로 저장
            if let date = setlist.performanceDate {
                setlistDict["performanceDate"] = date.timeIntervalSince1970
            }
            setlistsData.append(setlistDict)
        }

        do {
            let setlistsJSON = try JSONSerialization.data(withJSONObject: setlistsData)
            record["setlistsJSON"] = setlistsJSON as CKRecordValue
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

    // MARK: - Setlist Bundle Import (다중 콘티)

    /// Public DB에서 공유된 콘티 번들 가져오기
    func importSetlistBundleFromPublic(slug: String, into modelContext: ModelContext) async throws -> [Setlist] {
        isSharing = true
        defer { isSharing = false }

        // 저장된 shareSlug 는 "setbundle/" 접두사를 포함 → 전체 슬러그로 조회 (곡 번들과 동일 교훈)
        let predicate = NSPredicate(format: "shareSlug == %@", slug)
        let query = CKQuery(recordType: "PublicSharedSetlistBundle", predicate: predicate)

        do {
            let (results, _) = try await publicDatabase.records(matching: query)

            guard let firstResult = results.first,
                  case .success(let record) = firstResult.1 else {
                throw SharingError.notFound
            }

            if let expiresAt = record["expiresAt"] as? Date, expiresAt < Date() {
                throw SharingError.invalidData(reason: LocalizedString.shareErrorLinkExpired.localized)
            }

            guard let setlistsJSON = record["setlistsJSON"] as? Data else {
                throw SharingError.conversionFailed
            }
            let setlistsArray = (try? JSONSerialization.jsonObject(with: setlistsJSON) as? [[String: Any]]) ?? []

            var allImages: [Data] = []
            if let assets = record["sheetMusicAssets"] as? [CKAsset],
               let images = try? loadImages(from: assets) {
                allImages = images
            }
            var imageIndex = 0

            var createdSetlists: [Setlist] = []

            for setlistDict in setlistsArray {
                let date = (setlistDict["performanceDate"] as? Double).map { Date(timeIntervalSince1970: $0) }
                let setlist = Setlist(
                    title: setlistDict["title"] as? String ?? "Untitled",
                    performanceDate: date,
                    notes: setlistDict["notes"] as? String
                )
                modelContext.insert(setlist)

                let itemsArray = setlistDict["items"] as? [[String: Any]] ?? []
                for itemDict in itemsArray {
                    let item = SetlistItem(
                        order: itemDict["order"] as? Int ?? 0,
                        title: itemDict["title"] as? String ?? "Untitled",
                        key: itemDict["key"] as? String,
                        tempo: itemDict["tempo"] as? Int,
                        timeSignature: itemDict["timeSignature"] as? String,
                        notes: itemDict["notes"] as? String,
                        youtubeLink: itemDict["youtubeLink"] as? String
                    )

                    let sheetMusicCount = itemDict["sheetMusicCount"] as? Int ?? 0
                    if sheetMusicCount > 0 && imageIndex + sheetMusicCount <= allImages.count {
                        item.sheetMusicImages = Array(allImages[imageIndex..<imageIndex + sheetMusicCount])
                        imageIndex += sheetMusicCount
                    }

                    item.setlist = setlist
                    modelContext.insert(item)

                    if let sectionsData = itemDict["sections"] as? [[String: Any]] {
                        for sectionDict in sectionsData {
                            guard let typeString = sectionDict["type"] as? String,
                                  let sectionType = SectionType(rawValue: typeString),
                                  let order = sectionDict["order"] as? Int else { continue }
                            let section = SetlistItemSection(
                                type: sectionType,
                                order: order,
                                customLabel: sectionDict["customLabel"] as? String,
                                customName: sectionDict["customName"] as? String
                            )
                            section.setlistItem = item
                            modelContext.insert(section)
                        }
                    }
                }

                createdSetlists.append(setlist)
            }

            try modelContext.save()
            return createdSetlists

        } catch {
            let handledError = handleCloudKitError(error)
            sharingError = handledError
            throw handledError
        }
    }
}
