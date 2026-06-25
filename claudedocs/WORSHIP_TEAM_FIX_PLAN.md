# 찬양팀 결함 수정 — 개발 계획

> 작성일: 2026-06-25 · 기반: `WORSHIP_TEAM_ANALYSIS.md`
> 원칙: 단계마다 빌드·기동 검증 + 커밋. 기존 유저 영향 0 유지(미배포). 런타임(2계정/iCloud)은 사용자 Dev 점검.

---

## 작업 묶음 (Phase)

| Phase | 목표 | 항목 | 검증 |
|-------|------|------|------|
| **F1** | 멀티유저 기반 + 정합성 | C1 사용자식별, C2 멤버십 자동생성, C3 삭제 전파 | 빌드+단일기기 / 2계정은 사용자 |
| **F2** | 보안 + 실시간 | I1·I2 권한-CKShare 매핑, I4 푸시 구독 | 빌드 / 2계정·푸시는 사용자 |
| **F3** | 출시 마감 | G2 다국어, G3 iPad, G1 수정요청 적용, G6 알림 | 빌드+UI |

> 이번 세션: **F1 먼저** (가장 근본·시급). F2/F3는 F1 검증 후.

---

## F1-C1. 사용자 식별을 CKUserRecordID로 전환

**방법**
- `TeamCurrentUser`를 확장: 앱 진입 시 `CKContainer.userRecordID()`(async, iOS15+)를 1회 fetch → `recordName`을 캐시(UserDefaults).
- 동기 접근부(`TeamCurrentUser.id`)는 캐시된 값 반환. 캐시 없으면(첫 실행/오프라인) 기존 로컬 UUID 폴백 유지.
- 앱 시작 시 `bootstrapCloudID()` async 호출 → 캐시 갱신. iCloud 미로그인 시 폴백 유지(에러 무시).

**영향 범위**: `TeamCurrentUser.id`를 쓰는 모든 곳(팀 생성자, 멤버십 userID, authorUserID, lastEditedByUserID) — 값만 바뀌고 로직 동일.

**마이그레이션**: Dev 단계라 기존 팀 데이터 없음 + Production 미배포 → 마이그레이션 불필요. (만약 기존 로컬 데이터 있으면 1회 재생성)

**검증**: 빌드. 단일 기기에서 팀 생성 → 멤버십 userID가 CKUserRecordID 형태인지 로그 확인(사용자).

**리스크**: `userRecordID()`는 iCloud 로그인 필요. 미로그인 시 폴백으로 앱은 동작하되 멀티유저 불가(정상).

---

## F1-C2. 공유 수락 시 본인 멤버십 자동 생성

**방법**
- `acceptShare(metadata:)`에서 수락 성공 후:
  1. `metadata.share.currentUserParticipant?.userIdentity.userRecordID?.recordName`으로 본인 ID 획득
  2. 해당 팀에 본인 `TeamMembership`이 이미 있으면(팀장이 미리 추가) 그대로, 없으면 `role: .member, status: .active`로 생성
  3. 생성한 멤버십을 sharedDB에 push(쓰기 권한 있는 참가자만)
- `pullAllTeams` 후 본인 멤버십이 로컬에 존재하도록 보장.

**영향 범위**: `TeamSyncService+Sharing.acceptShare`만.

**검증**: 빌드. 2계정 수락 테스트는 사용자(C1 적용 후).

**의존성**: C1 선행(본인 userRecordID 필요).

---

## F1-C3. 삭제를 CloudKit에 전파

**방법 (2-way)**
- **업로드 측**: `TeamContentService`의 삭제(곡/콘티/폴더)를 "로컬 삭제 + CloudKit 삭제"로. 
  - `TeamSyncService.deleteRecords(ids:database:zoneID:)` 추가 → `modifyRecords(saving: [], deleting: [recordIDs])`.
  - 삭제 시 해당 recordID를 모아 호출. 콘티 삭제 시 하위 item도 함께.
- **다운로드 측**: `pull()`의 `changes.deletions` 수신 시 로컬에서 해당 id 삭제(현재 로깅만 → 실제 삭제로). recordName(=id)으로 로컬 모델 찾아 `context.delete`.

**영향 범위**: `TeamSyncService`(삭제 메서드 + pull deletions 처리), `TeamContentService`(삭제 흐름), `TeamContentBrowserView`(삭제 후 동기화).

**검증**: 빌드. **단일 기기에서도 검증 가능** — 곡 삭제 후 CloudKit Console에서 레코드 사라지는지(사용자), 재동기화 시 안 되살아나는지.

**의존성**: 없음(C1 무관). 단일 사용자에서도 영향 있는 버그라 우선순위 높음.

---

## F2 (다음) — 보안 + 실시간

### I1·I2. 권한-CKShare 매핑
- 초대(`ensureShare`) 시 역할 기반 권한: 팀장/부팀장 → readWrite, 팀원 → readOnly.
- `TeamShareSheet`의 `availablePermissions`를 역할에 맞게 제한.
- 신뢰 경계 명문화: 팀원(readOnly)은 shared DB 쓰기 불가 → 앱 RBAC와 CloudKit 권한 일치.

### I4. 푸시 구독 (P2d, 실시간 R2)
- `CKDatabaseSubscription`(private + shared) 등록, `NotificationInfo.shouldSendContentAvailable = true`(silent).
- `MusiconApp`에 remote notification 핸들러 → 수신 시 `pullAllTeams` 트리거.
- AppDelegate 어댑터(`UIApplicationDelegateAdaptor`) 필요(SwiftUI 앱).

---

## F3 (마감) — 출시 준비
- G2 다국어: 팀 화면 한국어 → `LocalizedString` 키(기존 체계 확장, 12개 언어).
- G3 iPad: 팀 화면 iPad 레이아웃 점검.
- G1 수정요청: 승인 시 제안 diff 자동 적용.
- G6 변경 알림: 활동 발생 시 로컬 알림(푸시 인프라 재사용).

---

## 검증·배포 게이트

```
F1 빌드/단일기기 검증 (나)
  → 사용자: iCloud 로그인 + 곡 삭제 전파 확인(C3, 단일 기기 가능)
  → 사용자: 2계정 — 초대/수락/멤버십/권한 확인(C1·C2)
F2 빌드 검증 (나)
  → 사용자: 2계정 실시간 푸시 확인
모두 검증 후 → CloudKit Production 배포(추가 전용) → App Store
```

⚠️ Production 배포·App Store 출시는 **사용자 수동**. F1~F2 + 2계정 검증 전엔 배포해도 멀티유저 미작동.
