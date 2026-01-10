# CloudKit Public Database 설정 가이드

**작성일**: 2026-01-10
**목적**: Public Database 스냅샷 공유를 위한 CloudKit 스키마 설정
**대상**: v2.0 스냅샷 공유 기능

---

## 📋 목차

1. [사전 준비](#사전-준비)
2. [CloudKit Dashboard 접속](#cloudkit-dashboard-접속)
3. [Record Type 생성](#record-type-생성)
4. [Index 설정](#index-설정)
5. [스키마 배포](#스키마-배포)
6. [검증](#검증)
7. [문제 해결](#문제-해결)

---

## 사전 준비

### 필요한 정보

- **Apple Developer Account**: 유료 계정 필요
- **Container ID**: `iCloud.com.bear3745.Musicon.v2`
- **App ID**: `com.bear3745.Musicon`

### 확인 사항

```bash
# Xcode에서 확인
1. Project Navigator → Musicon 프로젝트 선택
2. Target → Musicon → Signing & Capabilities
3. iCloud → Containers 확인
   → ✅ iCloud.com.bear3745.Musicon.v2
```

---

## CloudKit Dashboard 접속

### 1. Dashboard 열기

**URL**: [https://icloud.developer.apple.com/](https://icloud.developer.apple.com/)

**또는 Xcode에서:**
```
Xcode → Window → Organizer → CloudKit Dashboard
```

### 2. Container 선택

1. 좌측 상단 드롭다운 클릭
2. `iCloud.com.bear3745.Musicon.v2` 선택
3. 환경 선택: **Development** (먼저 테스트)

**⚠️ 중요:**
- **Development**: 테스트용 (삭제 및 수정 자유)
- **Production**: 실제 배포용 (**삭제 불가**)

---

## Record Type 생성

### PublicSharedSong 생성

**1. Schema 메뉴로 이동**
```
좌측 메뉴 → Schema → Record Types
```

**2. Record Type 추가**
```
우측 상단 "+" 버튼 클릭
→ "Add Record Type"
→ Name: PublicSharedSong
→ Create
```

**3. Fields 추가**

각 필드를 하나씩 추가:

| Field Name | Type | Options |
|------------|------|---------|
| `title` | String | - |
| `tempo` | Int(64) | - |
| `key` | String | - |
| `timeSignature` | String | - |
| `youtubeLink` | String | - |
| `notes` | String | - |
| `shareToken` | String | ⚠️ **Queryable** 체크 |
| `sharedAt` | Date/Time | - |
| `expiresAt` | Date/Time | - |
| `sectionsJSON` | Bytes | - |
| `sheetMusicAssets` | Asset List | - |

**필드 추가 방법:**
```
1. "Add Field" 버튼 클릭
2. Field Name 입력 (예: "title")
3. Type 선택 (예: "String")
4. shareToken 필드의 경우:
   → ☑️ Queryable 체크박스 활성화 (매우 중요!)
5. "Add" 클릭
6. 다음 필드로 이동
```

**⚠️ 중요: `shareToken` 필드**
- 반드시 **Queryable** 체크!
- 이 설정이 없으면 token으로 검색 불가
- Index가 자동 생성됨

**4. 저장**
```
우측 상단 "Save" 버튼 클릭
```

### PublicSharedSetlist 생성

**1. 새 Record Type 추가**
```
"+" 버튼 클릭
→ Name: PublicSharedSetlist
→ Create
```

**2. Fields 추가**

| Field Name | Type | Options |
|------------|------|---------|
| `title` | String | - |
| `performanceDate` | Date/Time | - |
| `notes` | String | - |
| `shareToken` | String | ⚠️ **Queryable** 체크 |
| `sharedAt` | Date/Time | - |
| `expiresAt` | Date/Time | - |
| `itemsJSON` | Bytes | - |
| `sheetMusicAssets` | Asset List | - |

**3. 저장**

---

## Index 설정

### Queryable Index 확인

**1. Indexes 탭으로 이동**
```
Schema → Indexes
```

**2. 자동 생성된 Index 확인**

**PublicSharedSong:**
```
Index Name: shareToken_INDEX
Field: shareToken
Type: QUERYABLE
Status: ✅ Active
```

**PublicSharedSetlist:**
```
Index Name: shareToken_INDEX
Field: shareToken
Type: QUERYABLE
Status: ✅ Active
```

**⚠️ Index가 없는 경우:**
1. Record Types로 돌아가기
2. `shareToken` 필드 편집
3. ☑️ Queryable 체크박스 활성화
4. Save

### Index 성능

**쿼리 예시:**
```swift
// ✅ Index 사용 (빠름)
NSPredicate(format: "shareToken == %@", token)

// ❌ Full scan (느림 - 사용 금지)
NSPredicate(format: "title CONTAINS %@", searchText)
```

---

## 스키마 배포

### Development 환경 테스트

**1. 현재 Development 환경에 있는지 확인**
```
좌측 상단: "Development" 표시 확인
```

**2. Data 탭에서 테스트 레코드 생성**
```
Data → Default Zone → Query Records
→ Record Type: PublicSharedSong
→ "+" 버튼 클릭
→ 필드 입력:
   title: "Test Song"
   shareToken: "TEST-123"
   sharedAt: [현재 시간]
   expiresAt: [30일 후]
→ Save
```

**3. 쿼리 테스트**
```
Query Records → Query 입력:
shareToken = 'TEST-123'
→ Run Query
→ ✅ 레코드가 나타나야 함
```

**4. 테스트 레코드 삭제**
```
레코드 선택 → Delete
```

### Production 배포

**⚠️ 매우 중요: Production 스키마는 삭제 불가!**

**배포 전 체크리스트:**
- [ ] Development에서 충분히 테스트 완료
- [ ] 모든 필드 타입 확인
- [ ] Index 설정 확인
- [ ] Record Type 이름 확인 (오타 없음)

**배포 절차:**

**1. Production 환경으로 전환**
```
좌측 상단 드롭다운 → Production 선택
```

**2. Schema 배포**
```
Schema → Deploy Schema Changes
→ "Deploy to Production" 버튼 클릭
→ 확인 대화상자:
   "Are you sure you want to deploy these schema changes to production?"
   ⚠️ "This action cannot be undone."
→ "Deploy" 클릭
```

**3. 배포 진행 상황 확인**
```
Deployment Status:
□□□□□□□□□□ 0%
...
■■■■■■■■■■ 100% ✅ Deployed
```

**4. Production Schema 확인**
```
Schema → Record Types
→ PublicSharedSong ✅
→ PublicSharedSetlist ✅

Schema → Indexes
→ shareToken_INDEX (PublicSharedSong) ✅
→ shareToken_INDEX (PublicSharedSetlist) ✅
```

---

## 검증

### Development 환경 검증

**1. Xcode에서 테스트 앱 실행**
```bash
# Simulator 실행
Xcode → Product → Run (⌘R)
```

**2. 공유 기능 테스트**
```
1. 곡 생성
2. 공유 버튼 탭
3. 콘솔 로그 확인:
   📤 Exporting song to public database: [TITLE]
   📤 Saving to public database...
   ✅ Saved to public database: [RECORD_ID]
   🔗 Share URL: musicon://share/[TOKEN]
```

**3. CloudKit Dashboard에서 레코드 확인**
```
Data → Public Database → Default Zone
→ Record Type: PublicSharedSong
→ Query Records
→ 방금 생성한 레코드가 보여야 함
```

**4. Import 테스트**
```bash
# 콘솔에서 TOKEN 복사 후
xcrun simctl openurl booted "musicon://share/[TOKEN]"

# 예상 동작:
# 1. 앱 실행
# 2. "곡을 가져오시겠습니까?" 알림
# 3. "가져오기" 탭
# 4. 라이브러리에 곡 추가
```

### Production 환경 검증

**⚠️ TestFlight 빌드 필요**

**1. TestFlight 배포**
```
Xcode → Product → Archive
→ Distribute App → App Store Connect
→ Upload
```

**2. TestFlight 테스터로 테스트**
```
TestFlight 앱 설치 → Musicon 설치
→ 공유 기능 테스트
→ CloudKit Dashboard (Production) 확인
```

**3. Production Data 확인**
```
CloudKit Dashboard → Production
→ Data → Public Database
→ 실제 레코드 확인
```

---

## 문제 해결

### 문제 1: "Record type not found"

**증상:**
```
❌ Error: Record type 'PublicSharedSong' not found
```

**원인:**
- Record Type이 생성되지 않음
- 스키마가 배포되지 않음

**해결:**
1. CloudKit Dashboard → Schema → Record Types 확인
2. PublicSharedSong 존재 확인
3. Development/Production 환경 확인
4. 스키마 배포 확인

### 문제 2: "Query failed - field not queryable"

**증상:**
```
❌ Error: Field 'shareToken' is not queryable
```

**원인:**
- shareToken 필드에 Queryable 설정 안 됨

**해결:**
1. Schema → Record Types → PublicSharedSong
2. shareToken 필드 편집
3. ☑️ Queryable 체크
4. Save
5. Schema → Indexes 확인
6. shareToken_INDEX 생성 확인

### 문제 3: "Permission denied"

**증상:**
```
❌ Error: Permission denied to access public database
```

**원인:**
- Public Database 권한 설정 문제
- Container 설정 오류

**해결:**
1. Xcode → Target → Signing & Capabilities
2. iCloud 섹션 확인:
   - ☑️ CloudKit
   - ☑️ Use default container
3. Container: iCloud.com.bear3745.Musicon.v2 확인

### 문제 4: Schema 배포 실패

**증상:**
```
❌ Deployment failed
```

**원인:**
- 네트워크 오류
- 권한 문제
- Apple 서버 문제

**해결:**
1. 네트워크 연결 확인
2. Apple Developer 계정 상태 확인
3. 잠시 후 재시도
4. Apple System Status 확인:
   https://developer.apple.com/system-status/

### 문제 5: Development에서는 작동하나 Production에서 안 됨

**증상:**
- Development 환경: ✅ 정상
- Production 환경: ❌ 실패

**원인:**
- Production 스키마 배포 누락

**해결:**
1. CloudKit Dashboard → Production
2. Schema → Record Types 확인
3. PublicSharedSong/PublicSharedSetlist 확인
4. 없으면 "Deploy Schema Changes" 실행

---

## 스키마 버전 관리

### 스키마 변경 기록

**v1.0 (2026-01-10)**
- PublicSharedSong 생성
- PublicSharedSetlist 생성
- shareToken index 추가

**향후 변경 시:**
1. Development에서 먼저 변경
2. 충분히 테스트
3. Production 배포
4. 이 문서 업데이트

### 스키마 백업

**CloudKit Schema는 자동 버전 관리됨:**
```
Schema → Schema History
→ 모든 배포 히스토리 확인 가능
→ 롤백은 불가능하지만 참조 가능
```

---

## 추가 설정 (선택)

### Security Roles (선택)

**Default 설정:**
- Public Database: 모든 사용자 읽기/쓰기 가능
- 현재 구현에 적합

**보안 강화 필요 시:**
```
Schema → Security Roles
→ Custom Role 생성
→ Public Database 권한 세분화
```

### Subscription (선택)

**Record 변경 알림:**
```
Data → Subscriptions
→ "+" 버튼
→ Record Type: PublicSharedSong
→ Query: [조건]
→ Notification: [설정]
```

**사용 예:**
- 공유된 곡이 삭제되었을 때 알림
- 만료 예정 알림

---

## 요약

### 완료 체크리스트

**Development 환경:**
- [ ] PublicSharedSong Record Type 생성
- [ ] PublicSharedSetlist Record Type 생성
- [ ] shareToken 필드 Queryable 설정
- [ ] Index 생성 확인
- [ ] 테스트 레코드 생성/조회 성공

**Production 환경:**
- [ ] Schema 배포 완료
- [ ] Record Types 확인
- [ ] Indexes 확인
- [ ] TestFlight 빌드 테스트

### 다음 단계

1. ✅ CloudKit 스키마 설정 완료
2. → Xcode 빌드 및 테스트
3. → TestFlight 배포
4. → 실제 디바이스 테스트
5. → App Store 제출

---

**작성자**: Claude Code
**최종 업데이트**: 2026-01-10
**관련 문서**: CLOUDKIT_SNAPSHOT_SHARING_v2.0.md
