# Musicon Sharing Feature Design Document

**Version**: 2.0
**Date**: 2026-01-04
**Project Version**: 1.4.1
**Status**: Architecture Design

---

## Executive Summary

This document outlines the architecture and implementation plan for adding CloudKit-based private sharing to the Musicon iOS app. The design focuses on:

- **Zero Schema Modifications**: No changes to existing SwiftData models to prevent data loss
- **CloudKit-Only Backend**: No separate server infrastructure required
- **Private Sharing**: Share Songs and Setlists with specific people only
- **Data Safety First**: 100% guarantee of existing data preservation
- **User-Friendly Experience**: Seamless sharing for users with and without the app

### Critical Design Constraints

1. **NO SwiftData Schema Changes**: The v1.4 data loss incident demonstrated the catastrophic impact of schema modifications
2. **Separation of Concerns**: CloudKit sharing layer operates independently from local SwiftData storage
3. **Read-Only Sharing Model**: Shared data is read-only snapshots to prevent synchronization conflicts
4. **Setlist Integrity**: When sharing a Setlist, all songs remain together as a unit

---

## Table of Contents

1. [Current System Analysis](#1-current-system-analysis)
2. [CloudKit Architecture](#2-cloudkit-architecture)
3. [Sharing Flow Design](#3-sharing-flow-design)
4. [Data Safety Guarantees](#4-data-safety-guarantees)
5. [Implementation Plan](#5-implementation-plan)
6. [Critical Warnings & Constraints](#6-critical-warnings--constraints)
7. [Testing Requirements](#7-testing-requirements)
8. [References](#8-references)

---

## 1. Current System Analysis

### 1.1 Data Model Relationships

```
Song (Local SwiftData)
├── id: UUID
├── title, tempo, key, timeSignature, notes, youtubeLink
├── sheetMusicImages: [Data] @Attribute(.externalStorage) ⚠️ CRITICAL
└── sections: [SongSection]? (cascade delete)

Setlist (Local SwiftData)
├── id: UUID
├── title, createdAt, updatedAt, performanceDate, notes
└── items: [SetlistItem]? (cascade delete)
    └── SetlistItem
        ├── id: UUID
        ├── order: Int
        ├── originalSong: Song? (reference, optional)
        ├── Cloned data: title, key, tempo, timeSignature, notes, youtubeLink
        ├── sheetMusicImages: [Data] @Attribute(.externalStorage) ⚠️ CRITICAL
        └── sections: [SetlistItemSection]? (cascade delete)

SongSection / SetlistItemSection
├── id: UUID
├── type: SectionType? (enum: verse, chorus, bridge, etc.)
├── order: Int
├── customLabel, customName
```

### 1.2 Storage Patterns

**External Storage for Binary Data**:
```swift
@Attribute(.externalStorage)
var sheetMusicImages: [Data] = []
```

This attribute MUST NOT be removed or modified. It was the cause of the v1.4 data loss incident when accidentally removed, changing the storage location from external to inline and breaking SwiftData migration.

**CloudKit Integration Status**:
- Currently using `ModelConfiguration(cloudKitDatabase: .automatic)`
- CloudKit enabled for cross-device sync (iPad ↔ iPhone)
- Container: `iCloud.com.bear3745.Musicon.v2`
- CloudKitManager exists but only monitors account status

### 1.3 Critical Constraints

From `DATABASE_MIGRATION_GUIDE.md`:

**DANGEROUS OPERATIONS** (Absolutely Forbidden):
- ❌ Removing `@Attribute(.externalStorage)` from sheetMusicImages
- ❌ Removing models from Schema in MusiconApp.swift
- ❌ Renaming model classes
- ❌ Changing property types
- ❌ Removing required properties
- ❌ Modifying `@Relationship` delete rules without extensive testing

**SAFE OPERATIONS** (Allowed):
- ✅ Adding NEW models to Schema
- ✅ Adding NEW optional properties to existing models
- ✅ Adding NEW relationships (optional)
- ✅ Modifying computed properties and methods

---

## 2. CloudKit Architecture

### 2.1 Architecture Overview

**Key Decision**: Use CloudKit Records directly, NOT SwiftData models, for sharing.

```
┌─────────────────────────────────────────────────────────────────┐
│                    MUSICON APP ARCHITECTURE                      │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌────────────────────────────────────────────────────────┐    │
│  │            LOCAL LAYER (SwiftData)                      │    │
│  │  ┌──────────┐  ┌──────────┐  ┌────────────────────┐   │    │
│  │  │  Song    │  │ Setlist  │  │   SetlistItem      │   │    │
│  │  │ (Owner)  │  │ (Owner)  │──│  (Cloned data)     │   │    │
│  │  └──────────┘  └──────────┘  └────────────────────┘   │    │
│  │       │              │                  │               │    │
│  │       │              │                  │               │    │
│  │       ▼              ▼                  ▼               │    │
│  │  [NO SCHEMA MODIFICATIONS - PRESERVE ALL DATA]         │    │
│  └────────────────────────────────────────────────────────┘    │
│                          │                                      │
│                          │ Read-Only Snapshot                   │
│                          ▼                                      │
│  ┌────────────────────────────────────────────────────────┐    │
│  │         SHARING LAYER (CloudKit Records)               │    │
│  │                                                         │    │
│  │  ┌─────────────────────────────────────────────────┐  │    │
│  │  │ SharedSong (CKRecord)                           │  │    │
│  │  │ - title, tempo, key, timeSignature, notes       │  │    │
│  │  │ - youtubeLink                                   │  │    │
│  │  │ - sheetMusicImages (CKAsset array)             │  │    │
│  │  │ - sections (JSON string)                        │  │    │
│  │  └─────────────────────────────────────────────────┘  │    │
│  │                                                         │    │
│  │  ┌─────────────────────────────────────────────────┐  │    │
│  │  │ SharedSetlist (CKRecord)                        │  │    │
│  │  │ - title, performanceDate, notes                 │  │    │
│  │  │ - items (Reference array to SharedSong)        │  │    │
│  │  │ - itemsMetadata (JSON: order, custom notes)    │  │    │
│  │  └─────────────────────────────────────────────────┘  │    │
│  │                                                         │    │
│  │  ┌─────────────────────────────────────────────────┐  │    │
│  │  │ CKShare                                         │  │    │
│  │  │ - shareURL: URL                                 │  │    │
│  │  │ - rootRecord: SharedSong OR SharedSetlist       │  │    │
│  │  │ - participants: [CKShareParticipant]            │  │    │
│  │  │ - publicPermission: .none (private only)        │  │    │
│  │  └─────────────────────────────────────────────────┘  │    │
│  └────────────────────────────────────────────────────────┘    │
│                          │                                      │
│                          │ CKShare URL                          │
│                          ▼                                      │
│  ┌────────────────────────────────────────────────────────┐    │
│  │         RECEIVER LAYER (Read-Only Import)              │    │
│  │                                                         │    │
│  │  Receiver accepts share → CloudKit downloads records   │    │
│  │  → Convert CKRecord to SwiftData models                │    │
│  │  → Save to LOCAL database as NEW entities              │    │
│  │  → Mark as "shared" (metadata flag)                    │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 CloudKit Record Schema

**IMPORTANT**: These are NEW CloudKit record types, NOT SwiftData models. They exist only in CloudKit, not in the local database schema.

#### SharedSong Record Type

```swift
// This is a CKRecord, NOT a SwiftData @Model
RecordType: "SharedSong"

Fields:
- title: String
- tempo: Int64? (nullable)
- key: String? (nullable)
- timeSignature: String? (nullable)
- notes: String? (nullable)
- youtubeLink: String? (nullable)
- sheetMusicImages: [CKAsset] (array of image assets)
- sectionsJSON: String (JSON-encoded array of sections)
  Example: "[{\"id\":\"uuid\",\"type\":\"verse\",\"order\":0,\"customLabel\":\"1\"}]"
- createdAt: Date
- originalSongID: String (UUID from source Song)
```

**Binary Data Handling**:
```swift
// Convert SwiftData images to CloudKit assets
func convertToCloudKitAssets(_ images: [Data]) -> [CKAsset] {
    images.enumerated().map { index, imageData in
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("sheet_\(UUID().uuidString).jpg")
        try? imageData.write(to: tempURL)
        return CKAsset(fileURL: tempURL)
    }
}
```

#### SharedSetlist Record Type

```swift
// This is a CKRecord, NOT a SwiftData @Model
RecordType: "SharedSetlist"

Fields:
- title: String
- createdAt: Date
- performanceDate: Date? (nullable)
- notes: String? (nullable)
- itemsReferences: [CKRecord.Reference] (array of SharedSong references)
- itemsMetadataJSON: String (JSON-encoded array of SetlistItem metadata)
  Example: "[{\"songID\":\"uuid\",\"order\":0,\"customNotes\":\"A키로 변경\"}]"
- originalSetlistID: String (UUID from source Setlist)
```

**Setlist Item Metadata JSON Schema**:
```json
[
  {
    "songID": "uuid-string",
    "order": 0,
    "customNotes": "Optional notes specific to this setlist item",
    "customTempo": 120,
    "customKey": "A",
    "sectionsJSON": "[{...}]"
  }
]
```

### 2.3 CKShare Configuration

```swift
// Private sharing only
let share = CKShare(rootRecord: sharedRecord)
share.publicPermission = .none  // NOT accessible without invitation

// Participant permissions
let participant = CKShare.Participant()
participant.permission = .readOnly  // OR .readWrite (future)
participant.role = .privateUser

// Add to share
share.addParticipant(participant)
```

### 2.4 Sync Strategy: Read-Only Snapshot Model

**Critical Decision**: Shared data is a ONE-TIME snapshot, NOT synchronized.

**Rationale**:
1. **Data Safety**: Prevents conflicts with local SwiftData storage
2. **Simplicity**: No complex merge logic or conflict resolution
3. **Performance**: No background sync overhead
4. **User Expectation**: Clear mental model (shared = copy, not live link)

**Flow**:
```
Sender Creates Share
    ↓
CloudKit stores snapshot of current state
    ↓
Receiver accepts share
    ↓
CloudKit downloads snapshot
    ↓
App converts to SwiftData models
    ↓
Saved as NEW local entities (not linked to sender's changes)
```

**Future Enhancement** (Out of Scope for v1):
- Add "Update from Source" button to manually re-import updated versions
- Track share metadata to enable update checks

---

## 3. Sharing Flow Design

### 3.1 Sharing a Song

```
┌─────────────────────────────────────────────────────────────┐
│                   SHARE SONG FLOW                            │
└─────────────────────────────────────────────────────────────┘

USER ACTION                          SYSTEM PROCESSING
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

1. User taps "Share" on Song     →  SongDetailView presents ShareSheet
   detail view
                                     ┌─────────────────────────┐
                                     │ Share Options:          │
2. User selects share method     ←  │ • Messages              │
   (Messages, Mail, AirDrop, Copy)  │ • Mail                  │
                                     │ • AirDrop               │
                                     │ • Copy Link             │
                                     └─────────────────────────┘

3. Tap "Share"                   →  CloudKitSharingService.shareSong()
                                     │
                                     ├─ Convert Song → SharedSong CKRecord
                                     │  • Copy all properties
                                     │  • Convert images to CKAssets
                                     │  • Encode sections to JSON
                                     │
                                     ├─ Create CKShare
                                     │  • share.publicPermission = .none
                                     │  • share.rootRecord = sharedSongRecord
                                     │
                                     ├─ Save to CloudKit
                                     │  • CKModifyRecordsOperation
                                     │  • Save SharedSong + CKShare
                                     │
                                     └─ Get share URL
                                        • share.url property

4. Share URL via selected method ←  UIActivityViewController
                                     • URL contains shareToken

5. Receiver taps link            →  Universal Link opens app
                                     │
                                     ├─ App extracts CKShareMetadata
                                     │
                                     └─ Show AcceptShareView

6. Receiver sees preview         ←  Display song info
   • Song title                      • Title, key, tempo
   • Thumbnail (first sheet)         • Section structure
   • Sender name                     • Sender identity

7. Tap "Add to My Songs"         →  Accept share flow
                                     │
                                     ├─ CKAcceptSharesOperation
                                     │
                                     ├─ Download SharedSong record
                                     │
                                     ├─ Convert CKRecord → Song
                                     │  • Create NEW Song entity
                                     │  • Convert CKAssets to Data
                                     │  • Decode sections JSON
                                     │  • Mark with shareMetadata
                                     │
                                     └─ Save to local SwiftData

8. Song appears in "Shared Songs"  ← SongListView shows new song
   section                           with "Shared" badge
```

### 3.2 Sharing a Setlist

```
┌─────────────────────────────────────────────────────────────┐
│                  SHARE SETLIST FLOW                          │
└─────────────────────────────────────────────────────────────┘

USER ACTION                          SYSTEM PROCESSING
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

1. User taps "Share" on Setlist  →  SetlistDetailView presents ShareSheet
   detail view

2. User selects share method     ←  Share options dialog

3. Tap "Share"                   →  CloudKitSharingService.shareSetlist()
                                     │
                                     ├─ For each SetlistItem:
                                     │  │
                                     │  ├─ Create SharedSong CKRecord
                                     │  │  • Include item-specific notes
                                     │  │  • Use cloned images/sections
                                     │  │
                                     │  └─ Save SharedSong to CloudKit
                                     │
                                     ├─ Create SharedSetlist CKRecord
                                     │  • Add references to all SharedSongs
                                     │  • Encode items metadata (order, notes)
                                     │  • Preserve setlist-level info
                                     │
                                     ├─ Create CKShare
                                     │  • share.rootRecord = sharedSetlistRecord
                                     │  • All SharedSongs auto-included
                                     │
                                     └─ Save to CloudKit

4. Share URL via selected method ←  UIActivityViewController

5. Receiver taps link            →  Universal Link opens app
                                     │
                                     └─ Show AcceptShareView

6. Receiver sees preview         ←  Display setlist info
   • Setlist title                   • Title, performance date
   • Song count                      • Song list preview
   • First 3 song titles             • Sender identity
   • Sender name

7. Tap "Add to My Setlists"      →  Accept share flow
                                     │
                                     ├─ CKAcceptSharesOperation
                                     │
                                     ├─ Download SharedSetlist + all SharedSongs
                                     │
                                     ├─ Convert to SwiftData models
                                     │  │
                                     │  ├─ Create NEW Setlist
                                     │  │
                                     │  ├─ For each SharedSong:
                                     │  │  ├─ Create SetlistItem (NOT Song)
                                     │  │  │  • Clone all data locally
                                     │  │  │  • No originalSong reference
                                     │  │  │  • Preserve item order/notes
                                     │  │  │
                                     │  │  └─ Convert images/sections
                                     │  │
                                     │  └─ Link items to setlist
                                     │
                                     └─ Save to local SwiftData

8. Setlist appears in "Shared     ← SetlistListView shows new setlist
   Setlists" section                 with "Shared" badge
```

### 3.3 Universal Links vs CloudKit Sharing UI

**Recommended Approach**: Use CloudKit's built-in sharing UI (UICloudSharingController)

| Aspect | UICloudSharingController | Custom Universal Links |
|--------|--------------------------|------------------------|
| **Implementation Effort** | Low (Apple provides UI) | High (custom UI + URL handling) |
| **User Experience** | Familiar iOS pattern | Custom experience |
| **Participant Management** | Built-in | Manual implementation |
| **Permission Controls** | Built-in | Manual implementation |
| **iCloud Integration** | Automatic | Manual CKShare handling |
| **Contacts Integration** | Built-in | Manual contact picker |
| **Error Handling** | Apple-managed | Custom error UI |

**Decision**: Use UICloudSharingController (wrapped in SwiftUI)

### 3.4 App Installation Flow

**For users WITHOUT the app**:

```
1. User taps share link
   ↓
2. iOS detects app not installed
   ↓
3. Safari opens with CloudKit web view
   ↓
4. Shows preview: "Song/Setlist shared via Musicon"
   ↓
5. "Download on App Store" button
   ↓
6. User installs app
   ↓
7. Opens app, share link auto-handled
   ↓
8. AcceptShareView appears
```

**Implementation**: No additional work needed - CloudKit handles this automatically!

---

## 4. Data Safety Guarantees

### 4.1 Zero SwiftData Schema Modifications

**Guarantee**: Existing SwiftData models remain COMPLETELY UNTOUCHED.

**Verification Checklist**:
- [ ] Song.swift: ZERO changes to @Model properties
- [ ] Setlist.swift: ZERO changes to @Model properties
- [ ] SetlistItem.swift: ZERO changes to @Model properties
- [ ] SongSection.swift: ZERO changes to @Model properties
- [ ] SetlistItemSection.swift: ZERO changes to @Model properties
- [ ] MusiconApp.swift Schema array: ZERO changes to existing models
- [ ] NO removal of @Attribute(.externalStorage) from sheetMusicImages

**NEW Models** (Safe to Add):
```swift
// These are NEW, optional additions to Schema - safe to add
@Model
final class ShareMetadata {
    var id: UUID = UUID()
    var sharedEntityID: UUID  // Song or Setlist ID
    var sharedEntityType: SharedEntityType  // .song or .setlist
    var shareRecordName: String  // CKRecord.ID.recordName
    var shareURL: String?
    var senderName: String?
    var receivedAt: Date = Date()
    var isOwner: Bool = false  // true if I shared it, false if received

    init(sharedEntityID: UUID, sharedEntityType: SharedEntityType,
         shareRecordName: String, senderName: String?, isOwner: Bool) {
        self.sharedEntityID = sharedEntityID
        self.sharedEntityType = sharedEntityType
        self.shareRecordName = shareRecordName
        self.senderName = senderName
        self.isOwner = isOwner
    }
}

enum SharedEntityType: String, Codable {
    case song
    case setlist
}
```

**Adding to Schema** (MusiconApp.swift):
```swift
let schema = Schema([
    Song.self,
    SongSection.self,
    Setlist.self,
    SetlistItem.self,
    SetlistItemSection.self,
    CustomSectionType.self,
    SectionDefault.self,
    SectionTemplate.self,
    TemplateSectionItem.self,
    ShareMetadata.self  // ✅ SAFE: New optional model
])
```

### 4.2 Separation of Concerns

**Local Database** (SwiftData):
- User's own songs and setlists
- Full CRUD operations
- Offline-first
- Source of truth for user-created content

**CloudKit Records** (Sharing Layer):
- Read-only snapshots for sharing
- Temporary storage (auto-cleanup after 30 days if not accepted)
- No impact on local database
- Separate record zone

**Received Shares** (Imported to Local):
- Converted from CloudKit records to SwiftData models
- Saved as NEW entities (new UUIDs)
- Marked via ShareMetadata
- No relationship to sender's ongoing changes

### 4.3 Data Loss Prevention Checklist

**Pre-Implementation**:
- [ ] Review DATABASE_MIGRATION_GUIDE.md
- [ ] Audit all planned code changes
- [ ] Verify NO modifications to existing @Model classes
- [ ] Confirm new models are optional additions
- [ ] Test schema addition in isolated branch

**During Development**:
- [ ] NEVER modify Song.swift core properties
- [ ] NEVER modify Setlist.swift core properties
- [ ] NEVER modify SetlistItem.swift core properties
- [ ] NEVER remove @Attribute(.externalStorage)
- [ ] NEVER change property types
- [ ] NEVER rename model classes

**Testing Phase**:
- [ ] Create test data in simulator with v1.4.1
- [ ] Build and install sharing feature version
- [ ] Verify ALL test data still exists and loads correctly
- [ ] Verify images still display correctly
- [ ] Verify sections still display correctly
- [ ] Test on clean install (new user scenario)
- [ ] Test on upgraded install (existing user scenario)

---

## 5. Implementation Plan

### 5.1 File Structure (New Files Only)

```
Musicon/
├── Services/
│   └── Sharing/
│       ├── CloudKitSharingService.swift      (NEW - main sharing logic)
│       ├── CloudKitRecordConverter.swift     (NEW - CKRecord ↔ SwiftData)
│       └── ShareURLHandler.swift             (NEW - Universal Link handling)
│
├── Models/
│   └── ShareMetadata.swift                   (NEW - tracking shared items)
│
├── Views/
│   └── Sharing/
│       ├── ShareSheetWrapper.swift           (NEW - UICloudSharingController wrapper)
│       ├── AcceptShareView.swift             (NEW - accept share UI)
│       └── SharedItemsSection.swift          (NEW - display shared items)
│
└── Extensions/
    └── CloudKitExtensions.swift              (NEW - CKRecord helpers)
```

### 5.2 Phase-by-Phase Breakdown

#### Phase 1: Infrastructure Setup (Week 1)

**Goals**:
- Set up CloudKit schema
- Create service layer
- Add ShareMetadata model

**Tasks**:
1. **CloudKit Dashboard Setup**
   - Create record types: SharedSong, SharedSetlist
   - Configure indexes and security roles
   - Enable CloudKit sharing capability

2. **ShareMetadata Model**
   ```swift
   // File: Musicon/Models/ShareMetadata.swift
   import Foundation
   import SwiftData

   @Model
   final class ShareMetadata {
       var id: UUID = UUID()
       var sharedEntityID: UUID
       var sharedEntityType: SharedEntityType
       var shareRecordName: String
       var shareURL: String?
       var senderName: String?
       var receivedAt: Date = Date()
       var isOwner: Bool = false

       init(sharedEntityID: UUID, sharedEntityType: SharedEntityType,
            shareRecordName: String, senderName: String?, isOwner: Bool) {
           self.sharedEntityID = sharedEntityID
           self.sharedEntityType = sharedEntityType
           self.shareRecordName = shareRecordName
           self.senderName = senderName
           self.isOwner = isOwner
       }
   }

   enum SharedEntityType: String, Codable {
       case song
       case setlist
   }
   ```

3. **Add to Schema** (MusiconApp.swift)
   ```swift
   let schema = Schema([
       // ... existing models ...
       ShareMetadata.self  // Add this line only
   ])
   ```

4. **CloudKitSharingService Skeleton**
   ```swift
   // File: Musicon/Services/Sharing/CloudKitSharingService.swift
   import CloudKit
   import SwiftUI

   @MainActor
   final class CloudKitSharingService: ObservableObject {
       private let container: CKContainer
       private let privateDatabase: CKDatabase

       init() {
           self.container = CKContainer(identifier: "iCloud.com.bear3745.Musicon.v2")
           self.privateDatabase = container.privateCloudDatabase
       }

       // Phase 1: Stub methods
       func shareSong(_ song: Song) async throws -> CKShare {
           fatalError("Not implemented")
       }

       func shareSetlist(_ setlist: Setlist) async throws -> CKShare {
           fatalError("Not implemented")
       }

       func acceptShare(metadata: CKShareMetadata) async throws {
           fatalError("Not implemented")
       }
   }
   ```

**Testing**:
- [ ] Build succeeds with ShareMetadata added
- [ ] Existing data loads correctly
- [ ] No migration errors

#### Phase 2: CloudKit Record Conversion (Week 2)

**Goals**:
- Implement CKRecord conversion logic
- Handle binary data (images) properly

**Tasks**:

1. **CloudKitRecordConverter Implementation**
   ```swift
   // File: Musicon/Services/Sharing/CloudKitRecordConverter.swift
   import CloudKit
   import SwiftData
   import UIKit

   struct CloudKitRecordConverter {

       // MARK: - Song Conversion

       static func createSharedSongRecord(from song: Song,
                                          recordID: CKRecord.ID) throws -> CKRecord {
           let record = CKRecord(recordType: "SharedSong", recordID: recordID)

           // Basic properties
           record["title"] = song.title as CKRecordValue
           record["tempo"] = song.tempo as CKRecordValue?
           record["key"] = song.key as CKRecordValue?
           record["timeSignature"] = song.timeSignature as CKRecordValue?
           record["notes"] = song.notes as CKRecordValue?
           record["youtubeLink"] = song.youtubeLink as CKRecordValue?
           record["createdAt"] = song.createdAt as CKRecordValue
           record["originalSongID"] = song.id.uuidString as CKRecordValue

           // Sheet music images → CKAssets
           let assets = try convertImagesToAssets(song.sheetMusicImages)
           record["sheetMusicImages"] = assets as CKRecordValue

           // Sections → JSON
           if let sections = song.sections {
               let sectionsJSON = try encodeSectionsToJSON(sections)
               record["sectionsJSON"] = sectionsJSON as CKRecordValue
           }

           return record
       }

       static func convertSharedSongToLocal(_ record: CKRecord,
                                            context: ModelContext) throws -> Song {
           guard let title = record["title"] as? String else {
               throw ConversionError.missingRequiredField("title")
           }

           // Convert assets back to Data
           let images: [Data]
           if let assets = record["sheetMusicImages"] as? [CKAsset] {
               images = try convertAssetsToData(assets)
           } else {
               images = []
           }

           // Decode sections from JSON
           let sections: [SongSection]?
           if let sectionsJSON = record["sectionsJSON"] as? String {
               sections = try decodeSectionsFromJSON(sectionsJSON, context: context)
           } else {
               sections = nil
           }

           let song = Song(
               title: title,
               tempo: record["tempo"] as? Int,
               key: record["key"] as? String,
               timeSignature: record["timeSignature"] as? String,
               youtubeLink: record["youtubeLink"] as? String,
               sheetMusicImages: images,
               sections: sections
           )

           return song
       }

       // MARK: - Setlist Conversion

       static func createSharedSetlistRecord(from setlist: Setlist,
                                             songRecords: [CKRecord],
                                             recordID: CKRecord.ID) throws -> CKRecord {
           let record = CKRecord(recordType: "SharedSetlist", recordID: recordID)

           record["title"] = setlist.title as CKRecordValue
           record["createdAt"] = setlist.createdAt as CKRecordValue
           record["performanceDate"] = setlist.performanceDate as CKRecordValue?
           record["notes"] = setlist.notes as CKRecordValue?
           record["originalSetlistID"] = setlist.id.uuidString as CKRecordValue

           // References to SharedSong records
           let references = songRecords.map {
               CKRecord.Reference(record: $0, action: .none)
           }
           record["itemsReferences"] = references as CKRecordValue

           // Items metadata
           if let items = setlist.items {
               let metadata = try encodeSetlistItemsMetadata(items)
               record["itemsMetadataJSON"] = metadata as CKRecordValue
           }

           return record
       }

       // MARK: - Helper Methods

       private static func convertImagesToAssets(_ images: [Data]) throws -> [CKAsset] {
           return try images.enumerated().map { index, imageData in
               let tempURL = FileManager.default.temporaryDirectory
                   .appendingPathComponent("sheet_\(UUID().uuidString).jpg")
               try imageData.write(to: tempURL)
               return CKAsset(fileURL: tempURL)
           }
       }

       private static func convertAssetsToData(_ assets: [CKAsset]) throws -> [Data] {
           return try assets.compactMap { asset in
               guard let url = asset.fileURL else { return nil }
               return try Data(contentsOf: url)
           }
       }

       private static func encodeSectionsToJSON(_ sections: [SongSection]) throws -> String {
           let encoder = JSONEncoder()
           let sectionDTOs = sections.map { SectionDTO(from: $0) }
           let data = try encoder.encode(sectionDTOs)
           return String(data: data, encoding: .utf8)!
       }

       private static func decodeSectionsFromJSON(_ json: String,
                                                  context: ModelContext) throws -> [SongSection] {
           let decoder = JSONDecoder()
           guard let data = json.data(using: .utf8) else {
               throw ConversionError.invalidJSON
           }
           let sectionDTOs = try decoder.decode([SectionDTO].self, from: data)
           return sectionDTOs.map { $0.toSongSection() }
       }
   }

   // MARK: - DTOs

   struct SectionDTO: Codable {
       let id: String
       let typeRawValue: String?
       let order: Int
       let customLabel: String?
       let customName: String?

       init(from section: SongSection) {
           self.id = section.id.uuidString
           self.typeRawValue = section.type?.rawValue
           self.order = section.order
           self.customLabel = section.customLabel
           self.customName = section.customName
       }

       func toSongSection() -> SongSection {
           let type: SectionType? = typeRawValue.flatMap { SectionType(rawValue: $0) }
           return SongSection(
               id: UUID(uuidString: id) ?? UUID(),
               type: type ?? .verse,
               order: order,
               customLabel: customLabel,
               customName: customName
           )
       }
   }

   enum ConversionError: LocalizedError {
       case missingRequiredField(String)
       case invalidJSON
       case assetConversionFailed

       var errorDescription: String? {
           switch self {
           case .missingRequiredField(let field):
               return "Required field missing: \(field)"
           case .invalidJSON:
               return "Invalid JSON format"
           case .assetConversionFailed:
               return "Failed to convert assets"
           }
       }
   }
   ```

**Testing**:
- [ ] Convert Song → CKRecord → Song (round-trip)
- [ ] Verify images survive conversion
- [ ] Verify sections survive JSON encoding/decoding
- [ ] Test with empty/nil fields

#### Phase 3: Sharing Implementation (Week 3)

**Goals**:
- Implement share creation
- Implement share acceptance

**Tasks**:

1. **CloudKitSharingService Complete Implementation**
   ```swift
   @MainActor
   final class CloudKitSharingService: ObservableObject {
       // ... existing properties ...

       @Published var isSharing = false
       @Published var sharingError: Error?

       // MARK: - Share Song

       func shareSong(_ song: Song) async throws -> CKShare {
           isSharing = true
           defer { isSharing = false }

           // 1. Create SharedSong record
           let recordID = CKRecord.ID(
               recordName: "SharedSong-\(UUID().uuidString)",
               zoneID: CKRecordZone.default().zoneID
           )
           let sharedSongRecord = try CloudKitRecordConverter
               .createSharedSongRecord(from: song, recordID: recordID)

           // 2. Create CKShare
           let share = CKShare(rootRecord: sharedSongRecord)
           share.publicPermission = .none  // Private only
           share[CKShare.SystemFieldKey.title] = song.title as CKRecordValue

           // 3. Save both records
           let operation = CKModifyRecordsOperation(
               recordsToSave: [sharedSongRecord, share],
               recordIDsToDelete: nil
           )

           return try await withCheckedThrowingContinuation { continuation in
               operation.modifyRecordsResultBlock = { result in
                   switch result {
                   case .success():
                       continuation.resume(returning: share)
                   case .failure(let error):
                       continuation.resume(throwing: error)
                   }
               }
               privateDatabase.add(operation)
           }
       }

       // MARK: - Share Setlist

       func shareSetlist(_ setlist: Setlist,
                        context: ModelContext) async throws -> CKShare {
           isSharing = true
           defer { isSharing = false }

           guard let items = setlist.items, !items.isEmpty else {
               throw SharingError.emptySetlist
           }

           // 1. Create SharedSong records for each item
           var sharedSongRecords: [CKRecord] = []
           for item in items {
               let recordID = CKRecord.ID(
                   recordName: "SharedSong-\(UUID().uuidString)",
                   zoneID: CKRecordZone.default().zoneID
               )
               // Convert SetlistItem to temporary Song for conversion
               let tempSong = Song(
                   title: item.title,
                   tempo: item.tempo,
                   key: item.key,
                   timeSignature: item.timeSignature,
                   youtubeLink: item.youtubeLink,
                   sheetMusicImages: item.sheetMusicImages,
                   sections: item.sections?.map {
                       SongSection(
                           type: $0.type ?? .verse,
                           order: $0.order,
                           customLabel: $0.customLabel,
                           customName: $0.customName
                       )
                   }
               )
               let record = try CloudKitRecordConverter
                   .createSharedSongRecord(from: tempSong, recordID: recordID)
               sharedSongRecords.append(record)
           }

           // 2. Create SharedSetlist record
           let setlistRecordID = CKRecord.ID(
               recordName: "SharedSetlist-\(UUID().uuidString)",
               zoneID: CKRecordZone.default().zoneID
           )
           let sharedSetlistRecord = try CloudKitRecordConverter
               .createSharedSetlistRecord(
                   from: setlist,
                   songRecords: sharedSongRecords,
                   recordID: setlistRecordID
               )

           // 3. Create CKShare
           let share = CKShare(rootRecord: sharedSetlistRecord)
           share.publicPermission = .none
           share[CKShare.SystemFieldKey.title] = setlist.title as CKRecordValue

           // 4. Save all records
           let allRecords = sharedSongRecords + [sharedSetlistRecord, share]
           let operation = CKModifyRecordsOperation(
               recordsToSave: allRecords,
               recordIDsToDelete: nil
           )

           return try await withCheckedThrowingContinuation { continuation in
               operation.modifyRecordsResultBlock = { result in
                   switch result {
                   case .success():
                       continuation.resume(returning: share)
                   case .failure(let error):
                       continuation.resume(throwing: error)
                   }
               }
               privateDatabase.add(operation)
           }
       }

       // MARK: - Accept Share

       func acceptShare(metadata: CKShareMetadata,
                       context: ModelContext) async throws {
           // 1. Accept the share
           let operation = CKAcceptSharesOperation(shareMetadatas: [metadata])

           try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
               operation.acceptSharesResultBlock = { result in
                   switch result {
                   case .success():
                       continuation.resume()
                   case .failure(let error):
                       continuation.resume(throwing: error)
                   }
               }
               container.add(operation)
           }

           // 2. Fetch the shared record
           let sharedDatabase = container.sharedCloudDatabase
           let rootRecordID = metadata.rootRecordID
           let record = try await sharedDatabase.record(for: rootRecordID)

           // 3. Convert to SwiftData and save
           if record.recordType == "SharedSong" {
               let song = try CloudKitRecordConverter
                   .convertSharedSongToLocal(record, context: context)
               context.insert(song)

               // Create metadata
               let shareMetadata = ShareMetadata(
                   sharedEntityID: song.id,
                   sharedEntityType: .song,
                   shareRecordName: record.recordID.recordName,
                   senderName: metadata.ownerIdentity.nameComponents?.formatted(),
                   isOwner: false
               )
               context.insert(shareMetadata)

           } else if record.recordType == "SharedSetlist" {
               // Fetch all referenced songs
               guard let references = record["itemsReferences"] as? [CKRecord.Reference] else {
                   throw SharingError.invalidSetlistStructure
               }

               let songRecords = try await fetchRecords(references.map { $0.recordID },
                                                       from: sharedDatabase)

               // Convert to Setlist
               let setlist = try await convertSharedSetlistToLocal(
                   record,
                   songRecords: songRecords,
                   context: context
               )
               context.insert(setlist)

               // Create metadata
               let shareMetadata = ShareMetadata(
                   sharedEntityID: setlist.id,
                   sharedEntityType: .setlist,
                   shareRecordName: record.recordID.recordName,
                   senderName: metadata.ownerIdentity.nameComponents?.formatted(),
                   isOwner: false
               )
               context.insert(shareMetadata)
           }

           try context.save()
       }
   }

   enum SharingError: LocalizedError {
       case emptySetlist
       case invalidSetlistStructure
       case conversionFailed

       var errorDescription: String? {
           switch self {
           case .emptySetlist:
               return "Cannot share an empty setlist"
           case .invalidSetlistStructure:
               return "Setlist structure is invalid"
           case .conversionFailed:
               return "Failed to convert shared data"
           }
       }
   }
   ```

**Testing**:
- [ ] Share song successfully creates CKShare
- [ ] Share setlist creates all necessary records
- [ ] Share URLs are generated correctly

#### Phase 4: UI Integration (Week 4)

**Goals**:
- Add share buttons to existing views
- Implement share acceptance UI
- Display shared items

**Tasks**:

1. **ShareSheetWrapper (SwiftUI wrapper for UICloudSharingController)**
   ```swift
   // File: Musicon/Views/Sharing/ShareSheetWrapper.swift
   import SwiftUI
   import CloudKit

   struct ShareSheetWrapper: UIViewControllerRepresentable {
       let share: CKShare
       let container: CKContainer
       @Environment(\.dismiss) var dismiss

       func makeUIViewController(context: Context) -> UICloudSharingController {
           let controller = UICloudSharingController(
               share: share,
               container: container
           )
           controller.delegate = context.coordinator
           controller.availablePermissions = [.allowReadOnly, .allowReadWrite]
           return controller
       }

       func updateUIViewController(_ uiViewController: UICloudSharingController,
                                  context: Context) {}

       func makeCoordinator() -> Coordinator {
           Coordinator(self)
       }

       class Coordinator: NSObject, UICloudSharingControllerDelegate {
           let parent: ShareSheetWrapper

           init(_ parent: ShareSheetWrapper) {
               self.parent = parent
           }

           func cloudSharingController(_ csc: UICloudSharingController,
                                      failedToSaveShareWithError error: Error) {
               print("Failed to save share: \(error)")
           }

           func itemTitle(for csc: UICloudSharingController) -> String? {
               return parent.share[CKShare.SystemFieldKey.title] as? String
           }

           func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {
               parent.dismiss()
           }

           func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
               parent.dismiss()
           }
       }
   }
   ```

2. **Add Share Button to SongDetailView**
   ```swift
   // Modify existing: Musicon/Views/Songs/SongDetailView.swift

   // Add to toolbar:
   .toolbar {
       // ... existing toolbar items ...

       ToolbarItem(placement: .navigationBarTrailing) {
           Button {
               Task {
                   await shareSong()
               }
           } label: {
               Image(systemName: "square.and.arrow.up")
           }
       }
   }

   // Add state and method:
   @State private var shareToPresent: CKShare?
   @State private var showShareSheet = false

   private func shareSong() async {
       do {
           let share = try await CloudKitSharingService().shareSong(song)
           shareToPresent = share
           showShareSheet = true
       } catch {
           print("Share failed: \(error)")
       }
   }

   // Add sheet modifier:
   .sheet(isPresented: $showShareSheet) {
       if let share = shareToPresent {
           ShareSheetWrapper(
               share: share,
               container: CKContainer(identifier: "iCloud.com.bear3745.Musicon.v2")
           )
       }
   }
   ```

3. **Universal Link Handler**
   ```swift
   // File: Musicon/Services/Sharing/ShareURLHandler.swift
   import CloudKit
   import SwiftUI

   @MainActor
   class ShareURLHandler: ObservableObject {
       @Published var pendingShareMetadata: CKShareMetadata?
       @Published var showAcceptShareView = false

       func handleIncomingURL(_ url: URL) async {
           guard url.scheme == "https",
                 url.host == "icloud.com" else { return }

           do {
               let metadata = try await CKContainer.default()
                   .fetchShareMetadata(for: url)
               pendingShareMetadata = metadata
               showAcceptShareView = true
           } catch {
               print("Failed to fetch share metadata: \(error)")
           }
       }
   }

   // Update MusiconApp.swift:
   @StateObject private var shareURLHandler = ShareURLHandler()

   var body: some Scene {
       WindowGroup {
           RootView()
               .environmentObject(shareURLHandler)
               .onOpenURL { url in
                   Task {
                       await shareURLHandler.handleIncomingURL(url)
                   }
               }
               .sheet(isPresented: $shareURLHandler.showAcceptShareView) {
                   if let metadata = shareURLHandler.pendingShareMetadata {
                       AcceptShareView(metadata: metadata)
                   }
               }
       }
       .modelContainer(sharedModelContainer)
   }
   ```

4. **AcceptShareView**
   ```swift
   // File: Musicon/Views/Sharing/AcceptShareView.swift
   import SwiftUI
   import CloudKit

   struct AcceptShareView: View {
       let metadata: CKShareMetadata
       @Environment(\.modelContext) private var modelContext
       @Environment(\.dismiss) private var dismiss
       @State private var isAccepting = false
       @State private var error: Error?

       var body: some View {
           NavigationStack {
               VStack(spacing: 20) {
                   Image(systemName: "music.note.list")
                       .font(.system(size: 60))
                       .foregroundStyle(.blue)

                   Text(metadata.rootRecordID.recordName.contains("Song") ?
                        "Song Shared" : "Setlist Shared")
                       .font(.title2)
                       .fontWeight(.bold)

                   if let ownerName = metadata.ownerIdentity.nameComponents?.formatted() {
                       Text("\(ownerName) shared with you")
                           .foregroundStyle(.secondary)
                   }

                   Text(metadata.share[CKShare.SystemFieldKey.title] as? String ?? "Untitled")
                       .font(.headline)

                   Spacer()

                   if let error = error {
                       Text(error.localizedDescription)
                           .foregroundStyle(.red)
                           .multilineTextAlignment(.center)
                   }

                   HStack(spacing: 16) {
                       Button("Decline") {
                           dismiss()
                       }
                       .buttonStyle(.bordered)

                       Button(isAccepting ? "Adding..." : "Add to My Library") {
                           Task {
                               await acceptShare()
                           }
                       }
                       .buttonStyle(.borderedProminent)
                       .disabled(isAccepting)
                   }
               }
               .padding()
               .navigationTitle("Share Invitation")
               .navigationBarTitleDisplayMode(.inline)
           }
       }

       private func acceptShare() async {
           isAccepting = true
           defer { isAccepting = false }

           do {
               try await CloudKitSharingService()
                   .acceptShare(metadata: metadata, context: modelContext)
               dismiss()
           } catch {
               self.error = error
           }
       }
   }
   ```

**Testing**:
- [ ] Share button appears on song/setlist detail views
- [ ] Tapping share shows UICloudSharingController
- [ ] Share URLs can be sent via Messages/Mail
- [ ] Tapping received link opens AcceptShareView
- [ ] Accepting share imports data correctly

#### Phase 5: Display Shared Items (Week 5)

**Goals**:
- Show "Shared" badge on shared items
- Add "Shared Songs" and "Shared Setlists" sections

**Tasks**:

1. **Helper Extensions**
   ```swift
   // Extension for checking if item is shared
   extension Song {
       func isShared(in context: ModelContext) -> Bool {
           let descriptor = FetchDescriptor<ShareMetadata>(
               predicate: #Predicate<ShareMetadata> { metadata in
                   metadata.sharedEntityID == self.id &&
                   metadata.sharedEntityType == .song &&
                   !metadata.isOwner
               }
           )
           return (try? context.fetch(descriptor).first) != nil
       }

       func shareInfo(in context: ModelContext) -> ShareMetadata? {
           let descriptor = FetchDescriptor<ShareMetadata>(
               predicate: #Predicate<ShareMetadata> { metadata in
                   metadata.sharedEntityID == self.id &&
                   metadata.sharedEntityType == .song
               }
           )
           return try? context.fetch(descriptor).first
       }
   }
   ```

2. **Update SongListView**
   ```swift
   // Add shared songs section
   Section("Shared Songs") {
       ForEach(songs.filter { $0.isShared(in: modelContext) }) { song in
           NavigationLink(destination: SongDetailView(song: song)) {
               HStack {
                   VStack(alignment: .leading) {
                       Text(song.title)
                       if let shareInfo = song.shareInfo(in: modelContext),
                          let senderName = shareInfo.senderName {
                           Text("from \(senderName)")
                               .font(.caption)
                               .foregroundStyle(.secondary)
                       }
                   }
                   Spacer()
                   Image(systemName: "person.2.fill")
                       .foregroundStyle(.blue)
                       .font(.caption)
               }
           }
       }
   }
   ```

**Testing**:
- [ ] Shared songs appear in separate section
- [ ] Badges display correctly
- [ ] Sender name shows properly

#### Phase 6: Error Handling & Polish (Week 6)

**Goals**:
- Robust error handling
- User-friendly error messages
- Edge case handling

**Tasks**:

1. **Error Handling Improvements**
   - Network offline detection
   - iCloud account status checking
   - Clear error messages
   - Retry mechanisms

2. **Edge Cases**
   - Empty setlists
   - Songs with no images
   - Very large setlists (>50 songs)
   - Duplicate share attempts

3. **Performance**
   - Background image processing
   - Progress indicators
   - Batch operations optimization

**Testing**:
- [ ] All error scenarios handled gracefully
- [ ] No crashes on edge cases
- [ ] Performance acceptable with large data

### 5.3 Risk Mitigation Strategies

| Risk | Impact | Mitigation |
|------|--------|------------|
| **Data loss during implementation** | CRITICAL | Develop in feature branch, extensive testing, rollback plan |
| **CloudKit quota exceeded** | HIGH | Monitor usage, implement rate limiting, user warnings |
| **Share URL expiration** | MEDIUM | Document 30-day expiration, implement re-share |
| **Large file failures** | MEDIUM | Image compression, size limits, chunked uploads |
| **Network failures** | LOW | Retry logic, offline detection, clear error messages |

---

## 6. Critical Warnings & Constraints

### 6.1 What NOT to Do

**ABSOLUTELY FORBIDDEN**:

1. ❌ **DO NOT modify existing SwiftData @Model classes**
   - NO changes to Song.swift core properties
   - NO changes to Setlist.swift core properties
   - NO changes to SetlistItem.swift core properties
   - NO changes to section models

2. ❌ **DO NOT remove @Attribute(.externalStorage)**
   - This caused v1.4 data loss
   - Storage location change breaks migration
   - Affects ALL users instantly

3. ❌ **DO NOT modify MusiconApp.swift Schema array**
   - Only ADD new models (ShareMetadata)
   - NEVER remove existing models
   - NEVER comment out models

4. ❌ **DO NOT use SwiftData relationships for shared data**
   - Shared items are independent entities
   - NO foreign keys to original data
   - Use ShareMetadata for tracking only

5. ❌ **DO NOT implement two-way sync**
   - Shared data is read-only snapshot
   - Changes to shared items don't sync back
   - This prevents conflicts and complexity

### 6.2 Data Loss Prevention Protocol

**Before ANY code changes**:
1. Read DATABASE_MIGRATION_GUIDE.md
2. Create feature branch
3. Document planned changes
4. Peer review schema impacts

**During development**:
1. NEVER work directly on main branch
2. Test every schema addition in simulator
3. Verify data preservation after each change
4. Use git commits as restore points

**Before deployment**:
1. Full migration test (v1.4.1 → new version)
2. Verify ALL existing data loads correctly
3. Verify images display correctly
4. TestFlight beta testing (minimum 1 week)

### 6.3 Testing Requirements Before Production

**Migration Testing**:
- [ ] Install v1.4.1 in simulator
- [ ] Create rich test data (songs with images, setlists)
- [ ] Build and install sharing feature version
- [ ] Verify ALL test data still exists
- [ ] Verify images still display
- [ ] Verify setlists still work
- [ ] No console errors about migration

**Sharing Functionality Testing**:
- [ ] Share song successfully
- [ ] Share setlist successfully
- [ ] Accept song share on second device
- [ ] Accept setlist share on second device
- [ ] Verify images transfer correctly
- [ ] Verify sections transfer correctly
- [ ] Test with empty/minimal data
- [ ] Test with maximum data (10 images, many sections)

**Error Scenario Testing**:
- [ ] Offline sharing attempt
- [ ] iCloud not logged in
- [ ] Share URL invalid/expired
- [ ] Network interruption during share
- [ ] Insufficient iCloud storage

**Performance Testing**:
- [ ] Large setlist (30+ songs)
- [ ] Many images (8-10 per song)
- [ ] Multiple simultaneous shares
- [ ] Battery impact measurement

---

## 7. Testing Requirements

### 7.1 Unit Tests

```swift
// File: MusiconTests/CloudKitRecordConverterTests.swift

final class CloudKitRecordConverterTests: XCTestCase {

    func testSongToRecordConversion() throws {
        // Given
        let song = Song(title: "Test Song", tempo: 120, key: "C")
        let recordID = CKRecord.ID(recordName: "test")

        // When
        let record = try CloudKitRecordConverter
            .createSharedSongRecord(from: song, recordID: recordID)

        // Then
        XCTAssertEqual(record["title"] as? String, "Test Song")
        XCTAssertEqual(record["tempo"] as? Int, 120)
        XCTAssertEqual(record["key"] as? String, "C")
    }

    func testRecordToSongConversion() throws {
        // Given
        let record = CKRecord(recordType: "SharedSong")
        record["title"] = "Test Song"
        record["tempo"] = 120

        let context = ModelContext(ModelContainer.preview)

        // When
        let song = try CloudKitRecordConverter
            .convertSharedSongToLocal(record, context: context)

        // Then
        XCTAssertEqual(song.title, "Test Song")
        XCTAssertEqual(song.tempo, 120)
    }

    func testImageAssetConversion() throws {
        // Test image Data → CKAsset → Data round-trip
    }

    func testSectionJSONConversion() throws {
        // Test sections → JSON → sections round-trip
    }
}
```

### 7.2 Integration Tests

Test complete sharing flows end-to-end in simulator/device.

### 7.3 UI Tests

Test user interaction flows with XCUITest.

---

## 8. References

### 8.1 Apple Documentation

- [Sharing CloudKit Data with Other iCloud Users](https://developer.apple.com/documentation/CloudKit/sharing-cloudkit-data-with-other-icloud-users)
- [CKShare Documentation](https://developer.apple.com/documentation/cloudkit/ckshare)
- [UICloudSharingController](https://developer.apple.com/documentation/uikit/uicloudsharingcontroller)
- [Get the most out of CloudKit Sharing - Tech Talk](https://developer.apple.com/videos/play/tech-talks/10874/)

### 8.2 Sample Code

- [Apple Sample: CloudKit Sharing](https://github.com/apple/sample-cloudkit-sharing)
- [Apple Sample: Zone Sharing](https://github.com/apple/sample-cloudkit-zonesharing)

### 8.3 Community Resources

- [Zone sharing in CloudKit - Swift with Majid](https://swiftwithmajid.com/2022/03/29/zone-sharing-in-cloudkit/)
- [Sharing Core Data With CloudKit in SwiftUI - Kodeco](https://www.kodeco.com/29934862-sharing-core-data-with-cloudkit-in-swiftui)
- [CKSharing step by step - Medium](https://medium.com/@adammillers/cksharing-step-by-step-33800c8950d2)

### 8.4 Internal Documentation

- `claudedocs/DATABASE_MIGRATION_GUIDE.md` - Data loss prevention
- `claudedocs/SETLIST_SHARING_DESIGN.md` - Previous design (reference)
- `Musicon/Models/` - Current data models

---

## Appendix A: Decision Log

**Why CloudKit Records instead of SwiftData for sharing?**
- Prevents any risk of schema modifications
- CloudKit Records are designed for sharing
- Clear separation between local and shared data
- Easier to maintain and debug

**Why read-only snapshot model instead of sync?**
- Data safety: No conflicts with local data
- Simplicity: No merge logic needed
- Performance: No background sync overhead
- User expectation: Sharing = giving a copy

**Why UICloudSharingController instead of custom UI?**
- Apple-designed, familiar to users
- Built-in participant management
- Automatic contact integration
- Less code to maintain

**Why ShareMetadata instead of modifying existing models?**
- Zero risk to existing schema
- Optional feature (can be removed cleanly)
- Independent tracking system
- No migration required

---

## Appendix B: Glossary

- **CKRecord**: CloudKit's data record type (similar to a database row)
- **CKShare**: Special CloudKit record that represents a sharing relationship
- **CKAsset**: CloudKit's type for storing files (images, etc.)
- **SwiftData**: Apple's modern data persistence framework
- **Schema**: The structure/definition of data models
- **Migration**: The process of updating data when schema changes
- **@Attribute(.externalStorage)**: SwiftData attribute for storing large binary data externally
- **Universal Link**: URL that opens app if installed, or web page if not
- **ModelContext**: SwiftData's context for database operations

---

**End of Document**

**Next Steps**:
1. Review this design with team/stakeholders
2. Get approval for implementation approach
3. Create feature branch: `feature/cloudkit-sharing`
4. Begin Phase 1 implementation
5. Regular testing against data loss checklist

**Questions/Concerns**: Contact architecture team before making ANY schema-related decisions.
