# 찬양팀 협업 기능 설계서 (Worship Team Collaboration)

> 작성일: 2026-06-24 · 대상 버전: v2.2.x (신규 메이저 기능)
> 기반: SwiftUI + SwiftData + CloudKit · 현행 v2.1.10 코드베이스 분석 결과 반영

---

## 1. 요구사항 요약

| # | 요구사항 | 설계 키워드 |
|---|---------|------------|
| R1 | 찬양팀 탭 신설, 내 팀 생성·초대 | 신규 탭 + 팀 모델 |
| R2 | 팀에 올린 곡/콘티가 수정될 때마다 팀원에게 즉시 반영 | CloudKit 실시간 동기화 (Subscription + Push) |
| R3 | 내가 만든 곡/콘티를 선택해 팀에 추가 | 깊은 복제(Deep Copy) |
| R4 | 팀 안에서의 수정은 원본 곡/콘티에 영향 없음 | **격리(Isolation)** — 기존 `cloneFrom` 패턴 재사용 |
| R5 | 팀 안에서도 폴더로 곡·콘티 함께 관리 | TeamFolder 모델 |
| R6 | 팀원 추가/삭제 관리 | TeamMembership + 초대 |
| R7 | 3단계 권한: 팀장 / 부팀장 / 팀원 | RBAC (역할 + 권한 플래그) |
| R8 | 팀장이 부팀장 임명, 팀원 권한 개별 설정 | 권한 오버라이드 |
| R9 | 콘티 변경 시 "무엇을 어떻게" 알림/코멘트 | ChangeLog + 알림 |
| R10 | 곡 구조/콘티 순서/곡 삭제/곡 정보 변경 알림 | 변경 타입 분류 |

---

## 2. 핵심 아키텍처 결정 (가장 중요)

### 2.1 문제: 현재 동기화 구조로는 팀 공유 불가

현재 `MusiconApp.swift`는 SwiftData `.automatic` CloudKit 설정을 사용합니다.

```
.automatic → 사용자 개인 Private DB에만 동기화
           → 같은 Apple ID 내 기기끼리만 sync, 타인과 공유 불가
```

**즉, 기존 컨테이너에 팀 모델을 추가해도 팀원 간 공유가 되지 않습니다.**
(각자의 개인 iCloud로만 흘러감) → 팀 데이터는 반드시 **별도의 공유 가능한 CloudKit 영역**에 두어야 합니다.

### 2.2 결정: 데이터 저장소를 2개로 분리

```
┌─────────────────────────────────────────────────────────┐
│ 저장소 A: 개인 데이터 (기존, 변경 없음)                      │
│   ModelContainer(.automatic)                              │
│   Song, Setlist, Folder, Tag, ...                         │
│   → 사용자 Private DB 자동 동기화                           │
├─────────────────────────────────────────────────────────┤
│ 저장소 B: 팀 데이터 (신규)                                  │
│   ModelContainer(cloudKitDatabase: .none)  ← 로컬 캐시      │
│   TeamSong, TeamSetlist, TeamFolder, ...                  │
│   + TeamSyncService (수동 CloudKit 동기화 계층)            │
│   → CloudKit 공유 영역으로 수동 sync                       │
└─────────────────────────────────────────────────────────┘
```

**근거:**
- 개인 데이터 저장소(A)는 데이터 유실 사고 이력(v1.4)이 있어 **절대 건드리지 않음** → 위험 격리
- 팀 데이터는 본질적으로 별도 데이터셋(R4 격리 요구) → 분리가 자연스러움
- 저장소 B를 `cloudKitDatabase: .none`인 별도 SwiftData 컨테이너로 두면, UI는 `@Query`로 편하게 쓰되 동기화만 수동 제어
- 이미 보유한 `CloudKitRecordConverter`, `CloudKitSharingService` 자산 재활용

### 2.3 CloudKit 전송 방식: ✅ **Path A 확정 (2026-06-24 결정)**

> **결정:** Path A — CKShare 비공개 공유 영역 + CKSyncEngine.
> 사유: 팀원 목록·교회 콘텐츠 프라이버시 보호(CloudKit 강제), 개발자 할당량 미소모, 정식 제품 지향.
> 트레이드오프 수용: CKSyncEngine 기반 동기화 계층(P2)이 가장 큰 신규 작업. Path B는 비채택(아래는 비교 참고용).



| 항목 | **Path A: CKShare 비공개 공유 영역** (권장) | **Path B: Public DB + teamID 스코핑** |
|------|--------------------------------------------|--------------------------------------|
| 보안 | 🛡️ 팀원만 접근 (CloudKit이 강제) | ⚠️ 앱 사용자면 이론상 조회 가능 (앱 로직 의존) |
| 초대 | Apple 공유 시트 / `ShareLink` (CKShare) | 초대 코드·링크 (기존 slug 방식 재사용) |
| 동기화 | `CKSyncEngine`(iOS 17+) 권장 | `CKQuerySubscription` (teamID 필터) |
| 저장 비용 | 각 사용자 iCloud 할당량 | **개발자 CloudKit 할당량** (확장 시 비용) |
| 구현 난이도 | 높음 (sync 엔진) | 중간 (기존 패턴 확장) |
| 멤버 목록 보안 | 보호됨 | 노출 위험 |
| MVP 적합성 | △ | ◎ (가장 빠름) |

> **권장: Path A** — 찬양팀 멤버 목록·교회 콘텐츠는 프라이버시가 중요하고, 공개 DB는 개발자 할당량을 소모합니다. 단, `CKSyncEngine` 기반 동기화 계층 구축이 가장 큰 작업입니다.
> **MVP 우선이라면 Path B** — 기존 공유 코드 패턴을 그대로 확장해 가장 빨리 출시 가능하나 보안·비용 트레이드오프 존재.

> ⚠️ **두 방식 모두 3단계 RBAC·수정요청·변경로그는 앱 레벨에서 직접 구현해야 합니다.** CKShare의 권한 모델은 read/readWrite 2단계뿐이라 요구사항(R7~R10)을 충족하지 못합니다. 따라서 권한·알림 로직은 전송 방식과 무관하게 공통입니다.

---

## 3. 데이터 모델 설계

> 모두 신규 `@Model` (저장소 B). 기존 모델은 변경하지 않음 → 마이그레이션 안전(추가 전용).

### 3.1 WorshipTeam (찬양팀)
```
id: UUID
name: String                       // 팀 이름
ownerUserID: String                // 생성자(초기 팀장) CKUserRecordID
iconName / colorHex: String        // Folder 패턴 재사용
inviteCode: String                 // 초대 코드 (Path B) 또는 CKShare URL (Path A)
createdAt / updatedAt: Date
```

### 3.2 TeamMembership (팀원) — RBAC 핵심
```
id: UUID
teamID: UUID
userID: String                     // CKUserRecordID
displayName: String                // 표시 이름
role: TeamRole                     // .leader / .coLeader / .member
permissionOverride: Int?           // nil이면 역할 기본 권한, 값 있으면 개별 설정(비트마스크)
status: MemberStatus               // .invited / .active / .removed
joinedAt: Date
```

```swift
enum TeamRole: String, Codable { case leader, coLeader, member }
enum MemberStatus: String, Codable { case invited, active, removed }

// 권한 비트마스크 (개별 오버라이드 가능)
struct TeamPermission: OptionSet {
    let rawValue: Int
    static let viewContent     = TeamPermission(rawValue: 1 << 0) // 콘티 보기
    static let requestEdit     = TeamPermission(rawValue: 1 << 1) // 수정 요청
    static let comment         = TeamPermission(rawValue: 1 << 2) // 코멘트
    static let editContent     = TeamPermission(rawValue: 1 << 3) // 곡/콘티 수정
    static let deleteContent   = TeamPermission(rawValue: 1 << 4) // 곡/콘티 삭제
    static let manageFolders   = TeamPermission(rawValue: 1 << 5) // 폴더 관리
    static let approveRequests = TeamPermission(rawValue: 1 << 6) // 수정요청 승인
    static let manageMembers   = TeamPermission(rawValue: 1 << 7) // 팀원 추가/삭제
    static let manageRoles     = TeamPermission(rawValue: 1 << 8) // 역할/권한 변경
}
```

**역할별 기본 권한:**
| 권한 | 팀장 | 부팀장 | 팀원 |
|------|:---:|:---:|:---:|
| viewContent | ✅ | ✅ | ✅ |
| requestEdit | ✅ | ✅ | ✅ |
| comment | ✅ | ✅ | ✅ |
| editContent | ✅ | ✅ | ❌ |
| deleteContent | ✅ | ✅ | ❌ |
| manageFolders | ✅ | ✅ | ❌ |
| approveRequests | ✅ | ✅ | ❌ |
| manageMembers | ✅ | ⚙️(설정) | ❌ |
| manageRoles | ✅ | ❌ | ❌ |

- **팀장(leader)**: 전 권한. 부팀장 임명(R8), 팀원별 권한 오버라이드 설정.
- **부팀장(coLeader)**: 콘텐츠 관리. 팀원 관리는 팀장이 ON/OFF.
- **팀원(member)**: 보기·수정요청·코멘트만(R7). 팀장이 개별적으로 권한 추가 가능(`permissionOverride`).

### 3.3 TeamFolder (팀 폴더) — R5
기존 `Folder` 구조를 팀 스코프로 미러링. 곡·콘티 함께 보관, 최대 2단계 중첩.
```
id, teamID, name, iconName, colorHex, sortOrder
parentID: UUID?                    // 중첩 (관계 대신 ID 참조 — CloudKit 직렬화 단순화)
```

### 3.4 TeamSong / TeamSetlist (격리된 복제본) — R3, R4
개인 `Song`/`Setlist`의 **깊은 복제본**. 기존 `SetlistItem.cloneFrom` 철학 그대로.
```
TeamSong:
  id, teamID, folderID: UUID?
  originPersonalSongID: UUID?      // 출처 추적용(되돌리기 X, 참조만)
  title, key, tempo, timeSignature, notes, youtubeLink
  sheetMusicImages: [Data]         // CKAsset로 동기화
  sectionsJSON: String             // 곡 구조 직렬화 (CloudKitRecordConverter 재사용)
  sectionPinsJSON, chordPinsJSON, annotation...
  lastEditedByUserID: String
  updatedAt: Date

TeamSetlist:
  id, teamID, folderID: UUID?
  originPersonalSetlistID: UUID?
  title, performanceDate, notes
  items: [TeamSetlistItem]         // 콘티 항목 (순서 포함)

TeamSetlistItem:
  id, order, title, key, tempo, ... (SetlistItem과 동일 필드)
  sectionsJSON, sheetMusicImages
```

> **격리 보장:** 팀 추가 시 개인 데이터 → Team* 로 **값 복사**만 수행. 이후 팀 안 수정은 Team* 만 변경, 원본 `Song`/`Setlist`는 불변(R4). 역방향 동기화 없음.

### 3.5 ChangeLogEntry (변경 알림/코멘트) — R9, R10
```
id, teamID
targetType: TargetType             // .song / .setlist / .folder / .member
targetID: UUID
authorUserID, authorName: String
changeType: ChangeType             // 아래 enum
summaryText: String                // "BPM 72 → 76", "Verse 2를 Chorus 뒤로 이동"
diffJSON: String?                  // before/after 상세 (선택)
createdAt: Date
```

```swift
enum ChangeType: String, Codable {
    case songStructureEdited  // 곡 구조 수정 (R10)
    case setlistReordered     // 콘티 순서 수정 (R10)
    case songRemoved          // 곡 삭제 (R10)
    case songInfoChanged      // 곡 정보 변경: key/tempo/notes 등 (R10)
    case songAdded            // 곡 추가
    case setlistEdited        // 콘티 일반 수정
    case folderChanged        // 폴더 이동/생성
    case memberJoined, memberRemoved, roleChanged  // 멤버 변경
    case comment              // 자유 코멘트
}
```

**알림 생성 위치:** 팀 콘텐츠 변경을 수행하는 모든 코드 경로에서 `TeamActivityService.log(...)` 호출 → ChangeLogEntry 생성 → 동기화 → 타 팀원 기기에 푸시.
**요약 문구 생성:** 변경 전/후 값을 비교해 사람이 읽을 수 있는 문장으로 조립 (예: `"\(authorName)님이 '\(songTitle)'의 BPM을 \(old)→\(new)로 변경"`).

### 3.6 EditRequest (수정 요청) — R7 팀원 워크플로
```
id, teamID, targetType, targetID
requesterUserID, requesterName: String
message: String                    // "2절 키를 A로 올려주세요"
proposedDiffJSON: String?          // 선택: 구체적 제안
status: RequestStatus              // .pending / .approved / .rejected
reviewedByUserID: String?
createdAt, reviewedAt: Date?
```
팀원은 직접 수정 대신 EditRequest 생성 → 팀장/부팀장에게 알림 → 승인 시 실제 변경 + ChangeLog 기록.

---

## 4. 실시간 동기화 설계 (R2)

```
[팀장 기기]                        [CloudKit]                    [팀원 기기]
편집 → Team* 로컬 저장
     → TeamSyncService 업로드  ──▶  레코드 변경
                                    Subscription 발화
                                    silent push (content-available) ──▶ 백그라운드 수신
                                                                        → 변경분 fetch
                                                                        → 로컬 캐시 갱신
                                                                        → @Query 자동 UI 갱신
                                                                        → ChangeLog면 사용자 알림 표시
```

- **구독:** Path A는 `CKDatabaseSubscription`(공유 DB), Path B는 `CKQuerySubscription`(predicate: `teamID == X`)
- **푸시:** `CKSubscription.NotificationInfo`에 `shouldSendContentAvailable = true` (조용한 푸시) → 앱이 변경분만 fetch
- **앱 내 즉시 갱신:** 포어그라운드 상태면 push 수신 즉시 fetch, NotificationCenter로 화면 갱신
- **충돌 해결:** `updatedAt` 기준 last-writer-wins + 서버 레코드 변경 토큰. 콘티 순서 등 구조적 충돌은 팀장 우선 정책 옵션
- **푸시 권한:** 사용자 알림 권한 요청 필요(첫 팀 가입 시). 조용한 푸시는 권한 불필요하나, 사용자 대면 알림(R9)은 권한 필요

> ⚠️ `.automatic` SwiftData 컨테이너는 자체 구독을 관리하지만, 저장소 B는 **수동**이므로 구독·푸시 등록을 `TeamSyncService`에서 직접 구현해야 합니다. APNs(원격 알림) Capability 활성화 필요.

---

## 5. 서비스 계층 설계

| 서비스 | 책임 |
|--------|------|
| `TeamSyncService` | 저장소 B ↔ CloudKit 동기화(업로드/fetch/구독/푸시 처리). Path A면 `CKSyncEngine` 래핑 |
| `TeamMembershipService` | 팀 생성·초대·수락·팀원 추가/삭제·역할/권한 변경 (R6~R8) |
| `TeamContentService` | 개인 곡/콘티 → 팀 복제 추가(R3,R4), 팀 내 곡/콘티/폴더 CRUD |
| `TeamActivityService` | ChangeLog 생성·요약 문구 조립·알림 발송 (R9,R10), EditRequest 처리 |
| `TeamPermissionGuard` | 현재 사용자 역할/권한 기반 액션 허용 여부 검사 (UI 비활성화 + 서버 측 방어) |

기존 자산 재사용:
- `CloudKitRecordConverter` → Team* ↔ CKRecord 변환 확장
- `CloudKitSharingService`의 CKAsset 직렬화(`createAssets`/`loadImages`), 섹션 JSON 직렬화 헬퍼
- `CloudKitManager` → 계정 상태 확인

---

## 6. UI 설계

> ⚠️ 참고: 요청하신 `--magic` 플래그는 21st.dev **웹(React)** 컴포넌트 생성기로, 본 프로젝트의 **SwiftUI**에는 적용 불가합니다. 아래는 네이티브 SwiftUI 구조 설계입니다.

### 6.1 탭 추가 (RootView.swift + MusiconApp.swift)
```swift
// MainTab (iPhone TabView) + SidebarTab (iPad) 모두에 .team 추가
enum MainTab: Int, CaseIterable {
    case songs, setlists, team, settings   // ⚠️ rawValue 순서 변경 주의
    // icon: "person.3.fill" / title: "찬양팀"
}
```
> 메모리 노트(피드백): iPhone/iPad UI는 별개 개발 원칙 → 두 레이아웃 모두에 명시적으로 추가 필요.

### 6.2 화면 구성
```
찬양팀 탭
├── TeamListView                 내 팀 목록 + [+팀 만들기] [팀 참여(코드/링크)]
│
├── TeamHomeView (팀 선택 시)     대시보드
│   ├── 활동 피드 (ChangeLog 최신) ← R9 알림 진입점
│   ├── 폴더/곡/콘티 브라우저       ← TeamFolderBrowserView (R5)
│   └── 도구막대: [팀원 관리] [활동] [+추가]
│
├── TeamFolderBrowserView        폴더·곡·콘티 통합 표시 (기존 콘티 폴더 브라우저 패턴 재사용)
│   └── AddToTeamPicker          내 곡/콘티 다중선택 → 팀 추가 (R3)
│
├── TeamSongDetailView           역할 기반: 팀장/부팀장=편집, 팀원=보기+[수정요청]
├── TeamSetlistDetailView        콘티 보기/편집 + 순서 변경(권한 시)
│
├── TeamMemberView               팀원 목록 (R6)
│   ├── [팀원 추가] [삭제(스와이프)]
│   ├── 역할 변경: 팀장→부팀장 임명 (R8)
│   └── MemberPermissionView     팀원별 권한 토글 (R8)
│
├── TeamActivityFeedView         전체 변경 이력 + 코멘트 (R9,R10)
│   └── 각 항목: "누가 / 무엇을 / 어떻게" + 코멘트 달기
│
└── EditRequestView / ReviewView 수정요청 작성(팀원) / 승인·반려(팀장) (R7)
```

### 6.3 권한 기반 UI 패턴
```swift
// 모든 편집 액션은 TeamPermissionGuard 통과
if permissionGuard.can(.editContent) {
    Button("수정") { ... }
} else if permissionGuard.can(.requestEdit) {
    Button("수정 요청") { showEditRequest = true }
}
```

### 6.4 딥링크 (팀 초대)
`MusiconApp.handleIncomingURL`에 `musicon://team/<inviteCode>` (Path B) 또는 CKShare metadata 처리(Path A) 분기 추가. 기존 share URL 처리 패턴 확장.

---

## 7. 구현 로드맵 (단계별)

| Phase | 범위 | 산출물 |
|-------|------|--------|
| **P0** | 전송 방식 확정 + CloudKit 스키마 설계 + Capability(APNs) | 의사결정, CloudKit 콘솔 레코드 타입 |
| **P1** | 저장소 B(SwiftData `.none`) + Team* 모델 + 팀 생성/조회(동기화 없이 로컬) | 모델, TeamListView |
| **P2** | `TeamSyncService` 동기화(업로드/fetch) + 구독/푸시 → R2 실시간 | 동기화 계층 |
| **P3** | 개인→팀 복제 추가(R3,R4) + TeamFolder(R5) + 팀 콘텐츠 CRUD | TeamContentService, 브라우저 |
| **P4** | 멤버십·초대·RBAC(R6,R7,R8) + 권한 가드 | TeamMembershipService, 멤버 화면 |
| **P5** | ChangeLog 알림(R9,R10) + EditRequest 워크플로 | TeamActivityService, 활동 피드 |
| **P6** | 사용자 대면 푸시 알림 + 코멘트 + 폴리시 | 알림 권한, 코멘트 |
| **P7** | iPad 레이아웃 패리티 + 다국어(현지화 키) + 베타 테스트 | iPad 화면, 로컬라이즈 |

---

## 8. 리스크 및 트레이드오프 (정직한 평가)

| 리스크 | 영향 | 완화 |
|--------|------|------|
| **수동 CloudKit 동기화 엔진 복잡도** | 높음 | `CKSyncEngine`(iOS17+) 사용으로 토큰/재시도 위임. 가장 큰 미검증 작업 |
| 개인 저장소(A) 데이터 유실 재발 | 치명적 | 저장소 분리로 **A를 전혀 건드리지 않음**. 스키마는 추가 전용 |
| 충돌 동시 편집 | 중간 | last-writer-wins + 팀장 우선 옵션. 실시간 락은 범위 외(MVP 제외) |
| Public DB 보안/비용 (Path B) | 중간 | Path A 권장. Path B 선택 시 ID 난수화 + 앱 레벨 검증 |
| 푸시 인프라(APNs) 설정 | 중간 | Apple Developer 인증서/Capability 필요. 조용한 푸시부터 시작 |
| RBAC 서버 측 강제 불가 | 중간 | CloudKit은 레코드 단위 권한만. 앱 레벨 가드 + Path A의 공유 영역 격리로 보완 |
| iPad/다국어 추가 작업 | 낮음 | 기존 패턴 존재. P7로 분리 |

**솔직한 결론:** 기술적으로 **실현 가능**하며, 격리(R4)는 기존 `cloneFrom` 패턴으로 이미 검증된 토대가 있습니다. 가장 큰 미지수는 **저장소 B의 수동 CloudKit 동기화 계층(P2)** 으로, 이 프로젝트에서 처음 구축하는 영역입니다. RBAC·알림(R7~R10)은 앱 로직으로 명확히 구현 가능합니다. MVP는 Path B로 빠르게, 정식 제품은 Path A를 권장합니다.

---

## 9. 다음 단계

1. ✅ **전송 방식 확정 — Path A (CKShare + CKSyncEngine)** (2026-06-24 결정)
2. ⏸ 현재 상태: **설계 검토 단계에서 보류** (구현 미착수)
3. (재개 시) CloudKit Console에 신규 레코드 타입 스키마 설계 (Dev → Production 배포는 사용자 수동, CloudKit 변경 워크플로 준수)
4. (재개 시) P1부터 `/sc:implement` 로 단계별 구현
