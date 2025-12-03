# 세트리스트 공유 기능 설계 문서

## 📋 목차
1. [개요](#개요)
2. [요구사항](#요구사항)
3. [CloudKit 공유 아키텍처](#cloudkit-공유-아키텍처)
4. [데이터 모델 설계](#데이터-모델-설계)
5. [공유 플로우](#공유-플로우)
6. [UI/UX 설계](#uiux-설계)
7. [구현 계획](#구현-계획)
8. [보안 및 권한](#보안-및-권한)

---

## 개요

### 목적
Musicon 앱에서 사용자가 생성한 세트리스트를 가까운 사람들(가족, 밴드 멤버, 친구 등)과 안전하게 공유할 수 있는 기능을 제공합니다.

### 핵심 특징
- 🔐 **프라이빗 공유**: 공개 커뮤니티가 아닌 초대 기반 공유
- ☁️ **CloudKit 기반**: Apple의 CloudKit 공유 기능 활용
- 🔄 **실시간 동기화**: 공유된 세트리스트의 변경사항 자동 동기화
- 👥 **권한 관리**: 읽기 전용 또는 편집 가능 권한 설정

---

## 요구사항

### 기능 요구사항

#### FR-1: 세트리스트 공유 생성
- [ ] 사용자는 자신이 생성한 세트리스트를 공유할 수 있다
- [ ] 공유 링크 또는 초대 메시지를 생성할 수 있다
- [ ] 공유 시 권한(읽기 전용/편집 가능)을 설정할 수 있다

#### FR-2: 공유 초대 수락
- [ ] 초대받은 사용자는 공유 링크를 통해 세트리스트에 접근할 수 있다
- [ ] 공유 수락 시 자신의 라이브러리에 추가된다
- [ ] 거부 옵션도 제공된다

#### FR-3: 공유 세트리스트 접근
- [ ] 공유된 세트리스트는 별도 섹션에서 확인 가능하다
- [ ] 자신의 세트리스트와 공유받은 세트리스트를 구분할 수 있다
- [ ] 권한에 따라 편집 가능 여부가 결정된다

#### FR-4: 공유 관리
- [ ] 소유자는 언제든지 공유를 중지할 수 있다
- [ ] 소유자는 참여자 목록을 확인할 수 있다
- [ ] 소유자는 개별 참여자의 권한을 변경할 수 있다
- [ ] 소유자는 개별 참여자를 제거할 수 있다

#### FR-5: 공유 참여자 알림
- [ ] 세트리스트가 공유되면 참여자에게 알림이 전송된다
- [ ] 공유가 중지되면 참여자에게 알림이 전송된다
- [ ] 중요한 변경사항이 있을 때 선택적 알림

### 비기능 요구사항

#### NFR-1: 성능
- 공유 링크 생성 시간 < 3초
- 공유 수락 후 세트리스트 로드 시간 < 5초
- 실시간 동기화 딜레이 < 10초

#### NFR-2: 보안
- CloudKit의 기본 암호화 활용
- 공유 링크는 인증된 iCloud 사용자만 접근 가능
- 권한 검증은 서버 측에서 수행

#### NFR-3: 사용성
- 공유 플로우는 3단계 이내로 완료
- iOS 표준 공유 UI 패턴 활용
- 명확한 공유 상태 표시

---

## CloudKit 공유 아키텍처

### CloudKit 공유 방식

Apple의 CloudKit은 두 가지 공유 방식을 제공합니다:
1. **Public Database**: 모든 사용자가 접근 가능 (커뮤니티 공유)
2. **Shared Database**: 초대된 사용자만 접근 가능 ✅ **우리가 사용할 방식**

### 아키텍처 다이어그램

```
┌─────────────────────────────────────────────────────────────┐
│                        iCloud                                │
│  ┌────────────────────────────────────────────────────────┐ │
│  │                 Private Database                        │ │
│  │  ┌──────────────┐  ┌──────────────┐  ┌─────────────┐ │ │
│  │  │   Setlist    │  │ SetlistItem  │  │    Song     │ │ │
│  │  │  (Owner)     │──│              │──│             │ │ │
│  │  └──────────────┘  └──────────────┘  └─────────────┘ │ │
│  └────────────────────────────────────────────────────────┘ │
│                              │                               │
│                              │ CKShare                       │
│                              ▼                               │
│  ┌────────────────────────────────────────────────────────┐ │
│  │                  Shared Database                        │ │
│  │  ┌──────────────┐  ┌──────────────┐                   │ │
│  │  │   Setlist    │  │ SetlistItem  │                   │ │
│  │  │ (Shared Ref) │──│ (Shared Ref) │                   │ │
│  │  └──────────────┘  └──────────────┘                   │ │
│  │         │                   │                           │ │
│  │         │                   │                           │ │
│  │    Participant A      Participant B                    │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### CKShare 구조

```swift
CKShare {
    - shareURL: URL                    // 공유 링크
    - owner: CKUserIdentity            // 소유자
    - participants: [CKShareParticipant] // 참여자 목록
    - publicPermission: CKSharePermission // 공개 권한 (.none)
}

CKShareParticipant {
    - permission: .readOnly | .readWrite  // 권한
    - role: .owner | .participant         // 역할
    - acceptanceStatus: .pending | .accepted | .removed
}
```

---

## 데이터 모델 설계

### Setlist 모델 확장

```swift
@Model
final class Setlist {
    // 기존 필드들...
    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var performanceDate: Date?
    var notes: String?
    @Relationship(deleteRule: .cascade)
    var items: [SetlistItem]?

    // 🆕 공유 관련 필드

    /// CloudKit Share 레코드 ID (공유된 경우에만 존재)
    var shareRecordID: String?

    /// 공유 상태
    var sharingStatus: SharingStatus = .notShared

    /// 소유자 정보 (공유받은 경우 원 소유자 식별)
    var ownerName: String?

    /// 내 권한 (공유받은 경우)
    var myPermission: SharePermission?

    /// 마지막 공유 업데이트 시간
    var lastShareUpdate: Date?
}

enum SharingStatus: String, Codable {
    case notShared          // 공유되지 않음
    case ownedAndShared     // 내가 소유하고 공유함
    case sharedWithMe       // 다른 사람이 공유함
}

enum SharePermission: String, Codable {
    case readOnly           // 읽기 전용
    case readWrite          // 편집 가능
}
```

### ShareMetadata 모델 (로컬 메타데이터)

```swift
@Model
final class ShareMetadata {
    var id: UUID
    var setlistID: UUID                  // 연결된 세트리스트
    var shareRecordID: String            // CKShare 레코드 ID
    var shareURL: String?                // 공유 링크
    var createdAt: Date
    var participantCount: Int = 0
    var isActive: Bool = true

    @Relationship
    var participants: [ShareParticipant]?
}

@Model
final class ShareParticipant {
    var id: UUID
    var userIdentity: String             // CKUserIdentity 식별자
    var displayName: String?
    var permission: SharePermission
    var acceptanceStatus: ParticipantStatus
    var joinedAt: Date?

    @Relationship(inverse: \ShareMetadata.participants)
    var shareMetadata: ShareMetadata?
}

enum ParticipantStatus: String, Codable {
    case pending
    case accepted
    case removed
}
```

---

## 공유 플로우

### 1. 공유 생성 플로우

```
사용자 행동                    시스템 처리
────────────────────────────────────────────────────
1. 세트리스트 선택
   "공유" 버튼 탭        →     권한 체크
                                (소유자인지 확인)
                                      │
2. 권한 선택              ←     ─────┘
   - 읽기 전용
   - 편집 가능
         │
         ▼
3. 공유 방법 선택        →     CKShare 객체 생성
   - 메시지                     + Setlist 연결
   - 메일                       + SetlistItem 연결
   - AirDrop                    + 권한 설정
   - 복사                             │
         │                             ▼
         │                       CloudKit 저장
         │                             │
         │                             ▼
         │                       공유 링크 생성
         │                             │
         ▼                             ▼
4. 공유 실행            ←     공유 UI 표시
                              (UIActivityViewController)
                                      │
                                      ▼
                              ShareMetadata 저장
                              (로컬 메타데이터)
```

### 2. 공유 수락 플로우

```
초대받은 사용자              시스템 처리
────────────────────────────────────────────────────
1. 공유 링크 탭          →     Universal Link 처리
   (메시지/메일 등)              App Delegate
                                      │
                                      ▼
                              CKShare 검증
                              (유효성 확인)
                                      │
                                      ▼
2. 수락 확인 화면        ←     세트리스트 정보 표시
   - 제목                       - 소유자 이름
   - 곡 목록 미리보기           - 권한 정보
   - 소유자                          │
         │                             │
         ├─[수락]──────────────────────┤
         │                             ▼
         │                       CKAcceptSharesOperation
         │                             │
         │                             ▼
         │                       로컬 DB에 추가
         │                       (sharingStatus = .sharedWithMe)
         │                             │
         ▼                             ▼
3. 내 세트리스트에       ←     동기화 시작
   추가 완료                   (자동 업데이트)
         │
         ├─[거부]──────────→     공유 거부 처리
         │                       (아무 작업 없음)
         ▼
```

### 3. 공유 관리 플로우

```
소유자 행동                    시스템 처리
────────────────────────────────────────────────────
1. "공유 관리" 탭        →     ShareMetadata 로드
                                참여자 목록 표시
                                      │
                                      ▼
2. 참여자 목록 표시      ←     ─────┘
   - 이름
   - 권한
   - 상태
         │
         ├─[권한 변경]────────→     CKShare 업데이트
         │                             │
         │                             ▼
         │                       CloudKit 저장
         │                             │
         │                             ▼
         │                       참여자에게 알림
         │
         ├─[참여자 제거]──────→     CKShare 업데이트
         │                       (participant 제거)
         │                             │
         │                             ▼
         │                       CloudKit 저장
         │                             │
         │                             ▼
         │                       참여자에게 알림
         │
         └─[공유 중지]────────→     CKShare 삭제
                                      │
                                      ▼
                                모든 참여자 제거
                                      │
                                      ▼
                                ShareMetadata 삭제
                                      │
                                      ▼
                                Setlist.sharingStatus
                                = .notShared
```

---

## UI/UX 설계

### 1. 세트리스트 목록 화면

```
┌─────────────────────────────────────┐
│  세트리스트                   🔍 ➕   │
├─────────────────────────────────────┤
│                                      │
│  내 세트리스트                        │
│  ┌──────────────────────────────┐  │
│  │ 📋 크리스마스 콘서트          │  │
│  │    5곡 • 2024.12.24          │  │
│  │                       👥🔗    │  │  ← 공유 중 표시
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ 📋 주일 예배                  │  │
│  │    8곡 • 2024.11.30          │  │
│  └──────────────────────────────┘  │
│                                      │
│  공유받은 세트리스트                  │
│  ┌──────────────────────────────┐  │
│  │ 📋 밴드 연습 #5               │  │
│  │    6곡 • John님과 공유        │  │
│  │                       👁️      │  │  ← 권한 표시
│  └──────────────────────────────┘  │
│                                      │
└─────────────────────────────────────┘
```

**아이콘 설명**:
- 👥: 공유 중 (소유자)
- 🔗: 링크 생성됨
- 👁️: 읽기 전용
- ✏️: 편집 가능

### 2. 세트리스트 상세 화면 (공유 버튼 추가)

```
┌─────────────────────────────────────┐
│ ← 크리스마스 콘서트          편집 ⋯  │ ← 공유 옵션
├─────────────────────────────────────┤
│  📅 2024.12.24                       │
│  📝 메모: 조용한밤 A키로 변경         │
│                                      │
│  곡 목록 (5곡)                        │
│  1. 고요한 밤 거룩한 밤               │
│  2. 기쁘다 구주 오셨네                │
│  ...                                 │
│                                      │
│  ┌────────────────────────────────┐ │
│  │ 🔗 공유 설정                    │ │  ← 새로운 섹션
│  │                                 │ │
│  │ 상태: 공유 중 (3명)             │ │
│  │                                 │ │
│  │ [공유 관리]   [공유 중지]       │ │
│  └────────────────────────────────┘ │
│                                      │
└─────────────────────────────────────┘
```

### 3. 공유 시작 화면

```
┌─────────────────────────────────────┐
│           세트리스트 공유             │
│                                      │
│  크리스마스 콘서트                    │
│  5곡                                 │
│                                      │
│  권한 설정                            │
│  ┌──────────────────────────────┐  │
│  │ ○ 보기만 가능                 │  │
│  │   다른 사람이 볼 수만 있습니다│  │
│  │                               │  │
│  │ ● 편집 가능                   │  │ ← 선택됨
│  │   다른 사람이 수정할 수 있습니│  │
│  │   다                          │  │
│  └──────────────────────────────┘  │
│                                      │
│  ┌────────────────────────────────┐│
│  │        공유 방법 선택           ││
│  │                                ││
│  │  📱 메시지  ✉️ 메일  🔗 링크 복사││
│  │  ✈️ AirDrop  ⋯ 더보기         ││
│  └────────────────────────────────┘│
│                                      │
│            [취소]   [공유]           │
└─────────────────────────────────────┘
```

### 4. 공유 수락 화면

```
┌─────────────────────────────────────┐
│         세트리스트 초대               │
│                                      │
│  John님이 세트리스트를 공유했습니다    │
│                                      │
│  ┌──────────────────────────────┐  │
│  │ 📋 밴드 연습 #5               │  │
│  │                               │  │
│  │ 6곡                           │  │
│  │ 편집 가능                      │  │
│  │                               │  │
│  │ 곡 목록 미리보기:              │  │
│  │ 1. Amazing Grace              │  │
│  │ 2. How Great Thou Art         │  │
│  │ 3. 10,000 Reasons             │  │
│  │ ...                           │  │
│  └──────────────────────────────┘  │
│                                      │
│  이 세트리스트를 내 라이브러리에      │
│  추가하시겠습니까?                    │
│                                      │
│            [거부]   [수락]           │
└─────────────────────────────────────┘
```

### 5. 공유 관리 화면

```
┌─────────────────────────────────────┐
│ ← 공유 관리                          │
├─────────────────────────────────────┤
│  크리스마스 콘서트                    │
│                                      │
│  공유 링크                            │
│  ┌──────────────────────────────┐  │
│  │ https://icloud.com/...        │  │
│  │                      [복사]   │  │
│  └──────────────────────────────┘  │
│                                      │
│  참여자 (3명)                         │
│                                      │
│  ┌──────────────────────────────┐  │
│  │ 👤 Sarah Kim                  │  │
│  │    편집 가능         [권한 ▼] │  │
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ 👤 Mike Lee                   │  │
│  │    보기만 가능       [권한 ▼] │  │
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ 👤 Jenny Park (보류 중)       │  │
│  │    편집 가능         [권한 ▼] │  │
│  └──────────────────────────────┘  │
│                                      │
│  ┌────────────────────────────────┐│
│  │      [새 초대 추가]             ││
│  └────────────────────────────────┘│
│                                      │
│  ┌────────────────────────────────┐│
│  │   🗑️ [공유 중지]                ││
│  └────────────────────────────────┘│
│                                      │
└─────────────────────────────────────┘
```

---

## 구현 계획

### Phase 1: 기본 인프라 구축 (Week 1-2)

#### 1.1 데이터 모델 확장
- [ ] Setlist 모델에 공유 관련 필드 추가
- [ ] ShareMetadata 모델 생성
- [ ] ShareParticipant 모델 생성
- [ ] Migration 스크립트 작성

#### 1.2 CloudKit 매니저 확장
- [ ] CloudKitSharingManager 클래스 생성
- [ ] CKShare 생성 메서드 구현
- [ ] CKShare 저장 메서드 구현
- [ ] 공유 상태 동기화 메서드 구현

```swift
@MainActor
final class CloudKitSharingManager: ObservableObject {

    // MARK: - 공유 생성

    /// 세트리스트 공유 생성
    func createShare(for setlist: Setlist, permission: SharePermission) async throws -> CKShare

    /// 공유 링크 가져오기
    func getShareURL(for share: CKShare) -> URL?

    // MARK: - 공유 수락

    /// 공유 초대 수락
    func acceptShare(with metadata: CKShareMetadata) async throws

    /// 공유 거부
    func declineShare(with metadata: CKShareMetadata) async throws

    // MARK: - 공유 관리

    /// 참여자 목록 가져오기
    func fetchParticipants(for share: CKShare) async throws -> [CKShareParticipant]

    /// 참여자 권한 변경
    func updatePermission(for participant: CKShareParticipant, to permission: SharePermission) async throws

    /// 참여자 제거
    func removeParticipant(_ participant: CKShareParticipant, from share: CKShare) async throws

    /// 공유 중지
    func stopSharing(setlist: Setlist) async throws

    // MARK: - 동기화

    /// 공유된 세트리스트 변경사항 동기화
    func syncSharedSetlist(_ setlist: Setlist) async throws
}
```

### Phase 2: UI 구현 (Week 3-4)

#### 2.1 공유 시작 UI
- [ ] ShareSetlistView 생성 (공유 설정 화면)
- [ ] 권한 선택 UI
- [ ] UIActivityViewController 통합 (공유 방법 선택)

#### 2.2 공유 수락 UI
- [ ] AcceptShareView 생성 (공유 수락 화면)
- [ ] Universal Link 처리 (App Delegate)
- [ ] 세트리스트 미리보기 UI

#### 2.3 공유 관리 UI
- [ ] ManageShareView 생성 (공유 관리 화면)
- [ ] 참여자 목록 UI
- [ ] 권한 변경 액션 시트
- [ ] 공유 중지 확인 다이얼로그

#### 2.4 세트리스트 목록 UI 업데이트
- [ ] 공유 상태 아이콘 추가
- [ ] "공유받은 세트리스트" 섹션 추가
- [ ] 필터링 및 정렬 옵션 추가

### Phase 3: 동기화 및 알림 (Week 5)

#### 3.1 실시간 동기화
- [ ] CKQuerySubscription 설정 (변경사항 감지)
- [ ] NSPersistentCloudKitContainer 이벤트 처리
- [ ] 충돌 해결 로직 구현

#### 3.2 푸시 알림
- [ ] APNs 설정
- [ ] 공유 초대 알림
- [ ] 공유 중지 알림
- [ ] 중요 변경사항 알림 (선택적)

### Phase 4: 테스트 및 최적화 (Week 6)

#### 4.1 기능 테스트
- [ ] 공유 생성 테스트
- [ ] 공유 수락 테스트
- [ ] 권한 변경 테스트
- [ ] 동기화 테스트
- [ ] 오프라인 시나리오 테스트

#### 4.2 성능 최적화
- [ ] 대용량 세트리스트 공유 최적화
- [ ] 네트워크 효율성 개선
- [ ] 배터리 소모 최소화

#### 4.3 에러 처리
- [ ] 네트워크 오류 처리
- [ ] 권한 오류 처리
- [ ] 공유 한도 초과 처리
- [ ] 사용자 친화적 오류 메시지

---

## 보안 및 권한

### CloudKit 보안

#### 1. 데이터 암호화
- CloudKit은 기본적으로 전송 및 저장 시 암호화 제공
- End-to-end 암호화는 제공되지 않음 (Apple이 복호화 가능)
- 민감한 정보는 추가 암호화 고려

#### 2. 인증
- iCloud 계정 기반 인증
- 공유 링크는 인증된 사용자만 접근 가능
- 비인증 사용자는 앱 다운로드 및 로그인 필요

#### 3. 권한 관리

**공개 권한 (Public Permission)**:
- `.none`: 공개 접근 불가 ✅ **우리가 사용**
- `.readOnly`: 누구나 읽기 가능
- `.readWrite`: 누구나 편집 가능

**참여자 권한 (Participant Permission)**:
- `.readOnly`: 보기만 가능
- `.readWrite`: 편집 가능

**권한 검증**:
```swift
func canEdit(setlist: Setlist, user: CKUserIdentity) -> Bool {
    // 1. 소유자인 경우
    if setlist.sharingStatus == .ownedAndShared {
        return true
    }

    // 2. 공유받은 경우 권한 확인
    if setlist.sharingStatus == .sharedWithMe {
        return setlist.myPermission == .readWrite
    }

    return false
}
```

### 데이터 프라이버시

#### 1. 공유 범위 제한
- 전체 세트리스트만 공유 (개별 곡은 공유 불가)
- 세트리스트의 모든 하위 데이터(SetlistItem, 악보 등) 포함
- Song 원본은 공유되지 않음 (SetlistItem은 복제본)

#### 2. 참여자 정보
- 참여자 이름과 이메일만 표시
- 추가 개인정보는 공유되지 않음
- CloudKit이 자동으로 익명화 처리

#### 3. 공유 추적
- 공유 생성, 수정, 삭제 로그 기록
- 참여자 활동 로그 (선택적)
- 감사 추적 (Audit Trail) 구현

### 한계 및 제약사항

#### CloudKit 한도
- 공유당 최대 참여자: 100명
- 사용자당 최대 공유: 1,000개
- 일일 API 호출 한도: 400 requests/second
- 데이터 전송 한도: 250MB/request

#### 오프라인 처리
- 오프라인 시 공유 생성/수락 불가
- 변경사항은 로컬에 저장 후 온라인 시 동기화
- 충돌 해결 정책 필요

#### 플랫폼 의존성
- iCloud 계정 필수
- iOS 15+ 필요 (CKShare API)
- macOS/iPadOS 간 호환성 보장

---

## 구현 우선순위

### 🔴 High Priority (MVP)
1. 공유 생성 및 링크 생성
2. 공유 수락
3. 읽기 전용 권한 공유
4. 기본 동기화

### 🟡 Medium Priority
1. 편집 가능 권한 공유
2. 참여자 관리 (권한 변경, 제거)
3. 공유 중지
4. 충돌 해결

### 🟢 Low Priority
1. 푸시 알림
2. 고급 권한 관리
3. 공유 분석 및 통계
4. 공유 템플릿

---

## 향후 확장 가능성

### 1. 협업 기능
- 실시간 공동 편집
- 변경사항 히스토리
- 댓글 및 피드백 기능

### 2. 고급 권한
- 곡별 권한 설정
- 시간 제한 공유
- 조건부 공유 (위치 기반 등)

### 3. 소셜 기능
- 공개 세트리스트 디렉토리
- 인기 세트리스트 탐색
- 팔로우 및 구독

---

## 참고 자료

### Apple 문서
- [CloudKit Sharing](https://developer.apple.com/documentation/cloudkit/shared_records)
- [CKShare](https://developer.apple.com/documentation/cloudkit/ckshare)
- [NSPersistentCloudKitContainer](https://developer.apple.com/documentation/coredata/nspersistentcloudkitcontainer)

### 베스트 프랙티스
- [WWDC: CloudKit Best Practices](https://developer.apple.com/videos/play/wwdc2021/10086/)
- [Sharing Data with CloudKit](https://developer.apple.com/documentation/cloudkit/shared_records/sharing_cloudkit_data_with_other_icloud_users)

---

**작성일**: 2024-11-29
**버전**: 1.0
**작성자**: Claude (with User Requirements)
