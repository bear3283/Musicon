# 찬양팀 F1+F2 검증 가이드

> 대상: C1(사용자식별)·C2(멤버십)·C3(삭제전파)·I1/I2(권한)·I4(푸시)
> 환경: CloudKit **Development**. 실기기 권장(시뮬레이터는 iCloud 로그인 까다롭고 푸시 미지원).

---

## 0. 사전 준비

1. **Xcode로 실기기에 Dev 빌드 설치** (본인 iPhone). iCloud 로그인 상태 확인.
2. **깨끗한 시작 권장**: 기존에 Dev에서 만든 팀(로컬 UUID 시절)이 있으면 혼동되니, 앱 삭제 후 재설치하거나 그 팀을 삭제. (C1 마이그레이션이 자동 처리하지만, 깨끗하면 확인이 쉬움)
3. **CloudKit Console** 열어두기: https://icloud.developer.apple.com/dashboard → `iCloud.com.bear3745.Musicon.v2` → **Development**
4. **Xcode 콘솔** 열어두기: `[TeamSync]` `[TeamUser]` `[TeamPush]` 로그 확인용

---

## 1단계 — 단일 기기 (가장 쉬움, C1·C3 + 스키마 채우기)

> 이 단계만으로 C1·C3 검증 + **배포용 스키마 8종 생성**까지 됩니다.

### 1-1. 팀 생성 → C1 확인
- 앱 → 찬양팀 탭 → 팀 생성
- **Xcode 콘솔**: `[TeamUser] cloud user ID: _xxxx` 로그 확인 (CloudKit 사용자 ID 확보)
- **CloudKit Console** → Records → Zone `team-<UUID>` → `WorshipTeam` 레코드
  - ✅ **확인**: `ownerUserID`가 `_` 로 시작하는 CloudKit ID 형태인지 (로컬 UUID 아님)
  - `TeamMembership` 레코드의 `userID`도 동일 형태

### 1-2. 곡/콘티/폴더 추가 → 스키마 8종 생성
- 팀 자료실 → 내 곡 추가 → 내 콘티 추가 → 폴더 만들기
- 팀 곡 열어 → … → 곡 수정(키/템포 변경) → 활동 피드에 변경 기록 확인
- **CloudKit Console**: `TeamSong`, `TeamSetlist`, `TeamSetlistItem`, `TeamFolder`, `TeamChangeLog` 레코드 타입이 생겼는지
  - ✅ 이제 배포 화면에 Record Types가 **7~8종** 뜸 (이전 2종에서 보강)

### 1-3. 곡 삭제 → C3 확인 ⭐
- 팀 자료실에서 곡 하나 스와이프 삭제
- **Xcode 콘솔**: `[TeamSync] deleted N records from cloud` 로그
- **CloudKit Console**: 그 곡의 `TeamSong` 레코드가 **사라졌는지**
- 앱에서 당겨서 새로고침 → ✅ **삭제한 곡이 되살아나지 않는지** (C3 핵심)

---

## 2단계 — 2계정 (멀티유저, C2·I1/I2)

> 서로 다른 iCloud 계정 2대 필요(본인 + 가족/보조 계정, 또는 실기기 2대).
> 두 기기 모두 Dev 빌드 설치 + 각자 iCloud 로그인.

### 2-1. 초대 → 수락 → C2 확인 ⭐
- **기기 A**(팀장): 팀 상세 → "팀원 초대하기" → 메시지/링크로 **기기 B**에 전달
- **기기 B**(팀원): 링크 열기 → 수락
  - **콘솔(B)**: `[TeamSync] share accepted` + `[TeamSync] created my membership` 로그
  - ✅ **확인**: 기기 B 찬양팀 탭에 팀이 나타나는지
  - ✅ **확인**: 기기 B 팀원 관리에서 **본인이 팀원으로 보이는지** (유령 상태 아님)
- **기기 A**: 팀원 관리 → ✅ **기기 B 사용자가 팀원 목록에 보이는지** (실제 이름으로)

### 2-2. 권한 확인 → I1/I2
- **기기 B**(팀원, 기본 권한): 곡 열기 → ✅ 편집 버튼 대신 **"수정 요청"** 만 보이는지
- **기기 A**(팀장): 팀원 관리 → 기기 B를 **부팀장**으로 변경
- **기기 B**: 새로고침 → ✅ 이제 곡 **수정** 가능한지 (권한 반영)

### 2-3. 콘텐츠 공유 → 동기화
- **기기 A**: 팀에 곡 추가
- **기기 B**: 새로고침 → ✅ 그 곡이 나타나는지

---

## 3단계 — 실시간 푸시 (I4, 실기기 필수)

> 시뮬레이터는 푸시 미지원. **실기기 2대** 필요.

- 두 기기 모두 앱 실행 + 찬양팀 같은 팀 화면
- **기기 A**: 곡 정보 수정(키 변경)
- **기기 B**: 새로고침 **안 하고** 잠시 대기 → ✅ **자동으로 반영**되는지 (silent push → pullAllTeams)
  - **콘솔(B)**: `[TeamSync] pull: N changes applied` 가 푸시로 트리거되는지
- 안 되면: 백그라운드 갔다 복귀 시 반영되는지(폴백). 푸시는 지연/유실 가능하니 1~2분 여유.

---

## 검증 결과 정리표

| 항목 | 확인 내용 | 결과 |
|------|----------|------|
| C1 | ownerUserID가 CloudKit ID 형태 | ☐ |
| C3 | 삭제 후 안 되살아남 | ☐ |
| 스키마 | Record Types 7~8종 생성 | ☐ |
| C2 | 수락 시 팀원 자동 등록(양쪽 확인) | ☐ |
| I1/I2 | 팀원=수정요청만 / 부팀장 승격 후 편집 | ☐ |
| I4 | 실기기 2대 자동 반영 | ☐ |

---

## 문제 발생 시

- **로그를 캡처해 알려주세요**: `[TeamSync]`/`[TeamUser]`/`[TeamPush]` + 에러 메시지
- 흔한 원인:
  - "production schema" 에러 → Dev 환경인지 확인(아직 배포 전이라 Dev여야 함)
  - 수락 후 팀 안 보임 → 콘솔에서 `share accepted` 로그 + sharedDB 권한 확인
  - 푸시 안 옴 → 실기기인지, APNs 등록됐는지(`registerForRemoteNotifications`)
- 문제를 알려주시면 해당 사이클(C1~I4)로 돌아가 수정하겠습니다.

---

## 검증 통과 후

모두 ✅면 → CloudKit **Production 스키마 배포**(Dev→Production, 추가 전용) → App Store.
(배포·출시는 사용자 수동. 추가 전용이라 기존 유저 무해.)
