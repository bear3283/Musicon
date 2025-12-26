# SwiftData Database Migration Guide

## ⚠️ Critical Warning

**데이터베이스 스키마 변경은 사용자 데이터를 완전히 삭제할 수 있습니다!**

이 문서는 v1.4 데이터 유실 사고를 방지하기 위해 작성되었습니다.

## v1.4 Data Loss Incident (2025-12-23)

### What Happened
- **원인**: `@Attribute(.externalStorage)` 속성이 Song.swift와 SetlistItem.swift의 `sheetMusicImages`에서 제거됨
- **결과**: 앱 업데이트 시 모든 사용자의 데이터가 삭제됨
- **영향**: 전체 사용자 데이터 유실

### Why It Happened
```swift
// BEFORE (v1.3 - Working)
@Attribute(.externalStorage)
var sheetMusicImages: [Data] = []

// AFTER (v1.4 - Data Loss)
var sheetMusicImages: [Data] = []
```

SwiftData는 데이터 저장 위치가 변경되면 (외부 저장소 → 인라인 저장소):
1. 기존 외부 저장소의 데이터를 찾지 못함
2. 자동 마이그레이션 실패
3. 전체 데이터베이스 재생성
4. **모든 사용자 데이터 삭제**

### Resolution
- v1.4.1에서 `@Attribute(.externalStorage)` 복원
- 강력한 경고 주석 추가
- 이 가이드 문서 작성

---

## Dangerous Operations (절대 하지 말 것)

### ❌ 1. Removing @Attribute Modifiers
```swift
// ❌ NEVER DO THIS
// Before:
@Attribute(.externalStorage)
var images: [Data] = []

// After - CAUSES DATA LOSS:
var images: [Data] = []
```

**영향**: 전체 사용자 데이터 삭제

### ❌ 2. Removing Models from Schema
```swift
// ❌ NEVER DO THIS
let schema = Schema([
    Song.self,
    // SongSection.self,  // Commented out = DATA LOSS
    Setlist.self
])
```

**영향**: 해당 모델의 모든 데이터 삭제

### ❌ 3. Renaming Model Classes
```swift
// ❌ NEVER DO THIS
// Before:
@Model
final class Song { }

// After - CAUSES DATA LOSS:
@Model
final class MusicSong { }  // Different class name
```

**영향**: SwiftData가 기존 데이터를 찾지 못해 삭제

### ❌ 4. Changing Property Types
```swift
// ❌ NEVER DO THIS
// Before:
var tempo: Int?

// After - CAUSES DATA LOSS:
var tempo: String?  // Type changed
```

**영향**: 해당 속성의 데이터 손실 또는 전체 마이그레이션 실패

### ❌ 5. Modifying @Relationship Delete Rules
```swift
// ❌ BE VERY CAREFUL
// Before:
@Relationship(deleteRule: .nullify)
var items: [Item]?

// After - CAN CAUSE UNEXPECTED DELETIONS:
@Relationship(deleteRule: .cascade)
var items: [Item]?  // Now deletes related items!
```

**영향**: 관련 데이터 예상치 못한 삭제

### ❌ 6. Removing Required Properties
```swift
// ❌ NEVER DO THIS
// Before:
var title: String = ""

// After - CAUSES DATA LOSS:
// Removed completely
```

**영향**: 마이그레이션 실패, 데이터 손실

---

## Safe Operations (안전한 작업)

### ✅ 1. Adding New Models
```swift
// ✅ SAFE
let schema = Schema([
    Song.self,
    SongSection.self,
    Setlist.self,
    NewModel.self  // New model - safe to add
])
```

### ✅ 2. Adding New Optional Properties
```swift
// ✅ SAFE
@Model
final class Song {
    var title: String = ""
    var artist: String?  // NEW - optional, safe to add
}
```

**중요**: 새 속성은 반드시 옵셔널이거나 기본값이 있어야 함

### ✅ 3. Adding New Relationships
```swift
// ✅ SAFE
@Model
final class Song {
    @Relationship(deleteRule: .cascade)
    var sections: [SongSection]?

    // NEW - optional relationship, safe to add
    @Relationship(deleteRule: .cascade)
    var tags: [Tag]?
}
```

### ✅ 4. Modifying Non-Persistent Properties
```swift
// ✅ SAFE
@Model
final class Song {
    var title: String = ""

    // Computed properties don't affect database
    var displayTitle: String {
        title.isEmpty ? "Untitled" : title
    }
}
```

### ✅ 5. Adding Methods
```swift
// ✅ SAFE
@Model
final class Song {
    var title: String = ""

    // Methods don't affect database schema
    func validate() throws {
        guard !title.isEmpty else {
            throw ValidationError.emptyTitle
        }
    }
}
```

---

## Migration Strategies

### Strategy 1: Additive Changes Only
**가장 안전한 방법**: 기존 속성/모델을 절대 삭제하지 않고 새로운 것만 추가

```swift
// ✅ Good
@Model
final class Song {
    var oldProperty: String?  // Keep deprecated properties
    var newProperty: String?  // Add new ones
}
```

### Strategy 2: Deprecation Pattern
```swift
// ✅ Good - Deprecate but don't remove
@Model
final class Song {
    // DEPRECATED: Use 'bpm' instead. Will be removed in v3.0
    var tempo: Int?

    // NEW: Replaces 'tempo'
    var bpm: Int?
}
```

### Strategy 3: Feature Branches for Schema Changes
```swift
// ✅ Good - Test schema changes in separate branch
// feature/new-model-annotation
let schema = Schema([
    Song.self,
    Setlist.self,
    SectionTag.self  // NEW - test in feature branch first
])
```

**이 프로젝트의 예시**: `feature/annotation-system` 브랜치에서 SectionTag 모델 개발 및 테스트 후 메인에 병합

---

## Pre-Release Checklist

배포 전 반드시 확인:

### Database Schema Review
- [ ] MusiconApp.swift의 Schema에서 모델 제거하지 않았는가?
- [ ] 기존 모델의 속성 타입을 변경하지 않았는가?
- [ ] @Attribute 수정자를 제거하지 않았는가?
- [ ] @Relationship deleteRule을 변경하지 않았는가?

### Model Property Review
- [ ] Song.swift의 `@Attribute(.externalStorage)` 유지되고 있는가?
- [ ] SetlistItem.swift의 `@Attribute(.externalStorage)` 유지되고 있는가?
- [ ] 새로운 필수 속성에 기본값이 있는가?
- [ ] 새로운 관계는 옵셔널인가?

### Testing
- [ ] 시뮬레이터에서 이전 버전 설치 → 데이터 생성 → 새 버전 업데이트 테스트
- [ ] 업데이트 후 기존 데이터가 모두 유지되는가?
- [ ] CloudKit 동기화가 정상 작동하는가?

---

## Emergency Rollback Plan

데이터 손실이 발생한 경우:

### 1. Immediate Actions
```bash
# 1. 즉시 배포 중단
# 2. 이전 버전으로 롤백 준비
# 3. 원인 파악

git diff v1.3.0..v1.4.0 -- Musicon/Models/
git diff v1.3.0..v1.4.0 -- Musicon/MusiconApp.swift
```

### 2. Fix and Redeploy
- 원인이 된 변경사항 복구
- 긴급 패치 버전 배포 (예: v1.4.1)
- 앱 스토어에 긴급 업데이트 요청

### 3. User Communication
- 데이터 유실 공지
- iCloud 백업에서 복구 방법 안내
- 향후 방지 대책 공유

---

## Development Workflow

### 1. Local Development
```bash
# Feature branch에서 스키마 변경 작업
git checkout -b feature/new-database-schema
```

### 2. Testing
```bash
# 이전 버전 시뮬레이터에서 데이터 생성
# 새 버전 빌드 및 설치
# 데이터 유지 확인
```

### 3. Code Review
- 스키마 변경사항은 반드시 리뷰어가 이 문서를 참고하여 검토
- MusiconApp.swift, Models/*.swift 변경은 특별히 주의

### 4. Staging Release
- TestFlight 베타 테스트에서 먼저 검증
- 최소 1주일 베타 기간 유지

### 5. Production Release
- 모든 체크리스트 확인
- 단계적 출시 (phased release) 활용

---

## References

### SwiftData Documentation
- [Apple SwiftData Migration Guide](https://developer.apple.com/documentation/swiftdata/migrating-your-apps-schema)
- [Schema Evolution](https://developer.apple.com/documentation/swiftdata/preserving-your-apps-model-data-across-launches)

### Related Files
- `Musicon/MusiconApp.swift` - Schema 정의
- `Musicon/Models/Song.swift` - 주요 모델 (경고 주석 참고)
- `Musicon/Models/SetlistItem.swift` - 주요 모델 (경고 주석 참고)

### Incident Reports
- v1.4 Data Loss Incident (2025-12-23)
- Resolution: v1.4.1 (2025-12-26)

---

## 마지막 당부

**데이터베이스 스키마 변경은 항상 위험합니다.**

- 확신이 없으면 변경하지 마세요
- 반드시 테스트하세요
- 사용자 데이터는 복구할 수 없습니다
- 이 문서를 배포 전마다 확인하세요

**"When in doubt, don't change the schema."**
