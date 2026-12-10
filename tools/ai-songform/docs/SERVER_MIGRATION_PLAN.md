# 콘티곰 2단계 — 서버 저장소 이전 계획

> 2026-12-10 대화 기준. "결정"은 확정, "제안"은 착수 전 사용자 확인 필요.
> 전체 순서는 `ROADMAP.md` (1단계 AI 송폼 분석 이후 진행).
> §2는 실제 저장소 코드를 읽고 확인한 현재 구조다 (iOS `bear3283/Musicon` 2026-09-13 커밋 1896541 → **2026-12-10 2.9.0 작업 기준으로 갱신**,
> Android `bear3283/-` v2.2.0 2026-08-08 커밋 d7a9b42 기준). 작업 전 최신 코드로 다시 확인할 것.

## 1. 목표와 범위

- **목표(결정)**: iOS(CloudKit)·Android(로컬 Room)에 흩어진 데이터를 Firebase로 옮겨
  **같은 계정·같은 찬양팀 데이터를 두 플랫폼에서 공유**한다.
- **서버(결정)**: Firebase — Auth, Firestore(정본 + 오프라인 캐시), Storage(악보·필기), Cloud Functions.
  1단계에서 만든 Firebase 프로젝트를 그대로 확장한다.
- Android 쪽 `claudedocs/SHARING_STRATEGY.md`(2026-06)에서 "공통 백엔드는 보류"로 했던 결정을 **이번에 뒤집는 것**이다.

## 2. 현재 구조 (코드 확인 결과)

### iOS (SwiftUI + SwiftData, iOS 17+)
- **저장소 A — 개인 데이터**: `MusiconApp.sharedModelContainer`, SwiftData + CloudKit 자동 동기화(`.automatic`, Private DB).
  모델: `Song, SongSection, Setlist, SetlistItem, SetlistItemSection, CustomSectionType, SectionDefault,
  SectionTemplate, TemplateSectionItem, ShareMetadata, Tag, Folder, SavedChord`
- **저장소 B — 찬양팀**: 로컬 SwiftData + **직접 구현한 CloudKit 동기화** (`Services/Team/TeamSyncService`).
  팀마다 Private DB의 `team-<UUID>` 존 → CKShare로 팀원에게 공유, silent push로 실시간 반영(`TeamPushDelegate`).
  모델: `WorshipTeam, TeamMembership, TeamFolder, TeamSong, TeamSetlist, TeamSetlistItem, TeamChangeLogEntry, TeamEditRequest`
  - 역할 `TeamRole`: **leader(찬양팀장) / coLeader(부팀장) / member(팀원)**, 상태 `MemberStatus`: invited / active / removed
  - 팀원 수정 요청(`TeamEditRequest`) + 받은 요청함, 활동 피드(`TeamChangeLogEntry`)
    - **2.9.0부터 메시지형**: 요청은 내용을 자동으로 바꾸지 않는다. 팀장이 대상으로 이동해 직접 수정 → '반영 완료/반려' 상태만 기록. 요청자는 '내 요청'에서 상태 확인.
  - 권한: 팀원(member)은 보기·수정 요청·댓글만. **초대는 CKShare 소유자(팀을 만든 사람)만 가능** — Firestore 이전 시 이 제약은 사라지므로 초대 권한 정책을 새로 정해야 함(결정 필요).
  - iPad 주의: NavigationSplitView 안에서 push된 팀 화면은 앱 루트(개인 저장소) 환경을 받으므로 목적지마다 `.teamStore()` 필요.
  - 팀 콘티 편집(제목·날짜·메모·곡 추가/삭제/순서) 2.9.0 추가.
  - `TeamSong.originPersonalSongID`: 개인 곡을 팀으로 복사한 출처, 섹션은 `sectionsJSON` 문자열
- **링크 공유**: CloudKit **Public DB**에 JSON 저장 → `musicon://share/...` 링크로 곡·콘티 가져오기
- **곡 데이터 특징**
  - 악보 이미지 `sheetMusicImages: [Data]` — `@Attribute(.externalStorage)`, JPEG 0.8, **곡당 최대 10장**
  - PencilKit 필기 `annotationDataPerImage: [Data]` (이미지와 1:1) + `annotationCanvasSizesJSON`
  - 악보 위 핀 `sectionPinsJSON`, `chordPinsJSON`
  - **콘티 항목(`SetlistItem`)은 곡의 독립 복사본**: 제목·키·템포·섹션·악보 이미지·필기를 따로 가짐 (`originalSong` 참조)
- **주의(코드 주석)**: 스키마에서 모델 삭제·이름 변경·`@Attribute` 변경 시 전체 데이터 손실 (v1.4 사고).
  안전한 변경은 "새 모델 추가 / 기존 모델에 새 옵셔널 속성 추가"뿐.

- **외부 패키지 없음**(SPM 의존성 0개) → Firebase SDK가 첫 외부 의존성이 된다(빌드 설정·앱 용량 고려).
- **섹션 코드 차이**: iOS에는 `T`(Tag) 블록이 추가로 있다. 안드로이드에는 없어서 `.musicon` 교환 시 `CUSTOM`+이름으로 변환한다.
- **`.musicon` 내보내기·가져오기(2.9.0)**: 안드로이드 형식과 1:1. 규칙 — nil은 명시적 `null`, UUID는 소문자(안드로이드 이미지 경로 매칭), 날짜는 epoch ms, 이미지 JPEG.
  태그·폴더·핀·필기는 교환 대상 아님.

### Android (Kotlin + Jetpack Compose)
- **Room DB v5** (`data/local/MusiconDatabase.kt`, `Migrations.kt`, 마이그레이션 테스트 있음)
- 엔티티: songs, song_sections, sheet_music_images(이미지 BLOB, songId·order), setlists, setlist_items,
  setlist_item_sections, tags(+cross ref), folders, section_templates, custom_section_types
- **찬양팀 기능 없음.** 공유는 ZIP 내보내기/가져오기(`MusiconExporter`/`MusiconImporter`, songs.json·setlists.json·metadata.json + 이미지)
- 필기(PencilKit)·섹션 핀·코드 핀 **없음** (iOS 전용 기능)

### 공통점 (이전에 유리)
- 섹션 코드가 거의 같다: `V, C, P, B, I, O, Inst, Custom` (iOS만 `T`(Tag) 추가 — 서버 스키마에는 `T` 포함, 안드로이드에 Tag 블록 추가 필요) + `customLabel`(절 번호 등) + `customName`(사용자 블록 이름)
- 곡 필드가 같다: title, tempo, key, timeSignature, notes, youtubeLink, folder, isFavorite, createdAt/updatedAt
- ID가 둘 다 UUID 문자열 → **Firestore 문서 ID로 그대로 사용 가능** (멱등 이전에 유리)
- 반복(`C ×2`)은 저장 필드가 아니라 **같은 섹션이 연속으로 여러 개** 저장된 것을 화면에서 묶어 표시(`SectionGrouping`)

## 3. 아직 사용자에게 확인할 것 (결정 필요)

- [ ] 개인 라이브러리와 팀을 지금처럼 **분리 유지**할지 (아래 §5는 분리 유지 제안)
- [ ] PencilKit 필기: Android에서 볼 수 없는 iOS 전용 데이터 → ① iOS끼리만 동기화(Android는 숨김)
      ② 필기를 PNG로도 렌더링해 같이 올려 Android에서 "보기만" — 어느 쪽?
- [ ] 콘티 항목이 악보 이미지를 복사해 들고 있는 구조 → 서버에서는 **같은 이미지를 해시로 한 번만 저장**하고 참조 (제안)
- [ ] 기존 CloudKit Public DB 링크 공유(`musicon://share`)를 언제 Firestore 기반 링크로 바꿀지
- [ ] Android 무료 사용자 저장 용량 한도 (예: 곡 300개 / 악보 1GB)
- [ ] 팀 데이터 이전 책임: 팀장 기기에서 팀 전체를 한 번 올리고, 팀원은 로그인 후 팀에 다시 연결 (제안)

## 4. 인증 (결정)

- 1단계의 **익명 계정을 Apple/Google 계정에 link** → uid 유지, AI 사용 기록·코인 이어짐.
- iOS에서 Google 로그인 제공 시 **Sign in with Apple 필수**. 계정 삭제 기능 필수(App Store 규정).
- 기존 iOS 팀의 `TeamCurrentUser.id`(CloudKit 사용자 기반)와 Firebase uid를 매핑하는 표를 이전 시 저장.

## 5. Firestore 구조 (제안 — 현재 모델을 그대로 옮기는 방향)

```
users/{uid}
  displayName, plan, coins, legacy{iosUserID?, androidDeviceID?}
  migration{status, source: ios|android, version, counts{}, startedAt, finishedAt}

users/{uid}/songs/{songId}            ← 저장소 A의 Song (개인 라이브러리)
  title, tempo, key, timeSignature, notes, youtubeLink, folderId, tagIds[], isFavorite
  sections[] {id, type: V|C|P|B|I|O|Inst|Custom, order, customLabel, customName,
              startSec?, endSec?, dynamics?, dynamicsNote?, sessionNotes?, source: user|ai}  ← 1단계 필드
  arrangementSummary?
  sheets[] {imageHash, order, annotationPath?, annotationPngPath?, canvasSize?}
  sectionPins?, chordPins?            (JSON 문자열 그대로 또는 구조화 — iOS 전용)
  createdAt, updatedAt, deleted
users/{uid}/setlists/{setlistId}      title, performanceDate, notes, tagIds[], folderId, isFavorite
users/{uid}/setlists/{id}/items/{itemId}
  order, originalSongId, title, key, tempo, timeSignature, notes, youtubeLink,
  sections[], sheets[], sectionPins?, chordPins?          ← 콘티 항목 = 독립 복사본 유지
users/{uid}/folders, tags, customSectionTypes, sectionDefaults, sectionTemplates, savedChords

teams/{teamId}                        ← 저장소 B의 WorshipTeam
  name, iconName, colorHex, ownerUid, plan, inviteCode
teams/{teamId}/members/{uid}          role: leader|coLeader|member, status: invited|active|removed, displayName, joinedAt
teams/{teamId}/folders/{id}
teams/{teamId}/songs/{id}             (users/../songs와 같은 필드) + originPersonalSongId, lastEditedBy
teams/{teamId}/setlists/{id} (+ items)
teams/{teamId}/editRequests/{id}      TeamEditRequest
teams/{teamId}/activity/{id}          TeamChangeLogEntry
```

- 문서 ID = 기존 UUID 문자열 그대로 (멱등 이전, 중복 방지).
- 삭제는 `deleted: true` 소프트 삭제 → 30일 후 정리 (오프라인 기기 동기화 시 되살아남 방지).
- 1단계에서 추가한 송폼 필드(`startSec` 등)는 처음부터 이 구조에 포함.

## 6. 보안 규칙 (제안)

- `users/{uid}/**`: 본인만 읽기·쓰기. `plan`, `coins`는 Functions만 수정.
- `teams/{teamId}/**` 읽기: active 멤버. 쓰기 권한은 **현재 iOS 정책을 그대로 옮긴다**:
  leader/coLeader = 곡·콘티 직접 수정, member = 수정 요청(`editRequests`) 생성 (착수 전 현재 정책 코드로 재확인).
- members 문서: leader만 역할 변경·제거, 본인은 탈퇴만.
- Firebase Emulator로 규칙 단위 테스트 후 배포.

## 7. 악보·필기 파일 (Storage)

- 이미지: `images/{imageHash}.jpg` (내용 해시 기반 → 곡과 콘티 항목이 같은 이미지를 공유, 중복 저장 없음)
  접근 권한은 그 이미지를 참조하는 사용자/팀 기준 — 규칙이 복잡하면 `users/{uid}/images/…`, `teams/{teamId}/images/…`로 소유자별 분리 (결정 필요).
- 업로드 전 기기에서 리사이즈(긴 변 2,000px) — 이미 JPEG 0.8로 저장 중이므로 재압축은 최소화.
- PencilKit 필기: `annotations/{…}.pkdrawing` (+ §3 결정에 따라 `.png` 렌더본).
- 앱은 다운로드 파일을 로컬 캐시 → 예배 현장 오프라인 대응. 저작권상 팀 밖 공개 링크 금지.

## 8. 동기화·충돌 (제안)

- Firestore 오프라인 지속성 + 리스너. 문서 단위 마지막 저장 우선 + `updatedAt/updatedBy`.
- iOS 팀 기능의 silent push 실시간 반영은 Firestore 리스너로 대체 (CloudKit 구독 코드 제거 가능).
- 앱 구조: 화면은 그대로 두고 **저장소 계층만 교체**.
  - iOS: SwiftData를 로컬 캐시로 유지할지, Firestore 캐시만 쓸지 결정 필요.
    현실적 제안 — 화면이 SwiftData `@Query`에 깊게 묶여 있으므로 **SwiftData 유지 + Firestore와 양방향 동기화 계층 추가**
    (기존 `TeamSyncService`가 CloudKit↔SwiftData를 하던 역할을 Firestore↔SwiftData로 바꾸는 형태). 개인 저장소는 CloudKit 자동 동기화 끄기.
  - Android: Repository 패턴이 이미 있으므로 Room 유지 + Firestore 동기화 Repository 추가.

## 9. 이전 절차

1. **준비 버전 배포**: 로그인·새 스키마 포함, 이전은 아직 안 함.
2. **스키마 확장** (iOS 주의사항 준수): 새 옵셔널 속성만 추가 (`remoteSyncedAt`, 송폼 시간·다이나믹스 등).
   Android는 Room v5 → v6 마이그레이션 + `MigrationTest` 추가.
3. **이전 실행** (로그인 직후, 진행률 표시, 백그라운드 이어받기):
   - iOS 개인: 저장소 A 전체 → `users/{uid}/…`
   - iOS 팀: **팀장(leader) 기기**에서 저장소 B의 팀 데이터 → `teams/{teamId}/…`, 팀원은 로그인하면 자동 연결
     (CloudKit 사용자 ID ↔ uid 매핑으로 멤버십 이어주기, 매핑 안 되는 팀원은 초대 코드로 재가입)
   - Android: Room 전체 → `users/{uid}/…` (기존 ZIP 내보내기 코드의 직렬화 로직 재사용 가능)
   - 이미지·필기: 해시 계산 → 없는 것만 업로드 (Wi-Fi 권장)
   - 배치 쓰기 500개 단위, UUID 문서 ID로 재실행해도 중복 없음
4. **검증**: 기기 개수 vs 서버 개수(곡·콘티·항목·이미지) 비교, 불일치 항목 재시도.
5. **전환**: 검증 통과 후 Firestore 동기화로 전환. iOS CloudKit 자동 동기화·팀 CloudKit 동기화 중지.
6. **원본 보존(결정)**: CloudKit·Room 데이터는 삭제하지 않고 2~3개 버전 동안 유지, 설정에 "이전 다시 시도".
7. **정리**: 이전 완료율이 충분히 오른 뒤 CloudKit 팀 동기화·Public DB 공유 코드 제거.

## 10. 테스트 계획

- 데이터 규모별 계정: 곡 0 / 20 / 300 + 악보 500장 + 필기 있는 곡 + 콘티 항목 복사본이 많은 계정
- iOS 팀: 팀장·부팀장·팀원 3기기로 이전 → 역할·수정 요청·활동 피드 유지 확인
- 이전 중 앱 종료·네트워크 끊김·저장 공간 부족 → 재실행 시 정상 완료·중복 없음
- iOS + Android 같은 계정 동시 편집 → 실시간 반영
- 보안 규칙: 비멤버 거부, member의 직접 수정 거부, plan/coins 클라이언트 수정 거부
- 배포: TestFlight / Play 내부 테스트 → 실사용 팀 소수 → 단계적 출시

## 11. 작업 순서 (Claude Code용)

1. §3 결정 사항을 사용자와 정리
2. 공통 데이터 계약 문서(JSON 스키마) 작성 — iOS·Android·Functions가 같은 정의 사용. **현재 `.musicon` JSON(양 플랫폼 호환 확인됨)에서 출발**
3. Auth: Apple/Google 로그인 + 익명 계정 link + 계정 삭제
4. Firestore 스키마·보안 규칙 + 에뮬레이터 테스트
5. Android: Room v6 마이그레이션 + Firestore 동기화 Repository
6. iOS: 새 옵셔널 속성 추가 + Firestore↔SwiftData 동기화 계층 (개인 → 팀 순서)
7. Storage 이미지·필기 업로드·캐시 (해시 중복 제거)
8. 이전 로직(멱등·진행률·검증·재시도), 팀장 기기 팀 이전
9. Android에 찬양팀 기능 추가 (iOS 팀 화면 기준)
10. 테스트 계획 수행 → 단계적 출시 → CloudKit 코드 정리
