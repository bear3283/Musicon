# Musicon 제품 로드맵

> 최초 작성: 2026-03-13 | 최종 업데이트: 2026-03-27 | 기준 버전: v1.17.0 (build 8)
> 개발전문가 · UX전문가 · 기획전문가 · 비즈니스전문가 종합 분석 기반
> 실사용자 피드백 반영 (콘티곰 피드백.pdf)

---

## 목차

1. [제품 비전 및 포지셔닝](#1-제품-비전-및-포지셔닝)
2. [현재 상태 평가](#2-현재-상태-평가)
3. [기술 부채 및 즉시 해결 항목](#3-기술-부채-및-즉시-해결-항목)
4. [실사용자 피드백 분석](#4-실사용자-피드백-분석)
5. [로드맵 개요](#5-로드맵-개요)
6. [단계별 상세 계획](#6-단계별-상세-계획)
   - [Phase 1 — 안정화 & 완성도 (v1.13 ~ v1.14)](#phase-1--안정화--완성도-v113--v114)
   - [Phase 2 — 협업 플랫폼화 (v2.0)](#phase-2--협업-플랫폼화-v20)
   - [Phase 3 — 공연 도구 강화 (v2.5)](#phase-3--공연-도구-강화-v25)
   - [Phase 4 — 플랫폼 확장 (v3.0)](#phase-4--플랫폼-확장-v30)
   - [Phase 5 — 수익화 (최후순위)](#phase-5--수익화-최후순위)
7. [UX 개선 상세](#7-ux-개선-상세)
8. [기술 아키텍처 개선 계획](#8-기술-아키텍처-개선-계획)
9. [수익화 전략 (참고 문서)](#9-수익화-전략-참고-문서)
10. [리스크 관리](#10-리스크-관리)

---

## 1. 제품 비전 및 포지셔닝

### 핵심 가치 명제

> "같은 곡을 다른 공연에서 다른 방식으로 — 원본을 건드리지 않고"

Musicon은 단순 악보 뷰어가 아닌 **공연 관리 플랫폼**이다.
SetlistItem의 Snapshot Clone 패턴이 핵심 기술적 차별점:
- 원본 곡 데이터 무결성 보장
- 공연별 독립적인 키/템포/구조 편집
- 공연 이력 영구 보존

### 경쟁 포지셔닝

| 앱 | 강점 | Musicon 차별점 |
|----|------|---------------|
| OnSong | 코드 표시, 큰 라이브러리 | 콘티별 독립 편집, SwiftData 동기화 |
| forScore | PDF 악보 관리 탁월 | 콘티 관리, 곡 구조 편집 |
| SongSelect (CCLI) | 저작권 관리 | 자유도 높은 개인 데이터 |
| Notion/구글시트 | 유연성 | 음악 특화 기능 전체 |

### 주요 타겟

- **Primary**: 교회 찬양팀 리더/디렉터
- **Secondary**: 소규모 밴드 리더
- **Tertiary**: 음악 학원 강사, 개인 뮤지션

### 글로벌 확장 전략 (v2.0+)

**'콘티(Conti)'는 한국 로컬 용어다.** 해외 연주자는 이 단어를 검색하지 않는다. 글로벌 마켓에서는 앱 이름 **"Musicon"** 또는 **"Setlist"** 키워드를 전면에 내세워야 한다.

| 시장 | 핵심 ASO 키워드 | 타겟 사용자 |
|------|----------------|------------|
| 영어권 (미/영/호주) | Setlist Maker, Gig Planner, Band Sheet Music | 밴드 리더, 공연 뮤지션 |
| 스페인어권 | Lista de canciones, Hoja de música | 예배팀, CCM 사역 |
| 포르투갈어권 (브라질) | Lista de músicas, Cifra app | 예배팀 (최대 시장) |
| 한국 | 찬양 콘티, 악보 앱, 셋리스트 | 교회 찬양팀 (현재 주력) |

> **단계적 접근**: 한국 시장 완성도 확보 → 영어권 ASO 최적화 → 스페인/포르투갈어 현지화

---

## 2. 현재 상태 평가

### 기능 완성도

| 기능 영역 | 완성도 | 상태 |
|-----------|--------|------|
| 곡 데이터베이스 관리 | ●●●●● | 완성 |
| 콘티 제작/편집 | ●●●●● | 완성 |
| 악보 표시 (뷰어) | ●●●●● | 완성 (v1.17.0 필기·핀 포함) |
| PDF 내보내기 | ●●●●○ | 완성 |
| CloudKit 개인 동기화 | ●●●●● | 완성 (필기·핀 iCloud 동기화 포함) |
| iPhone/iPad 반응형 | ●●●●● | 완성 |
| 공유 (URL 방식 + OG 카드) | ●●●●○ | 완성 (팀 실시간 공유 미착수) |
| 공연 중 도구 | ●●●●○ | 완성 (악보보기 구조·칩·패널 개선됨) |
| 온보딩 경험 | ●●●●○ | 완성 (4페이지, v1.17.0) |
| 악보 필기 (PencilKit) | ●●●●○ | 완성 (v1.17.0, Phase 2 조기 완료) |
| 악보 핀 시스템 | ●●●●○ | 완성 (iCloud 동기화 포함) |
| 팀 협업 | ●○○○○ | 미착수 |
| 음악 이론 도구 | ●●●○○ | 진행 중 (코드 미리듣기 PiP + 기타 다이어그램 완료, 피아노 건반·통합 탭 미착수) |
| 플랫폼 확장 | ○○○○○ | 미착수 |

### 코드베이스 현황

- 총 Swift 파일: 84개 / 총 코드: 20,746줄
- 외부 의존성: 없음 (순수 Apple 프레임워크)
- 로컬라이제이션: 한국어/영어/스페인어/브라질 포르투갈어 지원 (v1.15.0)
- 데이터 모델: 12개+ SwiftData 모델

---

## 3. 기술 부채 및 즉시 해결 항목

### 긴급 (배포 블로커)

| 항목 | 내용 | 방법 |
|------|------|------|
| CloudKit 프로덕션 스키마 | `PublicSharedSetlist` 미배포로 setlist 공유 실패 | CloudKit Dashboard → Deploy Schema Changes |

### 높음 (유지보수성)

| 파일 | 현재 크기 | 문제 | 분리 계획 |
|------|----------|------|----------|
| ~~`SongListView.swift` 1,552줄~~ | ✅ 229줄 | ~~단일 파일 과부하~~ | SongListViewModel 분리 완료 (2026-03-26) |
| ~~`CloudKitSharingService.swift` 1,510줄~~ | ✅ 243줄 | ~~테스트 어려움~~ | 4개 파일 분리 완료 (2026-03-26) |
| `SetlistItemDetailView.swift` | ~1,100줄 | 확장 시 복잡도 증가 | Tab 기반 3-섹션 분리 → Phase 2 잔여 항목 |

### 중간 (품질)

- ~~ViewModel 레이어 부재~~ → ✅ `SetlistDetailViewModel` + `SongListViewModel` 완료 (2026-03-26)
- ~~`AcceptShareView.swift:25` — `rootRecordID` deprecated API~~ → ✅ `hierarchicalRootRecordID` 교체 완료
- Unit test 없음 → 리그레션 발견 어려움 (Phase 2 잔여)

---

## 4. 실사용자 피드백 분석

> 출처: 콘티곰 피드백.pdf | 수집 시점: 2025년 11월 기준 실사용자 피드백

### 피드백 항목 요약 및 적용 계획

> 1a (다중 키), 3 (커스텀 라벨 재사용) — 기존 기능으로 이미 지원됨, 제외

| # | 피드백 | 관련 파일 | 난이도 | Phase |
|---|--------|----------|--------|-------|
| 1b | 곡 생성 화면에서 구조 섹션 드래그 불가 | `CreateSongStructureSection.swift` | 낮음 | Phase 1 |
| 2 | 구조 편집 시 드래그 히트 영역 너무 좁음 | `SongStructureSection.swift` | 낮음 | Phase 1 |
| 4 | 악보 뷰어에서 구조 배지(V/C/B) 너무 작음 | `SetlistSheetMusicView.swift` | 낮음 | Phase 1 |
| 5-1 | **PDF 위 직접 필기/주석** ⭐ 핵심 요청 | 신규 기능 (PencilKit) | 높음 | Phase 2 |
| 5-2 | **팀 전체 실시간 악보 공유** ⭐ 핵심 요청 | CloudKit Shared DB | 높음 | Phase 2 |

### 항목별 상세 분석

#### 피드백 1b & 2 — 드래그 히트 영역 문제

**사용자 목소리**:
- "처음 악보를 입력할 때는 드래그가 되지 않더라고요" (신규 생성 화면)
- "화살표 위에 정확히 맞춰야만 움직이는 느낌, 범위를 넓혀서 더 쉽게 드래그"

**현재 상태**:
- `SongStructureSection.swift`: `.onDrag {}` 구현됨 (기존 곡 편집용)
- `CreateSongStructureSection.swift`: 드래그 로직이 `SongStructureSection.swift`와 별개 구현 — 일부 누락 가능성

**구현 방향**:
```swift
// 드래그 핸들 전용 영역 추가 (44×44 최소 터치 타겟)
Image(systemName: "line.3.horizontal")
    .frame(width: 44, height: 44)
    .contentShape(Rectangle())   // 전체 영역을 터치 가능하게
    .onDrag { ... }
```

---

#### 피드백 4 — 악보 뷰어 섹션 배지 크기 조정

**사용자 목소리**: "실제 보면대 거리에서 보기엔 크기가 조금 작아서, 송폼 크기를 조정할 수 있는 설정이 있으면 좋겠습니다"

**현재 상태**: `SetlistSheetMusicView.swift` — 섹션 배지 폰트가 `isIPad ? .body : .caption`으로 하드코딩

**구현 방향**:
```swift
// AppStorage로 크기 배율 저장
@AppStorage("sectionBadgeSizeMultiplier") var sizeMultiplier: Double = 1.0
// 설정: 소(0.8x) / 보통(1.0x) / 크게(1.3x) / 매우 크게(1.6x)

// SetlistSheetMusicView headerView에 적용
.font(.body.size(Font.TextStyle.body.defaultSize * sizeMultiplier))
```

---

#### 피드백 5-1 — PDF 직접 필기/주석 ⭐ 채택 결정 핵심

**사용자 목소리**: "PDF 위에 바로 필기할 수 있으면 좋겠어요. 만약 PDF 수정이나 필기가 안 된다면, 저는 계속 Goodnotes에서 작업하게 될 것 같아요"

**경쟁 위협**: Goodnotes와 직접 경쟁. 필기 기능 없으면 **앱 전환 유지 불가**.

**구현 방향** (PencilKit 활용):
```swift
import PencilKit

// SheetMusicSection.swift 또는 SetlistSheetMusicView.swift 에 추가
struct AnnotatableSheetMusicView: View {
    @State private var canvasView = PKCanvasView()
    // 주석 데이터를 이미지별로 별도 저장
    // annotationData: Data? — PKDrawing.dataRepresentation()
}
```

**데이터 저장 전략**:
- `SetlistItem`에 `annotationDataPerImage: [Data]?` 추가 (Optional, 마이그레이션 안전)
- 주석은 setlist별로 독립 저장 (원본 악보 훼손 없음)
- Apple Pencil + 손가락 모두 지원

---

#### 피드백 5-2 — 팀 실시간 악보 공유 ⭐ 성장 동력

**사용자 목소리**: "모든 찬양팀이 사용하면 가능성이 더 있는 앱. 인도자가 송폼 수정하면 공유된 악보에 실시간으로 수정이 된다"

**전략적 의미**: 현재 1인 사용 → 팀 단위 바이럴로 사용자 확장의 핵심.

**구현 방향**: Phase 2 CloudKit Shared Database 활용 — 기존 로드맵과 일치.

---

### 피드백 기반 우선순위 재조정

**즉시 (v1.14 — 쉽고 임팩트 큼)**
1. 드래그 히트 영역 확장 (1b, 2)
2. 섹션 배지 크기 설정 (4)

**중기 (v2.0 — 핵심 기능)**
3. PDF 필기/주석 — PencilKit (5-1) ← **경쟁 유지 필수**
4. 팀 실시간 공유 (5-2) ← **성장 동력**

---

## 5. 로드맵 개요

```
2026 Q1-Q2     2026 Q3              2026 Q4              2027 Q1+       후순위
────────────   ──────────────────   ──────────────────   ────────────   ────────────
Phase 1        Phase 2              Phase 3              Phase 4        Phase 5
안정화          협업 플랫폼            공연 도구              플랫폼 확장      수익화
v1.13~v1.14    v2.0                 v2.5                 v3.0           TBD
               + OG Image 공유       + PDF 렌더링 최적화     + 리브랜딩
               + Localization 완결   + 퍼포먼스 모드         + Android
               + Massive View 분리
```

---

## 5. 단계별 상세 계획

---

### Phase 1 — 안정화 & 완성도 (v1.13 ~ v1.14)
**기간**: 2026 Q1-Q2 | **목표**: 핵심 기능 완성 및 사용자 기반 확보

#### 개발 작업

**긴급 (배포 블로커)**
- [x] **[완료]** CloudKit Dashboard 프로덕션 스키마 배포 ✅ 2026-03-14 확인
  - `PublicSharedSetlist` (14 fields) 프로덕션 배포 완료
  - `PublicSharedSong` (17 fields) 프로덕션 배포 완료
  - `CD_SheetMusicAnnotation` (13 fields) 도 존재 — Phase 2 필기 기능 CloudKit 준비됨
  - Deploy Schema Changes 버튼 비활성화 — 개발/프로덕션 스키마 완전 동기화 상태
- [x] **[완료]** iPad 악보보기 모드 헤더 겹침 버그 수정 ✅ v1.14.0 (2026-03-13)

**사용자 피드백 반영 (쉬움/높은 임팩트)**
- [x] **[완료]** **[피드백 1b/2]** 구조 섹션 드래그 히트 영역 확장 ✅ 2026-03-14 (branch: feature/drag-hit-area-improvement)
  - `dropZoneWidth`: 32pt → 44pt (HIG 최소 터치 타겟 충족)
  - `CreateSongStructureSection.swift`: 순서 변경 토글 버튼 추가 (섹션 ≥2개일 때 표시)
- [x] **[완료]** **[피드백 4]** 악보 뷰어 섹션 배지 크기 조정 ✅ 2026-03-16 — 핀(SectionPin) 시스템으로 대체 구현
  - 악보 위 핀 배지: 크기 조절 슬라이더 + 개별 scale 저장 (`SectionPin.scale`)
  - PDF 내보내기 핀 크기 설정 (`PDFExportSettings.pinSizeMultiplier`) 추가
  - 구조 헤더 배지: `.subheadline` 폰트로 확대 적용

**코드 품질**
- [x] **[완료]** `SongListView.swift` 파일 분리 리팩토링 ✅ 2026-03-17
  - `SongRowView.swift` (개별 행 컴포넌트) 분리 완료
  - `SongFilterView.swift` (필터 UI) 분리 완료
  - `SongListView.swift`: 1,552줄 → 429줄 (73% 감소)
  - 정렬 메뉴는 툴바 인라인 처리 (별도 파일 불필요 수준)
- [x] **[완료]** deprecated API 교체 ✅ 2026-03-17
  - `CloudKitSharingService.swift` `rootRecord?.recordID` (deprecated) 제거
  - `shareMetadata.hierarchicalRootRecordID` 단독 사용 (iOS 26 배포 대상)
- [x] **[완료]** **String Catalogs 도입 기반 작업** ✅ 2026-03-17
  - `LOCALIZATION_PREFERS_STRING_CATALOGS = YES` 프로젝트 설정 확인
  - 전체 앱 한국어 하드코딩 문자열 발굴 및 `LocalizedString.swift` 키 체계 완성 (405+ 키)
  - ko/en/es/pt-BR 4개 언어 `Localizable.strings` 완비
  - `.strings` → `Localizable.xcstrings` 마이그레이션은 Xcode UI에서 수동 진행 (Phase 2)

**v1.15.0에서 완료된 UX 작업**
- [x] **[완료]** **첫 실행 온보딩** (3단계) ✅ 2026-03-17 — `OnboardingView.swift` 구현 완료
  - 곡 라이브러리 소개, 셋리스트 제작, 악보 보기 모드 3단계
  - 한국어/영어/스페인어/포르투갈어 완전 현지화
  - 샘플 데이터 포함
- [x] **[완료]** **공연 모드 UX 개선** ✅ 2026-03-17
  - 야간 공연용 퍼포먼스 다크 모드 — 순수 검정 배경, 달(moon) 버튼으로 토글
  - 화면 자동 꺼짐 방지 (`UIApplication.shared.isIdleTimerDisabled = true`) 악보 화면 진입/퇴장 시 자동 관리
  - `@AppStorage("performanceDarkMode")`로 앱 재시작 후에도 상태 유지

#### UX 작업

- [x] **[완료]** **첫 실행 온보딩** (3단계) ✅ v1.15.0
  1. "곡 추가하기" — 첫 곡 등록 가이드
  2. "콘티 만들기" — 콘티 개념 설명
  3. "악보보기 모드" — 공연 모드 소개
  - 샘플 콘티 자동 생성 옵션 포함
- [x] **[완료]** **공연 모드 UX 개선** ✅ v1.15.0
  - 야간 공연용 퍼포먼스 다크 모드 (순수 검정 배경, 달 버튼 토글)
  - 화면 자동 꺼짐 방지 (`UIApplication.shared.isIdleTimerDisabled = true`)
  - 악보보기 모드 진입 시 자동 활성화, 종료 시 복구

#### 마케팅/기획

- [ ] App Store 리뷰 데이터 수집 및 분류
- [ ] 핵심 사용자 5명 인터뷰 (찬양팀 리더 중심)
- [x] **[완료]** App Store 스크린샷 인프라 구축 ✅ v1.15.0
  - fastlane Snapfile, MusiconUITests/MusiconScreenshots.swift, SnapshotHelper.swift 생성
  - 5개 기기 × 4개 언어 자동 촬영 설정 완료
- [x] **[완료]** **ASO 키워드 전략 적용** ✅ v1.15.0
  - 영어: setlist maker, sheet music, band, worship, gig planner, worship song manager
  - 한국어: 찬양콘티, 악보앱, 셋리스트, 밴드세트리스트
  - 스페인어: lista de canciones, hoja de música, alabanza
  - 포르투갈어: lista de músicas, app de louvor, louvor
- [x] **[완료]** App Store 다국어 메타데이터 완성 ✅ v1.15.0
  - ko/en/es-ES/pt-BR 4개 언어 name, subtitle, description, keywords, promotional_text, release_notes 완비

#### 성공 지표

- CloudKit 공유 오류율 0%
- 온보딩 완료율 > 70%
- App Store 평점 유지/개선

---

### Phase 2 — 협업 플랫폼화 (v2.0)
**기간**: 2026 Q3 | **목표**: 밴드/팀 단위 사용 지원

#### 핵심 기능

- [x] **[완료]** **공유 시각화 — OG Image 자동 생성** ⭐ 바이럴 성장 핵심 ✅ v1.16.0 조기 완료
  - 콘티(셋리스트) 공유 URL에 SNS 미리보기 이미지(OG Image) 자동 포함
  - 인스타그램 스토리, 카카오톡, iMessage에서 앱 카드처럼 표시
  - **구현 방식**: CloudKit Public Record에 미리보기 이미지 Data 저장 → 웹 뷰어(Phase 4)가 `<meta og:image>` 태그로 서빙
  - **임시 방안 (Phase 2)**: SwiftUI `ImageRenderer`로 콘티 카드 PNG 생성 → 공유 시트에 이미지 + URL 동시 제공
  ```swift
  // 콘티 공유 카드 렌더링
  @MainActor
  func generateShareImage(for setlist: Setlist) async -> UIImage? {
      let renderer = ImageRenderer(content: SetlistShareCardView(setlist: setlist))
      renderer.scale = 3.0  // @3x 고해상도
      return renderer.uiImage
  }
  ```
  - **바이럴 루프**: 팀원이 SNS에서 미리보기 확인 → 링크 클릭 → 앱 설치 → 자연 유입
- [x] **[완료]** **다국어 처리(Localization) 완결** ⭐ v1.15.0 조기 완료
  - 스페인어/브라질 포르투갈어 전체 UI 번역 (200+ 키)
  - 온보딩 뷰 완전 현지화 완료
  - 악보 섹션 배지 현지화 완료
  - App Store 메타데이터 4개 언어 완비
  ```
  지원 언어 현황:
  ko (한국어) ✅ 완료
  en (영어)   ✅ 완료
  es (스페인어) ✅ v1.15.0 완료
  pt-BR (포르투갈어-브라질) ✅ v1.15.0 완료
  ```

- [x] **[완료]** **[피드백 5-1] PDF/악보 위 직접 필기** ⭐ 경쟁 유지 필수 ✅ v1.17.0 조기 완료
  - PencilKit (`PKCanvasView`) 통합 완료
  - 악보 이미지 위 오버레이 레이어 구현
  - `SetlistItem`별 독립 저장 + iCloud 동기화
  - Apple Pencil + 손가락 모두 지원
  - 툴바에서 필기/핀 편집 토글
- [ ] ~~**[피드백 5-2] 밴드/팀 실시간 공유**~~ → Phase 3으로 이동
- [ ] ~~**콘티 댓글/피드백 시스템**~~ → Phase 3으로 이동

#### 기술 개선

- [x] **[완료]** `@Observable` ViewModel 레이어 도입 ✅ 2026-03-26
  - `SetlistDetailViewModel`: 18개 UI 상태 + PDF/복제/공유 비즈니스 로직
  - `SongListViewModel`: 15개 필터/선택 상태 + filteredSongs/toggleFavorite/shareSelectedSongs
  - `@MainActor` + 파라미터 주입 패턴으로 SwiftData 데이터 안전성 확보
- [x] **[완료]** `CloudKitSharingService` 분리 리팩토링 ✅ 2026-03-26
  - 1,526줄 → 4개 파일 분리 (Core 243줄 + SongSharing + SetlistSharing + ShareManagement)
  - `private` → `fileprivate`으로 extension 파일 간 접근 가능
- [x] **[완료]** **Massive View 분리 (부분)** ✅ 2026-03-26
  - `SheetMusicSection.swift` (859줄) → `ImageViewer`, `SectionStructureHeader`, `ZoomableImageView` 분리 완료
  - `ZoomableImageView` → `Components/Shared/`에 배치 (Song + Setlist 양쪽 공유)
- [x] **[완료]** **Massive View 분리 (잔여)** ✅ 2026-03-27
  - `SetlistItemDetailView.swift` → TabView 3탭 (악보/구조/정보)
  - `AddSetlistItemSectionView.swift` / `EditSetlistItemSectionLabelView.swift` / `SetlistItemImageViewer.swift` 분리
  - `SetlistItemStructureSection`: `isEditing` 외부 바인딩 → 내부 `@State` 이동
  - `SetlistItemOrderAndInfoSection`: 미사용 `isEditing` 파라미터 제거
- [x] Unit test 커버리지 기반 구축 (`inMemory: true` ModelContainer 기반)
  - SongListViewModelTests: 필터/정렬/선택 로직 20+개 테스트
  - StatisticsTests: 키 분포/템포/콘티 통계/캘린더 그룹핑 테스트
  - SetlistDetailViewModelTests: 아이템 이동/삭제/복제 로직 테스트
- [x] **[완료]** **코드 미리듣기 (PiP 플로팅)** ✅ 2026-03-27
  - `ChordAnalyzer.swift`: 코드명 → MIDI 피치 변환, 12가지 변주 지원
  - `ChordSoundPlayer.swift`: AVAudioEngine + SF2 피아노 음원 2초 재생 (`@Observable`)
  - `FloatingChordPreviewView.swift`: PiP 스타일 드래그 이동 가능 플로팅 카드
  - 코드 피커 | 변주 피커 | 재생 버튼 UI
  - 툴바 `pianokeys` 버튼으로 열기, 닫기 버튼으로 닫기, 스크롤과 무관하게 유지
  - `SongDetailView` + `SetlistItemDetailView` 양쪽 적용

#### UX 개선

- [ ] **통계 → 뮤지션 인사이트 대시보드**
  - 최근 공연 달력 뷰
  - 가장 많이 사용한 곡 Top 10
  - 키/BPM 분포 차트
  - 공연 빈도 트렌드
- [ ] VoiceOver 완전 지원 검증 및 개선

#### 성공 지표

- 팀 기능 활성 사용자 비율 > 20%
- 사용자당 평균 세션 시간 증가

---

### Phase 3 — 공연 현장 UX + 성능 (v2.5)
**기간**: 2026 Q4 | **목표**: 무대 위 경험 완성도 극대화

> **범위 조정 (2026-03-27)**: 전조 계산·타이머·메트로놈·팀 공유·댓글은 제거.
> 리허설/퍼포먼스 모드는 UX 설계 완성 후 별도 일정으로 재착수.

#### 핵심 기능

- [ ] **악보 렌더링 성능 최적화** ⭐ 무대 위 딜레이 0 목표
  - 고해상도 악보를 여러 장 스와이프할 때 메모리 스파이크 방지
  - **Pre-fetching**: 현재 페이지 ±1장을 미리 렌더링하여 버퍼에 캐싱
  - **Lazy 해제**: 보이지 않는 페이지(±3장 이상)는 메모리에서 해제
  ```swift
  actor SheetMusicPageCache {
      private var cache: [Int: UIImage] = [:]
      func prefetch(around index: Int, images: [Data]) async { ... }
  }
  ```

- [ ] **watchOS Companion App**
  - 다음 곡 이름 / 키 / 템포 표시
  - 손목에서 이전/다음 곡 이동
  - WatchConnectivity 기반 iOS ↔ Watch 동기화

#### UX 개선

- [ ] 공연 모드 제스처 개선
  - 좌우 스와이프로 곡 이동 (현재는 버튼만)
- [ ] VoiceOver 완전 지원 실기기 검증

#### 보류 항목 (UX 재설계 후 재착수)

> 아래 기능은 충분한 UX 설계와 사용자 검증 후 별도 일정으로 진행.

- ⏸ **리허설 vs 퍼포먼스 모드** — UX 컨셉 구체화 필요
- ⏸ **BPM 메트로놈** — 공연 모드 UX 확정 후 연동 설계
- ⏸ **전조 자동 계산** — 코드 입력 체계 선행 필요
- ⏸ **세트리스트 타이머** — 퍼포먼스 모드 설계와 묶어서
- ⏸ **밴드/팀 공유 + 댓글** — 사용자 규모 확보 후 재검토

#### 성공 지표

- 악보 페이지 전환 지연 0.1초 이하
- watchOS 앱 출시

---

### Phase 4 — 플랫폼 확장 (v3.0)
**기간**: 2027 Q1 이후 | **목표**: 멀티플랫폼 지원 및 생태계 확장

#### 플랫폼

- [ ] **Android 버전**
  - 기술 스택 검토: Flutter (코드 공유) vs 네이티브 Kotlin
  - 데이터 동기화: Firebase 또는 자체 백엔드
  - 우선순위: 한국 Android 시장 (약 60% 점유율)
- [ ] **웹 뷰어**
  - 공유된 콘티를 브라우저에서 보기 (읽기 전용)
  - 별도 앱 설치 없이 팀원과 공유 가능
- [ ] **macOS Catalyst 검토**

#### 음악 이론 도구 (Music Theory Tools)

> Phase 2에서 코드 미리듣기(피아노 음원 + PiP 플로팅) 완료.
> Phase 4에서 기타 운지법 다이어그램 데이터·UI 완료. 피아노 건반 + 통합 탭은 미착수.

- [x] **[완료]** **기타 운지법 데이터베이스** ✅ 2026-03-29
  - `GuitarChordVoicing.swift`: 6현 프렛/손가락 위치 구조체
  - `GuitarChordDatabase.swift`: 12루트 × 12변주 = 144코드, 각 2-3 포지션
    - 개방 코드 (C, D, E, G, A, Am, Em, Dm, E7, A7, G7, D7, B7, Amaj7 등)
    - E-shape 바레 (6번줄 루트 기반), A-shape 바레 (5번줄 루트 기반)
    - 패턴 헬퍼 함수로 중복 최소화 (`eM`, `aM`, `em`, `am`, `e7`, `a7` 등)
  - 조회: `GuitarChordDatabase.voicings(root: "A", quality: "m7")`

- [x] **[완료]** **기타 코드 다이어그램 UI** ✅ 2026-03-29
  - `GuitarChordDiagramView.swift`: Canvas 기반 지판 렌더링
  - 가로=프렛 진행, 세로=현, 상단=1번줄, 하단=6번줄 (레퍼런스 동일 방향)
  - 어두운 갈색 지판 + 회색 운지 점 + 빨간 루트 점 + 회색 바레 막대
  - baseFret=1 → 너트 두꺼운 선, baseFret>1 → 하단 프렛 번호 표시
  - 뮤트(x) / 개방현(○) 왼쪽 컬럼

- [ ] **피아노 건반 시각화**
  - 코드 구성음 강조 표시 (코드 미리듣기와 연동)
  - `ChordAnalyzer.midiPitches` 결과를 건반 위치로 매핑

- [ ] **FloatingChordPreviewView 탭 확장**
  - 현재: 피커 + 재생 버튼 (소리만)
  - 확장: 소리 | 피아노 | 기타 탭 구조
  - 기타 운지법과 피아노 건반이 완성된 후 탭으로 통합
  ```
  [소리] [피아노] [기타]   ← 탭
   코드 피커 + 재생
  ```

#### AI 기능 (탐색)

- [ ] AI 전조 추천 (곡 키 기반 보컬 범위 분석)
- [ ] 자동 곡 구조 분석 (유튜브 링크 기반)
- [ ] 공연 세트리스트 흐름 AI 제안

#### AI 악보 분석 — 기술 개발 이후 ⏳

> 브랜치: `feature/ai-sheet-music-analysis` (보존 중, 미머지)

현재 상태: 기반 코드(SheetMusicPreprocessor / VisionManager / AIAnalysisService / UI) 구현 완료.
단, **Vision OCR 기반 악보 인식률이 실사용 수준에 미달**하여 기능 잠금 상태로 대기.

**차단 요인 — OCR 한계**
- 악보는 일반 문서와 구조가 다름 (오선보, 음표, 쉼표 등 그래픽 기호)
- Vision `VNRecognizeTextRequest`는 텍스트(코드명, 가사) 인식은 가능하나 음악 기호 해석 불가
- 스캔 품질이 낮거나 필기 악보인 경우 인식률 급락

**해제 조건 (둘 중 하나)**
1. 전용 악보 인식 모델 (OMR — Optical Music Recognition) 연동 가능 시
2. 유튜브/MusicXML 등 텍스트 기반 입력 경로 확보 시

**설정에서 숨김 처리 (`aiLabEnabled` 기본값 `false`)**
— AI 실험실을 켜도 기기 미지원 시 잠금 UI 표시, 사용자에게 노출 최소화

> ⚠️ **보안 주의 — API 키 관리**
> `GeminiConfig.swift`에 포함된 `apiKey`는 민감 정보입니다.
> 공개 저장소(GitHub 등)에 Push하기 전 반드시 아래 조치를 취하세요:
>
> 1. `.gitignore`에 `Musicon/Services/GeminiConfig.swift` 추가, 또는
> 2. API 키를 별도 파일(`Secrets.swift`, `.xcconfig`)로 분리하고 해당 파일을 `.gitignore` 처리
>
> 키가 노출된 경우 Google AI Studio에서 즉시 폐기(revoke) 후 재발급하세요.

#### 성공 지표

- Android 출시 후 6개월 내 iOS 사용자의 30% 수준 달성
- 웹 뷰어 월간 방문자 수 확보

---

### Phase 5 — 수익화 (최후순위)
**기간**: 제품-시장 적합성 확인 후 결정 | **우선순위**: 최하

> 수익화는 제품 완성도와 사용자 기반이 충분히 확보된 이후 진행한다.
> 상세 전략은 [섹션 8 수익화 전략 참고 문서](#8-수익화-전략-참고-문서) 참조.

**진입 기준 (이 조건 충족 후 수익화 검토)**
- 월간 활성 사용자(MAU) > 1,000명
- App Store 평점 4.5 이상 유지
- 핵심 기능 (Phase 1-3) 완전 안정화

---

## 6. UX 개선 상세

### 온보딩 플로우 설계

```
앱 최초 실행
    │
    ▼
Step 1: "음악을 관리하는 새로운 방법" (브랜드 소개)
    │
    ▼
Step 2: "곡과 콘티의 차이" (핵심 개념 설명)
    │  - 곡: 원본 데이터베이스
    │  - 콘티: 공연별 맞춤 세트
    ▼
Step 3: "지금 시작해볼까요?" (샘플 데이터 선택)
    │  - [샘플 콘티로 시작] / [직접 입력]
    ▼
메인 화면 (첫 곡 추가 툴팁 표시)
```

### 공연 모드 UX 개선

```
현재:
  세로 모드 — 헤더가 악보 위에 오버레이 (겹침 문제)
  가로 모드 — 탭으로 헤더 숨김

개선 후 (v1.13.0 적용):
  세로 모드 (iPhone/iPad) — 헤더 + 악보 VStack (겹침 없음)
  가로 모드 — 탭으로 헤더 토글 (전체 화면 악보 활용)

추가 개선 (Phase 3):
  퍼포먼스 모드 — 초고대비 + 핵심 정보만 + 화면 꺼짐 방지
  리허설 모드 — 일반 테마 + 메모/편집 기능 접근 가능
```

### 통계 → 인사이트 대시보드

```
현재: 숫자 카운트 위주
개선:
  - 공연 캘린더 히트맵 (월별 공연 빈도)
  - Top 10 자주 쓴 곡
  - 키 분포 도넛 차트 (C, G, D... 몇 %씩)
  - BPM 범위 분석 (평균 템포, 빠른/느린 곡 비율)
  - 총 공연 시간 누적
```

---

## 7. 기술 아키텍처 개선 계획

### 파일 분리 — 완료 현황 ✅

```
SongListView.swift (1,552줄) → 완료 ✅
├── SongListView.swift          (229줄 — ViewModel 적용 후)
├── SongRowView.swift           (개별 행 컴포넌트)
├── SongFilterView.swift        (필터 UI)
└── SongListViewModel.swift     (비즈니스 로직 분리)

CloudKitSharingService.swift (1,526줄) → 완료 ✅
├── CloudKitSharingService.swift        (Core, 243줄)
├── +SongSharing.swift                  (곡 공유/내보내기/가져오기)
├── +SetlistSharing.swift               (콘티 공유/내보내기/가져오기)
└── +ShareManagement.swift              (수락/삭제/조회/유지보수)

SheetMusicSection.swift (859줄) → 완료 ✅
├── SheetMusicSection.swift     (핵심 뷰, 478줄)
├── ImageViewer.swift           (이미지 뷰어 + ImageIndex)
├── SectionStructureHeader.swift (섹션 구조 헤더)
└── Components/Shared/ZoomableImageView.swift (공유 컴포넌트)

SetlistItemDetailView.swift (~1,100줄) → 완료 ✅
├── SetlistItemDetailView.swift         (TabView 3탭, ~75줄)
├── SetlistItemSheetMusicSection.swift  (악보 탭, 183줄)
├── SetlistItemStructureSection.swift   (구조 탭, ~455줄)
├── AddSetlistItemSectionView.swift     (섹션 추가 시트)
├── EditSetlistItemSectionLabelView.swift (섹션 편집 시트)
├── SetlistItemImageViewer.swift        (전체화면 뷰어 + 구조 헤더)
└── SetlistItemOrderAndInfoSection.swift / SetlistItemNotesSection.swift (정보 탭)
```

### ViewModel 도입 — 완료 (2026-03-26) ✅

```swift
// 적용된 패턴: @Observable @MainActor ViewModel
// - 모델/ModelContext는 메서드 파라미터로 전달 (ViewModel에 저장 안 함)
// - @Query는 View에 유지 (SwiftData 요구사항)
// - View에서 @Bindable var vm = vm 선언으로 바인딩 사용

// 적용 완료:
// - SetlistDetailViewModel (18개 UI 상태, 6개 비즈니스 메서드)
// - SongListViewModel (15개 필터/선택 상태, 4개 비즈니스 메서드)
```

### SwiftData 마이그레이션 주의사항 (변경 금지)

> 아래 규칙은 v1.4 데이터 전멸 사고 이후 확립된 규칙이다.

- **절대 금지**: `@Attribute(.externalStorage)` 제거 (데이터 손실)
- **절대 금지**: 기존 `@Model` 클래스 이름 변경
- **절대 금지**: 기존 프로퍼티 이름 변경 (CloudKit 동기화 파괴)
- **안전**: 새 `@Model` 추가, 기존 모델에 `Optional` 프로퍼티 추가

---

## 8. 수익화 전략 (참고 문서)

> 이 섹션은 참고용이다. 수익화는 Phase 5 (최후순위)로, 제품 완성도 확보 후 검토한다.

### 권장 모델: Freemium + B2B 병행

#### Option 1 — Freemium (개인 사용자)

| 티어 | 가격 | 포함 기능 |
|------|------|----------|
| Free | 무료 | 곡 50개, 콘티 5개, 공유 기능 제한 |
| Pro | $4.99/월 또는 $39.99/년 | 무제한 + 팀 협업 + 고급 PDF + watchOS |
| 출시 프로모 | $2.99/월 | 얼리어답터 영구 할인 |

#### Option 2 — B2B 교회/밴드 플랜

| 티어 | 가격 | 포함 기능 |
|------|------|----------|
| Team | $9.99/월/인 (5인 이상) | 팀 관리 + 공동 편집 + 관리자 대시보드 |
| Church | $29.99/월 (무제한 멤버) | 교회 전체 라이선스 + 우선 지원 |

#### StoreKit 2 구현 시 고려사항

- `Product.products(for:)` API 사용
- 구독 상태 서버 검증 (App Store Server API)
- 무료→유료 전환 시 데이터 마이그레이션 불필요 (기존 데이터 유지)
- Family Sharing 지원 여부 결정 필요

### 성장 전략

1. **바이럴 루프**: 콘티 공유(OG Image) → SNS 미리보기 → 팀원 앱 설치 → 자연 유입
2. **콘텐츠 마케팅**: 찬양팀 준비 팁, 악보 작성 가이드 (유튜브/인스타)
3. **커뮤니티 파트너십**: CCLI, CCM 관련 교회 커뮤니티
4. **App Store 최적화 (ASO)**:
   - 한국: "찬양 콘티", "악보 앱", "밴드 세트리스트"
   - 영어권: "Setlist Maker", "Gig Planner", "Band Sheet Music", "Worship Song Manager"
   - 스페인어권: "Lista de canciones", "Hoja de música para banda"
   - 포르투갈어권: "Lista de músicas", "App de louvor"

### 리브랜딩 전략 (글로벌 출시 시)

| 요소 | 현재 (한국 중심) | 글로벌 전환 후 |
|------|----------------|--------------|
| 앱 이름 | 콘티곰 (Musicon) | **Musicon** (콘티곰은 한국 부제) |
| 앱 부제 | 음악 악보 콘티 앱 | **Setlist & Sheet Music Maker** |
| 키워드 | 콘티, 찬양, 악보 | Setlist, Band, Worship, Sheet Music |
| 스크린샷 | 한국어 | 영어 기본 + 다국어 현지화 |

> **타이밍**: Localization 완결 (Phase 2) 이후 리브랜딩 진행. 기존 한국 사용자 혼란 방지를 위해 점진적 전환.

---

## 9. 리스크 관리

### 기술 리스크

| 리스크 | 확률 | 영향 | 대응 |
|--------|------|------|------|
| SwiftData 스키마 실수 (v1.4 재발) | 중 | 치명적 | 마이그레이션 가이드 준수, 프리뷰 전용 container 사용 |
| CloudKit 의존성 | 저 | 고 | 전체 데이터 내보내기(JSON/PDF) 기능 확보 |
| Apple 유사 기능 내장 | 중 | 고 | 차별화 심화 (협업, AI, 공연 특화 도구) |
| **API 키 공개 저장소 노출** | 높음 | 치명적 | `GeminiConfig.swift`를 `.gitignore`에 추가, 공개 Push 전 키 분리 필수 |

### 제품/비즈니스 리스크

| 리스크 | 확률 | 영향 | 대응 |
|--------|------|------|------|
| 단일 개발자 버스 팩터 | 높음 | 중 | 기능 범위 철저히 MVP로 제한, 문서화 유지 |
| iOS 전용 플랫폼 락인 | 중 | 중 | Phase 4에서 Android 대응, 웹 뷰어 선 출시 |
| 교회 시장 집중 의존 | 중 | 중 | 일반 밴드/공연 시장 병행 마케팅 |
| 프리미엄 앱 대형사 진입 | 저 | 고 | 커뮤니티 록인 전략, 전환 비용 높이기 |

---

## 변경 이력

| 날짜 | 버전 | 내용 |
|------|------|------|
| 2026-03-13 | 1.0 | 최초 작성 — 4개 전문가 관점 종합 분석 기반 |
| 2026-03-13 | 1.1 | 실사용자 피드백(콘티곰 피드백.pdf) 반영 — 섹션 4 추가, Phase 1/2 업데이트 |
| 2026-03-13 | 1.2 | 이미 구현된 항목 제거 (1a 다중키, 3 커스텀라벨 재사용) — 미적용 항목만 로드맵 유지 |
| 2026-03-14 | 1.3 | CloudKit 프로덕션 스키마 완료 확인 (PublicSharedSetlist/Song 배포됨, CD_SheetMusicAnnotation 존재 확인) — 완료 처리 |
| 2026-03-14 | 1.4 | 드래그 히트 영역 확장 완료 (피드백 1b/2) — dropZoneWidth 32→44pt, CreateSongStructureSection 순서 변경 토글 버튼 추가 |
| 2026-03-16 | 1.5 | 신규 기획 항목 5개 추가 — OG Image 공유 시각화(Phase 2), Localization 완결(Phase 1 기반+Phase 2 완결), Massive View 분리 강화(Phase 2), PDF 렌더링 최적화(Phase 3), 글로벌 ASO/리브랜딩 전략(섹션 1+섹션 9) |
| 2026-03-17 | 1.6 | v1.15.0 완료 반영 — 퍼포먼스 다크 모드, 화면 꺼짐 방지, 온보딩 3단계, 스페인어/포르투갈어 지원, ASO 키워드 4개 언어 전략 적용, App Store 메타데이터 완비, fastlane 스크린샷 인프라 구축 |
| 2026-03-17 | 1.7 | **Phase 1 코드 품질 항목 전체 완료** — SongListView 73% 감소(1552→429줄), deprecated rootRecordID API 제거, 한국어 하드코딩 문자열 전수 로컬라이제이션(405+키, 3개 파트), String Catalogs LOCALIZATION_PREFERS_STRING_CATALOGS 설정 확인 |
| 2026-03-23 | 1.8 | AI 악보 분석 기능 현황 반영 — `feature/ai-sheet-music-analysis` 브랜치 보존(미머지), Vision OCR 한계로 기능 잠금 대기, Phase 4 AI 섹션에 해제 조건 명시, 설정 내 AI 실험실(기본 비활성) 진입점은 유지 |
| 2026-03-23 | 1.9 | API 키 보안 주의사항 추가 — `GeminiConfig.swift` `.gitignore` 처리 필요성 명시 (기술 리스크 테이블 + AI 악보 분석 섹션) |
| 2026-03-24 | 2.0 | v1.17.0 (build 7) 배포 준비 완료 기준 전면 업데이트 — 기준 버전 v1.17.0으로 갱신, 기능 완성도 표 업데이트, Phase 2 핵심 2개(OG Image, PencilKit 필기) 조기 완료 반영 |
| 2026-03-25 | 2.1 | 팀 실시간 공유 + 콘티 댓글/피드백 → Phase 2에서 Phase 3으로 이동 (시기 조정) |
| 2026-03-26 | 2.2 | Phase 2 기술 개선 반영 — CloudKitSharingService 4파일 분리, SetlistDetailViewModel + SongListViewModel 도입, SheetMusicSection 분리 완료. 기술 부채 섹션 정리 (완료 항목 처리). SetlistItemDetailView 분리 + Unit test가 잔여 항목으로 명시. |
| 2026-03-27 | 2.3 | SetlistItemDetailView Massive View 분리 완료 — TabView 3탭(악보/구조/정보), 7개 파일 분리. isEditing 외부 의존성 제거. Phase 2 기술 개선 Unit test만 잔여. |
| 2026-03-27 | 2.4 | Phase 2 완료 — PerformanceCalendarSection 히트맵, VoiceOver 정렬 메뉴 접근성, Unit test 3파일(SongListViewModelTests/StatisticsTests/SetlistDetailViewModelTests) 작성 완료. |
| 2026-03-27 | 2.5 | Phase 3 범위 축소 — 전조·타이머·메트로놈·팀 공유·댓글 제거. 리허설/퍼포먼스 모드 보류. Phase 3 = 악보 성능 최적화 + watchOS로 집중. |
