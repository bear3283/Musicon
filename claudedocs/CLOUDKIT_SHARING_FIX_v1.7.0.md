# CloudKit Sharing Fix - v1.7.0

## 문제 원인 (Root Cause)

### 발견된 핵심 아키텍처 문제
CloudKit의 CKShare는 **rootRecord가 이미 CloudKit에 존재해야** 공유를 생성할 수 있습니다. 이전 구현에서는 rootRecord와 CKShare를 **동시에** 저장하려고 시도했기 때문에 실패했습니다.

**이전 코드 (잘못된 방식)**:
```swift
// ❌ 동시 저장 시도 - CloudKit이 rootRecord를 인식하지 못함
let (savedRecords, _) = try await privateDatabase.modifyRecords(
    saving: [record, share],  // 둘 다 동시에 저장
    deleting: []
)
```

CloudKit 서버는 share를 처리할 때 rootRecord가 이미 존재하는지 확인합니다. 새로 생성된 record는 아직 CloudKit 데이터베이스에 없기 때문에 "Record not found" 오류가 발생했습니다.

### 에러 로그 분석
사용자가 공유한 스크린샷의 에러:
- "Record not found" - CKShare가 참조하는 rootRecord를 CloudKit이 찾을 수 없음
- "📦 ModifyRecords completed" 로그가 나타나지 않음 - modifyRecords 호출 자체가 실패

## 해결 방법 (Solution)

### Two-Phase Save 아키텍처 구현

**Phase 1: RootRecord 먼저 저장**
```swift
// ✅ 1단계: rootRecord를 먼저 CloudKit에 저장
print("📤 Phase 1: Saving rootRecord to CloudKit...")
let (savedRootRecords, _) = try await privateDatabase.modifyRecords(
    saving: [record],  // rootRecord만 먼저 저장
    deleting: []
)

// 저장된 record 추출
guard let savedRecordResult = savedRootRecords[record.recordID],
      case .success(let savedRecord) = savedRecordResult else {
    throw SharingError.saveFailed
}
print("  ✓ RootRecord saved: \(savedRecord.recordID.recordName)")
```

**Phase 2: 저장된 Record로 CKShare 생성**
```swift
// ✅ 2단계: 이미 저장된 record로 CKShare 생성
print("📤 Phase 2: Creating CKShare with saved rootRecord...")
let share = CKShare(rootRecord: savedRecord)  // 저장된 record 사용

let (savedShareRecords, _) = try await privateDatabase.modifyRecords(
    saving: [share],  // CKShare만 저장
    deleting: []
)

guard let savedShareResult = savedShareRecords[share.recordID],
      case .success(let savedShare) = savedShareResult,
      let ckShare = savedShare as? CKShare else {
    throw SharingError.saveFailed
}
print("  ✓ CKShare saved: \(ckShare.recordID.recordName)")
print("📦 Two-phase save completed successfully")
```

## 변경 사항 (Changes Made)

### CloudKitSharingService.swift

1. **createShareForSong** (lines 151-212)
   - Two-phase save 구현
   - 상세한 디버그 로깅 추가
   - Phase 1: Song CKRecord 저장
   - Phase 2: 저장된 record로 CKShare 생성

2. **createShareForSetlist** (lines 243-315)
   - Two-phase save 구현
   - Setlist + items를 먼저 저장
   - 저장된 setlist record로 CKShare 생성

## 기대 효과 (Expected Results)

### 성공적인 공유 플로우
1. ✅ RootRecord가 CloudKit에 정상적으로 저장됨
2. ✅ CKShare가 저장된 record를 참조하여 성공적으로 생성됨
3. ✅ CloudKit 서버가 share URL을 생성함
4. ✅ 생성된 URL이 카카오톡으로 공유 가능

### 로그 예상 출력
```
📤 Phase 1: Saving rootRecord to CloudKit...
  - RootRecord save result count: 1
  ✓ RootRecord saved: Song_123ABC
📤 Phase 2: Creating CKShare with saved rootRecord...
  - CKShare save result count: 1
  ✓ CKShare saved: CKShare_456DEF
📦 Two-phase save completed successfully
⏳ Waiting for CloudKit server to process share (3 seconds)...
🔗 Getting share URL...
  Attempt 1/5: Fetching record CKShare_456DEF...
  ✓ Record fetched successfully: CKShare
  ✓ Share URL: https://www.icloud.com/share/...
✅ Presenting share activity with URL
```

## 사용자가 확인해야 할 사항 (User Checklist)

### 1. CloudKit Dashboard 설정 확인
사용자가 직접 확인이 필요한 부분이 있을 수 있습니다:

1. **CloudKit Dashboard 접속**
   - https://icloud.developer.apple.com/dashboard
   - Apple Developer 계정으로 로그인

2. **Musicon 앱 선택**
   - Container: iCloud.com.bear.Musicon

3. **Schema 확인**
   - Production 또는 Development 환경 선택
   - Record Types 확인:
     - `Song` record type이 존재하는지
     - `Setlist` record type이 존재하는지
     - `SetlistItem` record type이 존재하는지

### 2. 앱 재설치 및 테스트
기존 ShareMetadata 중복 문제로 인해:
1. 시뮬레이터에서 앱 삭제
2. 앱 재설치
3. 새로운 Song 생성 후 공유 테스트

### 3. 네트워크 연결 확인
CloudKit 공유는 인터넷 연결이 필요합니다:
- iCloud 로그인 상태 확인
- 네트워크 연결 확인
- iCloud Drive 동기화 활성화 상태 확인

## 추가 개선 사항 (Additional Improvements)

### 1. ShareMetadata 중복 제거
현재 18개의 중복 ShareMetadata가 존재합니다. 향후 cleanup 기능 추가 고려:
```swift
// 동일한 sharedEntityID에 대한 중복 제거
let duplicates = allShareMetadata.filter { $0.sharedEntityID == song.id }
if duplicates.count > 1 {
    // 가장 최근 것만 유지하고 나머지 삭제
}
```

### 2. 에러 메시지 한글화
현재 영문 에러 메시지를 한글로 변환:
```swift
case .networkError:
    return "네트워크 연결을 확인해주세요"
case .notAuthenticated:
    return "iCloud에 로그인해주세요"
```

## 버전 정보
- **Fixed Version**: 1.7.0
- **Build**: TBD
- **Fix Date**: 2026-01-08
- **Issue**: CloudKit sharing not working - "Record not found" errors
- **Resolution**: Implemented two-phase save architecture

## 참고 자료 (References)
- [Apple CloudKit Documentation - CKShare](https://developer.apple.com/documentation/cloudkit/ckshare)
- [CloudKit Best Practices - Sharing](https://developer.apple.com/documentation/cloudkit/shared_records)
