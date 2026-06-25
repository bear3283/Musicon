# 찬양팀 탭 분석 — 문제점·리스크·향후 과제

> 분석일: 2026-06-25 · 대상: `feat/worship-team-p1` 브랜치 (팀 코드 ~4,400줄)
> 범위: P1~P5 + P2a/b/c 구현 완료, 빌드·기동 검증. CloudKit 런타임 미검증.

---

## 종합 평가

UI·데이터 모델·동기화 코드의 **골격은 완성**됐고 개인 곡/콘티와 동일한 UX까지 맞췄다.
그러나 **멀티유저로 실제 작동하려면 막는 구조적 결함 3가지**가 남아 있다.
현재는 "같은 Apple ID의 여러 기기 동기화"까지는 동작 가능하나, **서로 다른 사용자 간 협업은 아직 실질적으로 작동하지 않는다.**

---

## 🔴 Critical — 멀티유저 실질 작동을 막는 결함

### C1. 사용자 식별이 로컬 UUID (P4 미완성) — 최우선
- `TeamCurrentUser.id`가 기기별 로컬 UUID(`UserDefaults`). 기기/사용자마다 다름.
- 파급:
  - **권한 체크 실패**: `myMembership(in:)`이 `userID == TeamCurrentUser.id`로 찾는데, 다른 기기에서 받은 멤버십의 userID와 안 맞음 → 모든 권한 액션 차단(편집·관리 불가).
  - **변경 작성자 무의미**: `authorUserID`/`lastEditedByUserID`가 기기 로컬 값 → "누가 바꿨는지"가 기기마다 다르게 보임.
  - **본인 멤버십 인식 불가**: 공유받은 팀에서 자기 역할을 못 찾음.
- **해결**: `CKContainer.userRecordID()`(CKUserRecordID) 기반으로 전환(P4). 이게 안 되면 P2c 멀티유저 전체가 의미 없음.

### C2. 공유 수락 시 멤버십 자동 생성 없음
- `acceptShare()`는 `container.accept()` + `pullAllTeams()`만 수행(TeamSyncService+Sharing.swift:67).
- 초대받은 사람이 **팀원 목록에 자동 등록되지 않음**. 팀장이 미리 만든 멤버십이 있어야 하는데, 팀장은 그 사람의 실제 ID(C1 미해결)를 모름.
- 결과: 수락해도 "권한 없는 유령 상태" — 콘텐츠는 보이지만 자기 역할/권한이 없음.
- **해결**: 수락 시 `CKShare.currentUserParticipant`의 userRecordID로 본인 TeamMembership을 생성·업로드. C1 선행 필요.

### C3. 삭제가 CloudKit에 전파되지 않음 (데이터 정합성 버그)
- `push()`가 항상 `deleting: []`로 호출(TeamSyncService.swift:157). 로컬에서 곡/콘티/폴더를 삭제해도 **CloudKit 존에는 레코드가 남음.**
- 다음 `pull()` 시 삭제했던 레코드를 **다시 내려받아 되살아남.** 충돌 가드(`updatedAt` 비교)는 삭제엔 무력.
- `deleteZone()`(팀 전체 삭제)만 전파됨. 개별 레코드 삭제 전파는 없음.
- **해결**: 삭제 시 tombstone 추적 → `push`의 `deleting:`에 삭제 recordID 전달, 또는 `recordZoneChanges`의 `deletions` 수신 시 로컬 삭제 반영(현재는 로깅만 함, TeamSyncService.swift:184).

---

## 🟡 Important — 보안·정합성·검증

### I1. 권한이 클라이언트 측 검증만 (서버 강제 없음)
- `TeamPermission`/`TeamRole` 검사는 전부 앱 로직. CloudKit은 레코드 단위 권한만 강제.
- CKShare의 readWrite 참가자는 shared DB에 직접 쓸 수 있어, **앱 RBAC를 우회**한 조작 가능(예: 팀원이 직접 레코드 수정).
- 완화: 민감 작업(역할 변경, 삭제)은 소유자만 쓸 수 있는 별도 존/레코드로 분리하거나, 서버 측 검증(CloudKit Functions 부재 → 신뢰 경계 명확히). 최소한 "팀원은 readOnly로 공유"해 쓰기 차단.

### I2. CKShare 권한과 앱 9단계 권한 불일치
- CKShare는 read/readWrite 2단계뿐. 앱은 `TeamPermission` 9비트.
- 현재 `TeamShareSheet`는 `[.allowReadWrite, .allowReadOnly, .allowPrivate]` 모두 허용 → 초대 시 권한과 앱 역할이 따로 놂.
- **해결**: 초대 시 역할에 따라 CKShare 권한 매핑(팀장/부팀장=readWrite, 팀원=readOnly) + 앱 RBAC 병행.

### I3. CKShare P2c 런타임 미검증
- 2개 Apple ID 테스트 안 됨. 존 공유 생성, 수락, shared DB 증분 동기화가 첫 실행에서 조정 필요할 수 있음.
- CloudKit 공유는 함정이 많음(루트 레코드, 존 소유권, 참가자 권한).

### I4. 실시간 동기화 부재 (R2 부분 미충족)
- 구독(`CKDatabaseSubscription`)·푸시 핸들러 전무. 탭 진입(`.task`)·수동 새로고침으로만 동기화.
- "수정될 때마다 즉시 반영"은 **앱을 다시 열거나 새로고침해야** 보임. P2d(silent push) 필요.
- APNs Capability·remote-notification 백그라운드 모드는 이미 설정돼 있어 인프라는 준비됨.

### I5. 충돌 해결이 last-writer-wins
- 동시 편집 시 나중 저장이 먼저를 덮어씀(데이터 손실 가능). 콘티 순서 등 구조적 충돌엔 부적합.

---

## 🟢 개선 — UX·완성도

| # | 항목 | 현재 | 개선 |
|---|------|------|------|
| G1 | 수정요청 승인 | 승인 기록만, 실제 콘텐츠 변경은 수동 | 승인 시 제안 diff 자동 적용 |
| G2 | 다국어 | 한국어 하드코딩 | LocalizedString 키 전환(기존 ~650키 체계) |
| G3 | iPad 레이아웃 | 미검증(사이드바 탭만 추가) | 팀 화면 iPad 패리티 점검 |
| G4 | 곡 구조 편집 | 팀에선 정보(키/템포)만 수정 | 곡 구조·악보 핀 편집 |
| G5 | in-memory 누적 | 곡 볼 때마다 변환본 생성(같은 id 정리하나 종류별 누적) | 화면 이탈 시 정리 또는 LRU |
| G6 | 활동 피드 푸시 | 피드 화면만, 알림 없음 | 변경 시 로컬/푸시 알림(R9 완성) |
| G7 | 빈 콘티 readOnly | 빈 팀 콘티에서 "곡 추가" 버튼 노출 가능 | readOnly 가드 |

---

## 향후 개발 우선순위 (권장 순서)

1. **C1 — CKUserRecordID 전환** (멀티유저의 전제. 다른 모든 것의 선행)
2. **C2 — 공유 수락 시 멤버십 자동 생성**
3. **C3 — 삭제 전파 수정** (데이터 정합성)
4. **I3 — 2계정 Dev 검증** (C1~C3 적용 후 실제 동작 확인)
5. **I1·I2 — 권한-CKShare 매핑 + 신뢰 경계 정리** (보안)
6. **I4 — P2d 푸시 구독** (실시간 반영, R2 완성)
7. **G2·G3 — 다국어 + iPad** (출시 전 마감)

> ⚠️ **배포 게이트**: 위 1~5가 검증되기 전에는 CloudKit Production 스키마를 배포하더라도 멀티유저가 작동하지 않는다. 스키마 배포(추가 전용)는 기존 유저에 무해하나, 팀 기능 자체의 실사용은 C1~C3 + I3 완료가 전제.

---

## 안전성 재확인 (기존 유저 영향)

- 팀 데이터는 별도 저장소(B) + 별도 커스텀 존 → 개인 데이터·기존 공유 무영향(유지).
- 외부 공유는 기존 Public DB 경로 재사용(스키마 변경 없음).
- 현재까지 모든 작업은 코드 추가·미배포·미출시 → **운영 중 유저 영향 0** (변동 없음).
