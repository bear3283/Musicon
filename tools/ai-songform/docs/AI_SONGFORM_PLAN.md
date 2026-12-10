# 콘티곰 AI 송폼 분석 — 설계 인계 문서

> 2026-12-10 Claude 대화에서 정리한 결정사항. Claude Code에서 구현을 이어갈 때 이 문서를 기준으로 삼는다.
> "결정"은 확정, "제안"은 아직 검토 중인 항목.

## 0. 현재 상태 (출발점, 코드 확인: iOS `bear3283/Musicon`, Android `bear3283/-`)

- 콘티곰(코드명 Musicon): 찬양팀용 콘티·악보·코드·송폼 관리 앱.
  iOS = SwiftUI + SwiftData(개인: CloudKit 자동 동기화 / 찬양팀: 자체 CloudKit 존 + CKShare),
  Android = Jetpack Compose + Room v5(로컬, 팀 기능 없음, ZIP 내보내기 공유) → 플랫폼 간 공유 불가.
  자세한 구조는 `SERVER_MIGRATION_PLAN.md` §2.
- 규모: 누적 다운로드 1,000 미만, MAU 20 미만.
- 곡 모델: `Song`(iOS) / `SongEntity`(Android) — title, tempo, key, timeSignature, notes, **youtubeLink 필드 이미 있음**.
- 송폼 모델: `SongSection` / `song_sections` — `type`(V C P B I O Inst Custom, **iOS만 T=Tag 추가**), `order`, `customLabel`(절 번호 등), `customName`(사용자 블록 이름).
  콘티 항목은 곡의 독립 복사본이라 `SetlistItemSection`에 섹션이 따로 있음. iOS 팀 곡은 `TeamSong.sectionsJSON`.
- 반복(`C ×2`)은 별도 필드가 아니라 **같은 섹션을 연속으로 여러 개 저장** → 화면에서 `SectionGrouping`이 묶어 표시.
- 화면: 곡 상단 카드에 키 · BPM · 박자 칩, 송폼 블록 칩 + 사용자 정의 블록(예: "목소리로", 색은 `CustomSectionType`).

## 1. 기능 목표

사용자가 곡에 유튜브 링크를 넣고 "영상으로 채우기"를 누르면, 그 영상 버전 그대로의 송폼(+키·BPM·박자 추정)이
송폼 입력 칸에 자동으로 제안된다. 사용자가 확인·수정 후 저장한다.

## 2. 아키텍처 (결정)

```
앱(iOS/Android) ──링크──▶ Firebase Cloud Function `analyzeSongform`
                              │ 1) 영상 ID 추출, 로그인·남은 횟수 확인
                              │ 2) 캐시 조회 (videoId + promptVersion + model)
                              │    └ 있으면 즉시 반환
                              │ 3) 없으면 Gemini API 호출 (YouTube URL 직접 입력)
                              │ 4) JSON 검증 → 캐시 저장 → 사용량 차감
                              ▼
앱: "AI 제안" 미리보기 → 수락 시 송폼 블록 채움 → 사용자 수정 → 콘티 저장
```

- **AI**: Gemini API에 공개 유튜브 URL을 그대로 입력 (다운로드·마이크 녹음 방식은 약관/UX 문제로 제외).
  - 모델: `gemini-3.5-flash` 기본, 비용 절감 시 `gemini-3.5-flash-lite` 비교.
  - `media_resolution = LOW` (송폼은 오디오 위주라 충분), `response_mime_type = application/json`, temperature 0.2.
  - 프롬프트: `songform_prompt.md` (라벨을 앱 블록과 동일하게 맞춤, 기타 구간은 `custom: true`).
- **서버**: Firebase 하나로 통합 — Auth(Apple/Google 로그인), Firestore(데이터·실시간 동기화·오프라인 캐시),
  Cloud Functions(AI 중계, API 키는 Secret Manager), Storage(악보 이미지). Blaze 요금제 + 예산 알림 필수.
  - iOS에서 Google 로그인 제공 시 Sign in with Apple 함께 제공(심사 규정).
  - **단계 구분(결정, `ROADMAP.md`)**: 이 문서(1단계)에서는 Functions + 송폼 캐시·제보·사용량 컬렉션 + **익명 인증**만 만든다.
    곡·콘티·악보 데이터는 기존 저장소(iOS CloudKit / Android 로컬)에 그대로 두고 AI 결과를 각 플랫폼 송폼 모델에 저장.
    Apple/Google 로그인과 데이터 이전은 2단계(`SERVER_MIGRATION_PLAN.md`) — 익명 계정을 link해 uid 유지.
- **결제**: RevenueCat으로 iOS/Android 구독 통합 (MTR $2,500까지 무료, 이후 1%). Firebase 연동으로 서버에서 권한 확인.
  Apple Small Business Program(15%) 가입.

## 3. 캐시 정책 (결정)

- 키: `videoId` + `promptVersion` + `model`. 같은 곡이라도 영상이 다르면 별도 분석.
- 캐시 적중이어도 **사용자 분석 횟수는 차감** (가치 기준 과금, 예측 가능성, 구독 동기 유지).
  - 예외(차감 안 함/환급): 분석 실패, 본인·같은 팀이 이미 분석한 영상 재요청.
  - 베타 기간에는 "이미 분석된 영상 무료" 프로모션 가능 — 정식 구독 시 정리.
- 프롬프트/모델이 바뀌면 promptVersion을 올리고 필요 시 재분석.
- 운영 지표: **캐시 적중률**을 반드시 기록 (수익성 핵심 지표).

## 4. 사용자 수정 → 공유 송폼 개선 (결정)

- 수정에는 두 종류가 있다: (a) AI 오류 수정, (b) 우리 팀 편곡. 섞으면 안 됨.
- 수정본은 기본적으로 **그 사용자/팀 콘티에만 저장**.
- 결과 화면에 "AI 분석이 맞았나요? 👍 / 👎(영상과 달라요)" → 👎 + 수정 = 오류 제보 후보.
- **채택**: 초기(사용자 적음)는 관리자(Bear) 수동 승인 → 규모가 커지면 "3명 이상 같은 방향 수정" 자동 채택.
- 채택되면 공유 기본값(캐시)을 수정본으로 교체, **AI 원본은 별도 보관**.
- **보상은 채택된 경우에만**: 1코인 지급(1코인 = 분석 1회), 첫 제보자 보너스, 푸시 알림, "송폼 기여자" 배지/표시.
  - 코인은 현금화 불가, 판매 시 반드시 인앱결제(앱스토어 규정).
- 축적된 (AI 결과 → 사람 정답) 쌍은 프롬프트 few-shot 예시로 재활용 → 정확도 향상.

## 5. 앱 UX (결정/제안)

- 송폼 카드에 "✨ 영상으로 채우기" 버튼.
- 결과는 바로 저장하지 않고 "AI 제안" 미리보기 → 수락 시 반영.
- 기존 송폼이 있으면 덮어쓰기 확인.
- 매핑 (실제 모델 기준):

  | AI JSON | iOS `SongSection` / Android `SongSectionEntity` |
  |---|---|
  | `label` "V1"~"V4" | `type = V`, `customLabel = "1"`~`"4"` |
  | `label` "C","P","B","I","O","Inst" | `type` 같은 코드, `customLabel = nil` |
  | `custom: true`, `label` "태그" | iOS: `type = T`(Tag 블록) / Android: `type = Custom`, `customName = "태그"` |
  | `custom: true`, `label` "목소리로" | `type = Custom`, `customName = "목소리로"` (`CustomSectionType`에 없으면 기본색으로 새로 만들지 사용자에게 묻기) |
  | `repeat: n` | **같은 섹션을 n개 연속 삽입** (기존 `SectionGrouping`이 `×n`으로 표시) — 시간·다이나믹스는 각 칸에 복사 |
  | 섹션 순서 | `order` 0부터 |
  | `key`, `bpm`, `time_signature` | `Song.key`, `Song.tempo`, `Song.timeSignature` (키는 자동 변경 안 함, 아래 참고) |
  | 분석한 링크 | `Song.youtubeLink`가 비어 있으면 채움 |

- **AI 결과 저장 위치 (1단계)**: 연습 정보(§5-1)를 담을 **새 옵셔널 속성 추가**가 필요.
  - iOS: `SongSection`·`SetlistItemSection`에 `startSec: Int?`, `endSec: Int?`, `dynamics: Int?`, `dynamicsNote: String?`,
    `sessionNotesJSON: String?`, `aiGenerated: Bool = false` / `Song`·`SetlistItem`에 `arrangementSummary: String?`.
    **기존 속성 변경·삭제 금지** (코드 주석의 v1.4 데이터 손실 경고). CloudKit 자동 동기화 스키마라
    개발 환경에서 스키마 초기화 후 **CloudKit Console에서 Production으로 배포**해야 함.
    팀 곡은 `TeamSong.sectionsJSON`의 JSON에 같은 키를 추가 (`TeamRecordConverter` 확인).
  - Android: Room v5 → v6 마이그레이션으로 `song_sections`·`setlist_item_sections`에 같은 컬럼 추가 + `MigrationTest` 보강.
- **키는 자동 변경하지 않음**: 영상 키 ≠ 악보 키이면 "영상은 G, 악보는 A" 알려주고 선택하게.
- "AI 추정 · 수정 가능" 안내, 남은 분석 횟수 표시, 드래그로 블록 순서·반복 수정.
- 한 영상에 여러 곡(메들리/예배 실황)이면 `songs[]` 중 선택.

## 5-1. 1차 버전에 함께 넣는 연습 정보 (결정, 2026-12-10)

송폼 분석과 **같은 Gemini 호출**에서 함께 받는다 (추가 호출 없음, 출력 토큰만 소폭 증가 → 1곡 약 55원).
프롬프트 `songform_prompt.md` v0.2에 반영됨.

| 필드 | 내용 | 앱 표시 제안 |
|---|---|---|
| `start_sec` / `end_sec` | 섹션 구간(초) | 블록 탭 → 유튜브 공식 플레이어 `seekTo` (구간 재생은 2단계) |
| `dynamics` (1~5) | 섹션 세기 | 블록 아래 막대/색 농도, 곡 전체 강약 그래프 |
| `dynamics_note` | "빌드업", "드럼 빠짐" 등 | 블록 길게 누르면 표시 |
| `session_notes` | 악기별 포인트 (keys/guitar/bass/drums/vocal) | 팀원이 자기 악기 필터로 보기 |
| `arrangement_summary` | 곡 전체 흐름 한 줄 | 송폼 카드 상단 |

- 모두 "AI 추정" 표시 + 사용자 수정 가능. 수정은 §4 수정 제보/채택 흐름과 동일하게 처리.
- 구간 재생(2단계 예정): 서버에는 시간 숫자만 저장, 소리 저장 없음. 공식 플레이어 필수(화면 노출, 백그라운드 재생 금지),
  ±1초 미세조정, 재생 속도(0.75x 등), 영상 삭제·비공개 시 안내.

## 6. Firestore 데이터 구조 (제안 초안)

> 1단계에서 만드는 것: `users`(익명 uid, 사용량·코인), `songformCache`, `songformCorrections`, `usageLogs`.
> `teams`·`songs`·`setlists`는 2단계 이전 때 생성 — 최종 구조는 `SERVER_MIGRATION_PLAN.md` §4가 기준.

```
users/{uid}                 plan, coins, monthlyUsage{yyyymm: count}, teamIds[]
teams/{teamId}              name, ownerUid, plan, memberUids[]
teams/{teamId}/songs/{id}   title, key, bpm, timeSignature, youtubeUrl, sheetPaths[],
                            arrangementSummary,
                            songForm[]: {label, custom, repeat, startSec, endSec,
                                         dynamics, dynamicsNote, sessionNotes{keys,guitar,bass,drums,vocal},
                                         source: ai|user}
teams/{teamId}/setlists/{id} date, songRefs[]
songformCache/{videoId}     promptVersion, model, result(JSON), source: ai|adopted,
                            aiOriginal(JSON), analyzedAt, hitCount
songformCorrections/{id}    videoId, uid, teamId, rating(up|down), corrected(JSON),
                            status: pending|adopted|rejected, createdAt
usageLogs/{id}              uid, videoId, cacheHit(bool), inputTokens, outputTokens, costUsd, at
```

## 7. 데이터 이전 → 2단계로 분리 (결정)

1단계에서는 하지 않는다. 상세 계획은 `SERVER_MIGRATION_PLAN.md`, 전체 순서는 `ROADMAP.md`.

## 8. 비용 (2026-12 기준 추정)

- Gemini 3.5 Flash: 입력 $0.75 / 출력 $4.50 (100만 토큰당). Flash-Lite: $0.30 / $2.50.
  Flash 계열 신모델 도입가는 2026-12-31까지, 2027-01-01부터 표준가($1.5/$7.5) — 모델 선택 시 재확인.
- 1곡(6분 라이브, 저해상도) ≈ Flash 48원 / Flash-Lite 21원 / 최악(표준가·기본해상도) ≈ 130원.
- Firebase: 가입자 1,000명(MAU 200~300) 수준은 거의 무료 할당량 내. 총 운영비 월 2~5만 원(대부분 AI).
- 사용자가 늘수록 캐시 재사용으로 **1인당 비용은 감소**, 총비용은 완만히 증가.
- 정확한 값: `analyze_songform.py`로 실측 → `cost_simulator.py --tok-per-sec <실측값>`.

## 9. 구독 (제안)

| | 무료 | Pro | 팀 |
|---|---|---|---|
| 가격 | 0원 | 월 4,900원 / 연 39,000원 | 월 9,900원(최대 10명) |
| AI 분석 | 월 3곡 | 월 30곡 | 팀 합산 월 100곡 |

- 3,900원은 무료 사용자 비용 때문에 소규모에서 적자 → 4,900원 + Pro에도 상한.
- 순서: 베타(전부 무료, 데이터 수집) → Pro 출시(베타 사용자 혜택) → 서버 동기화 안정 후 팀 플랜.

## 10. 남은 확인 사항

- [ ] 자주 쓰는 찬양 영상 10~20개로 정확도·실제 토큰 실측
- [ ] Gemini API 약관 / YouTube API 정책상 상업 앱에서 YouTube URL 입력 허용 여부 확인
- [ ] 비공개·일부공개·연령제한 영상 처리 메시지
- [ ] 무료 할당량·가격 최종 확정
- [x] Android 쪽 송폼 블록 모델이 iOS와 같은지 확인 — 같음. 단 iOS에만 `T`(Tag) 있음 (2026-12-10, `.musicon` 교환 구현 시 확인)
- [ ] 실측 전 준비: `pip install google-genai`, `GEMINI_API_KEY` 발급(사용자)

## 11. 1단계 작업 순서 (결정된 범위)

1. 테스트 스크립트로 정확도/비용 실측 → 프롬프트 다듬기
2. Firebase 프로젝트 생성(Blaze + 예산 알림), 익명 인증, Gemini API 키를 Secret Manager에 저장
3. Cloud Function `analyzeSongform` (영상 ID 추출·캐시·사용량 차감·JSON 검증·usageLogs)
4. iOS: `SongSection`·`SetlistItemSection`·`Song`·`SetlistItem`에 새 옵셔널 속성 추가(§5) → CloudKit 스키마 배포
   → "영상으로 채우기" 버튼 + AI 제안 미리보기 + JSON→섹션 매핑(§5 표, 다이나믹스·세션 메모·구간 시간 포함)
   → 팀 곡(`TeamSong.sectionsJSON`)에도 동일 적용
5. Android: Room v6 마이그레이션(§5) → 같은 기능
6. 👍/👎 + 수정 제보 + 관리자 채택 화면(간단한 관리자 페이지 또는 Firebase 콘솔)
7. (선택) RevenueCat 구독 — 베타 동안은 무료 개방

이후: 2단계 `SERVER_MIGRATION_PLAN.md` → 3단계 `AI_ROADMAP.md`
