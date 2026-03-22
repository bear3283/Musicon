//
//  CloudKitRecordConverter.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  Converts Song/Setlist models to CloudKit CKRecord format
//

import Foundation
import CloudKit
import SwiftData

/// Converts SwiftData models to CloudKit records and vice versa
/// This handles the serialization of Song and Setlist data for sharing
struct CloudKitRecordConverter {

    // MARK: - Record Type Names

    enum RecordType: String {
        case song = "Song"
        case setlist = "Setlist"
        case setlistItem = "SetlistItem"
    }

    // MARK: - Song Conversion

    /// Convert Song model to CKRecord for sharing
    /// - Parameters:
    ///   - song: The Song to convert
    ///   - includeAnnotations: Include PencilKit annotation data (default false)
    /// - Returns: CKRecord representation of the song, or nil if conversion fails
    static func recordFromSong(_ song: Song, includeAnnotations: Bool = false) -> CKRecord? {
        let record = CKRecord(recordType: RecordType.song.rawValue)

        // Basic properties
        record["id"] = song.id.uuidString as CKRecordValue
        record["title"] = song.title as CKRecordValue
        record["createdAt"] = song.createdAt as CKRecordValue
        record["updatedAt"] = song.updatedAt as CKRecordValue

        // Optional music properties
        if let key = song.key {
            record["key"] = key as CKRecordValue
        }
        if let tempo = song.tempo {
            record["tempo"] = tempo as CKRecordValue
        }
        if let timeSignature = song.timeSignature {
            record["timeSignature"] = timeSignature as CKRecordValue
        }
        if let notes = song.notes {
            record["notes"] = notes as CKRecordValue
        }
        if let youtubeLink = song.youtubeLink {
            record["youtubeLink"] = youtubeLink as CKRecordValue
        }
        if let sectionPinsJSON = song.sectionPinsJSON {
            record["sectionPinsJSON"] = sectionPinsJSON as CKRecordValue
        }

        // Sections - serialize to JSON
        if let sections = song.sections, !sections.isEmpty {
            let sectionsData = sections.map { section in
                [
                    "id": section.id.uuidString,
                    "type": section.type?.rawValue ?? "verse",
                    "order": section.order,
                    "customLabel": section.customLabel as Any,
                    "customName": section.customName as Any
                ] as [String: Any]
            }

            if let jsonData = try? JSONSerialization.data(withJSONObject: sectionsData),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                record["sectionsJSON"] = jsonString as CKRecordValue
            }
        }

        // Sheet music images as CKAssets
        if !song.sheetMusicImages.isEmpty {
            let assets = song.sheetMusicImages.compactMap { imageData -> CKAsset? in
                // Create temporary file for CKAsset
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("jpg")

                do {
                    try imageData.write(to: tempURL)
                    return CKAsset(fileURL: tempURL)
                } catch {
                    return nil
                }
            }

            // Store assets in numbered fields (CKRecord doesn't support arrays of assets directly)
            for (index, asset) in assets.enumerated() {
                record["sheetMusicImage_\(index)"] = asset
            }
            record["sheetMusicImageCount"] = assets.count as CKRecordValue
        }

        // 필기 데이터 (includeAnnotations == true일 때만)
        if includeAnnotations {
            let nonEmptyAnnotations = song.annotationDataPerImage.enumerated().filter { !$0.element.isEmpty }
            if !nonEmptyAnnotations.isEmpty {
                for (index, data) in nonEmptyAnnotations {
                    let tempURL = FileManager.default.temporaryDirectory
                        .appendingPathComponent(UUID().uuidString)
                        .appendingPathExtension("annotation")
                    do {
                        try data.write(to: tempURL)
                        record["annotation_\(index)"] = CKAsset(fileURL: tempURL)
                    } catch { continue }
                }
                record["annotationCount"] = nonEmptyAnnotations.count as CKRecordValue
            }
        }

        return record
    }

    /// Convert CKRecord back to Song model data
    /// - Parameter record: The CKRecord to convert
    /// - Returns: Dictionary of Song properties, or nil if conversion fails
    static func songDataFromRecord(_ record: CKRecord) -> [String: Any]? {
        guard record.recordType == RecordType.song.rawValue else { return nil }

        var songData: [String: Any] = [:]

        // Required properties
        guard let idString = record["id"] as? String,
              let id = UUID(uuidString: idString),
              let title = record["title"] as? String,
              let createdAt = record["createdAt"] as? Date,
              let updatedAt = record["updatedAt"] as? Date else {
            return nil
        }

        songData["id"] = id
        songData["title"] = title
        songData["createdAt"] = createdAt
        songData["updatedAt"] = updatedAt

        // Optional properties
        songData["key"] = record["key"] as? String
        songData["tempo"] = record["tempo"] as? Int
        songData["timeSignature"] = record["timeSignature"] as? String
        songData["notes"] = record["notes"] as? String
        songData["youtubeLink"] = record["youtubeLink"] as? String
        songData["sectionPinsJSON"] = record["sectionPinsJSON"] as? String

        // Sections - deserialize from JSON
        if let sectionsJSON = record["sectionsJSON"] as? String,
           let jsonData = sectionsJSON.data(using: .utf8),
           let sectionsArray = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] {
            songData["sectionsData"] = sectionsArray
        }

        // Sheet music images
        if let imageCount = record["sheetMusicImageCount"] as? Int, imageCount > 0 {
            var images: [Data] = []
            for index in 0..<imageCount {
                if let asset = record["sheetMusicImage_\(index)"] as? CKAsset,
                   let fileURL = asset.fileURL,
                   let imageData = try? Data(contentsOf: fileURL) {
                    images.append(imageData)
                }
            }
            songData["sheetMusicImages"] = images
        }

        // 필기 데이터 — annotation_N 필드에서 복원 (없으면 빈 배열)
        if let annotationCount = record["annotationCount"] as? Int, annotationCount > 0 {
            // 인덱스별로 sparse 저장이므로 최대 인덱스까지 빈 Data로 채움
            var maxIndex = 0
            var indexedAnnotations: [Int: Data] = [:]
            for index in 0..<20 {  // 악보 최대 10장 × 여유
                if let asset = record["annotation_\(index)"] as? CKAsset,
                   let fileURL = asset.fileURL,
                   let data = try? Data(contentsOf: fileURL), !data.isEmpty {
                    indexedAnnotations[index] = data
                    maxIndex = max(maxIndex, index)
                }
            }
            if !indexedAnnotations.isEmpty {
                var annotations = [Data](repeating: Data(), count: maxIndex + 1)
                for (index, data) in indexedAnnotations { annotations[index] = data }
                songData["annotationDataPerImage"] = annotations
            }
        }

        return songData
    }

    // MARK: - Setlist Conversion

    /// Convert Setlist model to CKRecord for sharing
    /// - Parameters:
    ///   - setlist: The Setlist to convert
    ///   - includeAnnotations: Include PencilKit annotation data (default false)
    /// - Returns: Array of CKRecords (setlist + items), or nil if conversion fails
    static func recordsFromSetlist(_ setlist: Setlist, includeAnnotations: Bool = false) -> [CKRecord]? {
        var records: [CKRecord] = []

        // Create setlist record
        let setlistRecord = CKRecord(recordType: RecordType.setlist.rawValue)
        setlistRecord["id"] = setlist.id.uuidString as CKRecordValue
        setlistRecord["title"] = setlist.title as CKRecordValue
        setlistRecord["createdAt"] = setlist.createdAt as CKRecordValue
        setlistRecord["updatedAt"] = setlist.updatedAt as CKRecordValue

        if let notes = setlist.notes {
            setlistRecord["notes"] = notes as CKRecordValue
        }
        if let performanceDate = setlist.performanceDate {
            setlistRecord["performanceDate"] = performanceDate as CKRecordValue
        }

        records.append(setlistRecord)

        // Create records for each setlist item
        guard let items = setlist.items else { return records }

        for item in items {
            let itemRecord = CKRecord(recordType: RecordType.setlistItem.rawValue)
            itemRecord["id"] = item.id.uuidString as CKRecordValue
            itemRecord["order"] = item.order as CKRecordValue

            // Reference to parent setlist
            let setlistReference = CKRecord.Reference(recordID: setlistRecord.recordID, action: .deleteSelf)
            itemRecord["setlist"] = setlistReference as CKRecordValue

            // Song properties (embedded, not referenced)
            itemRecord["title"] = item.title as CKRecordValue

            if let key = item.key {
                itemRecord["key"] = key as CKRecordValue
            }
            if let tempo = item.tempo {
                itemRecord["tempo"] = tempo as CKRecordValue
            }
            if let timeSignature = item.timeSignature {
                itemRecord["timeSignature"] = timeSignature as CKRecordValue
            }
            if let notes = item.notes {
                itemRecord["notes"] = notes as CKRecordValue
            }
            if let youtubeLink = item.youtubeLink {
                itemRecord["youtubeLink"] = youtubeLink as CKRecordValue
            }
            if let sectionPinsJSON = item.sectionPinsJSON {
                itemRecord["sectionPinsJSON"] = sectionPinsJSON as CKRecordValue
            }

            // Sections - serialize to JSON
            if let sections = item.sections, !sections.isEmpty {
                let sectionsData = sections.map { section in
                    [
                        "id": section.id.uuidString,
                        "type": section.type?.rawValue ?? "verse",
                        "order": section.order,
                        "customLabel": section.customLabel as Any,
                        "customName": section.customName as Any
                    ] as [String: Any]
                }

                if let jsonData = try? JSONSerialization.data(withJSONObject: sectionsData),
                   let jsonString = String(data: jsonData, encoding: .utf8) {
                    itemRecord["sectionsJSON"] = jsonString as CKRecordValue
                }
            }

            // Sheet music images as CKAssets
            if !item.sheetMusicImages.isEmpty {
                let assets = item.sheetMusicImages.compactMap { imageData -> CKAsset? in
                    let tempURL = FileManager.default.temporaryDirectory
                        .appendingPathComponent(UUID().uuidString)
                        .appendingPathExtension("jpg")

                    do {
                        try imageData.write(to: tempURL)
                        return CKAsset(fileURL: tempURL)
                    } catch {
                        return nil
                    }
                }

                for (index, asset) in assets.enumerated() {
                    itemRecord["sheetMusicImage_\(index)"] = asset
                }
                itemRecord["sheetMusicImageCount"] = assets.count as CKRecordValue
            }

            // 필기 데이터 (includeAnnotations == true일 때만)
            if includeAnnotations {
                let nonEmptyAnnotations = item.annotationDataPerImage.enumerated().filter { !$0.element.isEmpty }
                if !nonEmptyAnnotations.isEmpty {
                    for (index, data) in nonEmptyAnnotations {
                        let tempURL = FileManager.default.temporaryDirectory
                            .appendingPathComponent(UUID().uuidString)
                            .appendingPathExtension("annotation")
                        do {
                            try data.write(to: tempURL)
                            itemRecord["annotation_\(index)"] = CKAsset(fileURL: tempURL)
                        } catch { continue }
                    }
                    itemRecord["annotationCount"] = nonEmptyAnnotations.count as CKRecordValue
                }
            }

            records.append(itemRecord)
        }

        return records
    }

    /// Convert CKRecords back to Setlist model data
    /// - Parameter records: Array of CKRecords (setlist + items)
    /// - Returns: Dictionary containing setlist data and items data
    static func setlistDataFromRecords(_ records: [CKRecord]) -> [String: Any]? {
        // Find setlist record
        guard let setlistRecord = records.first(where: { $0.recordType == RecordType.setlist.rawValue }) else {
            return nil
        }

        // Extract setlist properties
        guard let idString = setlistRecord["id"] as? String,
              let id = UUID(uuidString: idString),
              let title = setlistRecord["title"] as? String,
              let createdAt = setlistRecord["createdAt"] as? Date,
              let updatedAt = setlistRecord["updatedAt"] as? Date else {
            return nil
        }

        var setlistData: [String: Any] = [
            "id": id,
            "title": title,
            "createdAt": createdAt,
            "updatedAt": updatedAt
        ]

        setlistData["notes"] = setlistRecord["notes"] as? String
        setlistData["performanceDate"] = setlistRecord["performanceDate"] as? Date

        // Extract items
        let itemRecords = records.filter { $0.recordType == RecordType.setlistItem.rawValue }
        var itemsData: [[String: Any]] = []

        for itemRecord in itemRecords {
            guard let idString = itemRecord["id"] as? String,
                  let id = UUID(uuidString: idString),
                  let order = itemRecord["order"] as? Int,
                  let title = itemRecord["title"] as? String else {
                continue
            }

            var itemData: [String: Any] = [
                "id": id,
                "order": order,
                "title": title
            ]

            itemData["key"] = itemRecord["key"] as? String
            itemData["tempo"] = itemRecord["tempo"] as? Int
            itemData["timeSignature"] = itemRecord["timeSignature"] as? String
            itemData["notes"] = itemRecord["notes"] as? String
            itemData["youtubeLink"] = itemRecord["youtubeLink"] as? String
            itemData["sectionPinsJSON"] = itemRecord["sectionPinsJSON"] as? String

            // Sections - deserialize from JSON
            if let sectionsJSON = itemRecord["sectionsJSON"] as? String,
               let jsonData = sectionsJSON.data(using: .utf8),
               let sectionsArray = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] {
                itemData["sectionsData"] = sectionsArray
            }

            // Sheet music images
            if let imageCount = itemRecord["sheetMusicImageCount"] as? Int, imageCount > 0 {
                var images: [Data] = []
                for index in 0..<imageCount {
                    if let asset = itemRecord["sheetMusicImage_\(index)"] as? CKAsset,
                       let fileURL = asset.fileURL,
                       let imageData = try? Data(contentsOf: fileURL) {
                        images.append(imageData)
                    }
                }
                itemData["sheetMusicImages"] = images
            }

            // 필기 데이터 — annotation_N 필드에서 복원
            if let annotationCount = itemRecord["annotationCount"] as? Int, annotationCount > 0 {
                var maxIndex = 0
                var indexedAnnotations: [Int: Data] = [:]
                for index in 0..<20 {
                    if let asset = itemRecord["annotation_\(index)"] as? CKAsset,
                       let fileURL = asset.fileURL,
                       let data = try? Data(contentsOf: fileURL), !data.isEmpty {
                        indexedAnnotations[index] = data
                        maxIndex = max(maxIndex, index)
                    }
                }
                if !indexedAnnotations.isEmpty {
                    var annotations = [Data](repeating: Data(), count: maxIndex + 1)
                    for (index, data) in indexedAnnotations { annotations[index] = data }
                    itemData["annotationDataPerImage"] = annotations
                }
            }

            itemsData.append(itemData)
        }

        setlistData["items"] = itemsData
        return setlistData
    }
}
