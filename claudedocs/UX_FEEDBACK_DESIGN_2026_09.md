# 사용 피드백 5건 — 설계안 (2026-09-20)

사용자가 메일로 보고한 5건. 코드 근거와 수정 설계를 정리한다.
**전 항목 `@Model` 변경 없음 → CloudKit 스키마 배포 불필요.**

| # | 내용 | 성격 | 상태 |
|---|---|---|---|
| 1 | 콘티에 곡 추가가 안 됨 | 버그 | ✅ 2.6.0에서 해결됨 |
| 3 | 기본 섹션에 Tag 추가 | 신규 | ✅ 완료 (`ebe9668`) |
| 4 | 태그가 기기마다 다시 생김 | **버그 (P0, 데이터 오염)** | ✅ 완료 (`a926ed7`) |
| 2 | 태그 선택/일괄 삭제 | 신규 | ✅ 완료 (`db29e26`) |
| 5 | PDF 설정 유지 + 기기 간 동기화 | 갭 | ✅ 완료 (`61e2a16`) |
| 6 | 악보 핀 선택/일괄 삭제 | 신규 (추가 요청) | ✅ 완료 (`8b2022b` + 후속) |

구현 순서는 **4 → 2 → 5**. 4번이 사용자 데이터를 계속 오염시키는 중이라 우선했다.

## 배포 준비 (v2.7.0 / build 40)

| # | 항목 | 상태 |
|---|---|---|
| 1 | 버전 갱신 2.6.0 → 2.7.0, build 39 → 40 | ✅ |
| 2 | 10개 언어 릴리스 노트 | ✅ (최대 1078자, 제한 4000자) |
| 3 | 구버전 호환 경고 문구 | ✅ 릴리스 노트 마지막 단락 |
| 4 | KVS entitlement 아카이브 서명 | ⏳ 검증 중 |
| 5 | 기기 간 동기화 실검증 | ❌ 사용자 담당(2대 실기기 필요) |
| 6 | 단위 테스트 타깃 연결 | ❌ 다음 버전 |

**5번** — 시뮬레이터가 iCloud 미로그인이라 KVS 왕복을 확인하지 못했다. 같은 Apple ID
기기 2대에서 PDF 설정을 토글해 반대 기기에 반영되는지 확인이 필요하다.
안 되더라도 로컬 설정은 정상 동작하므로 배포 차단 사유는 아니다.

**6번** — `MusiconTests/`에 파일 4개가 있으나 `project.pbxproj`에 타깃 참조가
**0건**이라 빌드조차 되지 않는다. `DemoDataProviderTests.swift`(4번 회귀 테스트)도
같은 상태다. Xcode에서 Unit Testing Bundle 타깃을 만들어 연결해야 실행된다.

## 현지화 현황

전수 조사 결과 하드코딩 한국어가 **79개 파일 748건**. 10개 언어로 출시된 앱인데
상당 부분이 한국어로 노출되고 있었다.

이 중 **93건은 이미 10개 언어 번역이 존재하는데 코드가 키를 안 쓰고** 있었다 —
번역이 아니라 연결만 하면 되는 건.

1차(v2.7.0)에서 **63건 처리 → 685건 남음**:
- 키 연결 40건 (악보 뷰어·콘티 상세·곡 구조·칩 접근성)
- 신규 번역 22키 × 10개 언어 (코드 피커, 콘티 복제 시트, 공유 완료 알럿)

남은 685건 구성:

| 영역 | 건수 | 비고 |
|---|---|---|
| 도움말 본문 `HelpData` | 153 | 문장·단락. 9개 언어 = 약 1,400 번역문 |
| 도움말 시뮬레이션 9종 | ~150 | |
| 데모·디버그 샘플 데이터 | 55 | |
| CloudKit 오류 메시지 | 35 | 사용자가 곤란할 때 보는 문구 |
| 기타 화면 산재 | ~290 | |

> 분량상 다음 버전(2.8.0)으로 묶는다. 우선순위는
> CloudKit 오류 메시지 → 기타 화면 → 도움말 순을 권한다.

---

## 이미 끝난 작업 (브랜치 `feat/quick-add-limit-and-tag-section`)

| 커밋 | 내용 |
|---|---|
| `ebe9668` | `SectionType`에 `case tag = "T"` (10개 언어), 빠른 추가 상한 7→10, 카운트 불일치 수정 |
| `104dba5` | 섹션 색상 팔레트 26→66색, 순서 배지 불일치 수정 |
| `ceb1944` | 빠른 추가 바 오른쪽 스크롤 페이드 |

> ⚠️ **미해결 리스크 (사용자 승인 후 진행)**: 2.6.0 이하 구버전은 `"T"` rawValue를
> 모른다. 구버전 기기에서 Tag 섹션은 `type ?? .verse` 폴백으로 **Verse로 보이고**,
> 그 기기에서 편집·저장하면 **Tag 라벨이 모든 기기에서 영구 소실**된다.
> 링크 공유 경로(`CloudKitSharingService+SongSharing.swift:285`)는 알 수 없는 타입을
> `guard let ... else { continue }`로 **아예 버린다**.
> 완화책은 릴리스 노트에 업데이트 권고를 싣는 것뿐이다.

---

## 4. 태그가 기기마다 다시 생김 — 온보딩이 데모 데이터를 재주입한다

### 근거

사용자 원문: *"처음에 설치했을 때 기본 태그를 다시 동기화 시키더라구요."*

태그 동기화 자체는 정상이다. `Tag.self`는 스키마에 포함되어 있고
(`MusiconApp.swift:65`) CloudKit `.automatic`으로 미러링된다.
**문제는 동기화가 오염된 데이터를 성실히 퍼뜨린다는 것이다.**

```
OnboardingView.swift:77   finish() → DemoDataProvider.createDemoData(context:)
DemoDataProvider.swift:25 guard !hasDemoData(context:) else { return }
DemoDataProvider.swift:17 hasDemoData = (Song 개수 > 0)   ← 유일한 가드
```

발생 경로:

1. 기존 사용자가 새 기기에 설치 → `hasCompletedOnboarding`은 로컬 UserDefaults라
   항상 `false` → 온보딩 표시 (`RootView.swift:82-87`)
2. 온보딩 완료 시점엔 CloudKit 최초 동기화가 아직 안 끝나 **곡이 0개**
3. 가드 통과 → 데모 태그 4개(예배/찬양/경배/팀 연습) + 데모 곡 3개 + 데모 콘티 생성
4. 이게 iCloud에 업로드되어 **기존 모든 기기로 퍼짐**

앱을 지웠다 깔 때마다 반복되고, 설치할수록 누적된다.
사용자는 태그만 언급했지만 데모 곡·콘티도 같이 들어갔을 가능성이 높다.

### 설계

두 가지를 같이 한다.

**(a) 가드를 전 모델로 확대** — `DemoDataProvider.hasDemoData`

```swift
// 곡만 보면 안 된다. 태그만 쓰고 곡은 안 만든 사용자도 있고,
// 무엇보다 CloudKit 첫 동기화 전에는 어느 것도 0일 수 있다.
static func hasExistingData(context: ModelContext) -> Bool {
    let counts = [
        (try? context.fetchCount(FetchDescriptor<Song>())) ?? 0,
        (try? context.fetchCount(FetchDescriptor<Setlist>())) ?? 0,
        (try? context.fetchCount(FetchDescriptor<Tag>())) ?? 0,
        (try? context.fetchCount(FetchDescriptor<Folder>())) ?? 0,
    ]
    return counts.contains { $0 > 0 }
}
```

**(b) 자동 생성 → 명시적 선택** — 온보딩 마지막 페이지에서 사용자가 고른다

`OnboardingView.finish()`가 무조건 데모를 만드는 구조를 바꾼다.
iCloud 동기화 완료를 기다리는 방식은 타이밍에 의존해 신뢰할 수 없다.
**사용자에게 묻는 게 가장 확실하다.**

```swift
private func finish(createSamples: Bool) {
    if createSamples {
        DemoDataProvider.createDemoData(context: modelContext)
    }
    hasCompletedOnboarding = true
    dismiss()
}
```

마지막 페이지 CTA를 둘로 나눈다:
- **"샘플 데이터로 시작"** — 앱을 처음 쓰는 사용자
- **"바로 시작"** — 기존 사용자 / 빈 상태로 시작

기존 데이터가 감지되면(`hasExistingData == true`) 샘플 버튼을 아예 숨긴다.

> 💡 App Store 심사용 데모 데이터 경로는 유지해야 한다.
> `DemoDataProvider`는 심사 대응 겸용이므로 함수를 지우지 말고 호출 지점만 바꾼다.

### 이미 오염된 사용자

데모 곡 제목은 고정이라 식별은 가능하지만, 사용자가 수정했을 수 있어
**자동 삭제는 하지 않는다.** 설정에 정리 도구를 넣을지는 별도 판단.

### 검증

- 시뮬레이터: 데이터 있는 상태에서 온보딩 재실행 → 샘플 버튼이 숨는지
- 2계정 실기기 검증은 사용자 담당

---

## 2. 태그 선택/일괄 삭제

### 근거

`TagManagementView.swift:110-126` — 스와이프 단일 삭제만 있다.
전체 삭제도, 다중 선택도 없다.

```swift
private func deleteTag(_ tag: Tag) {
    modelContext.delete(tag)
    tagToDelete = nil
}
```

`TagManagementView.swift:147-150` — **`modelContext.save()`를 호출하지 않는다.**
단건은 autosave로 넘어가지만 일괄 삭제에서는 명시적 저장이 안전하다.

### 설계

**다중 선택**: `List(selection:)` + `EditMode`

```swift
@State private var editMode: EditMode = .inactive
@State private var selectedTagIDs: Set<UUID> = []
```

툴바 구성:
- 편집 모드 진입 버튼
- 편집 중일 때: "선택 삭제" (선택 0개면 비활성)
- 편집 중일 때: "모두 삭제"

**삭제 경고**: 단건 알럿(`TagManagementView.swift:57-66`)은 이미 있다.
일괄용 알럿은 **사용 중인 태그 개수를 반드시 노출**해야 의미가 있다.
계산 로직은 `TagManagementRow.usageText`(`:183-199`)에 이미 있으니 재사용한다.

```
"태그 5개를 삭제합니다. 이 중 3개는 곡·콘티에 사용 중입니다.
 태그만 삭제되고 곡과 콘티는 그대로 유지됩니다."
```

마지막 문장이 중요하다 — 사용자가 "곡도 지워지나?"를 가장 걱정한다.
`Song.tags` / `Setlist.tags`는 옵셔널 배열 관계라 태그 삭제 시
곡·콘티는 영향받지 않는다(`Song.swift:45`, `Setlist.swift:28`).

**저장**: 일괄 삭제 후 `try? modelContext.save()` 명시 호출.

**문자열**: 10개 언어 신규 키 필요 (선택 삭제 / 모두 삭제 / 일괄 삭제 경고).

---

## 5. PDF 설정 유지 + 기기 간 동기화

### 근거 — "유지"는 이미 되고 있다

`PDFExportSettings.swift:116-130`이 UserDefaults에 저장하고 `:99-113`이 복원한다.
같은 기기 안에서는 유지되는 게 정상이다. 사용자가 변동을 느낀 원인은 셋 중 하나:

1. **기기가 다름** — 아이폰에서 설정하고 아이패드에서 내보내기 (진짜 원인으로 추정)
2. 재설치로 UserDefaults 소실
3. **PDF 레이아웃을 매번 고르는 것**을 "설정이 변한다"고 표현

3번은 실제로 그렇다. `SetlistDetailView.swift:299-306`이 레이아웃을 하드코딩해
메뉴에서 매번 선택하게 되어 있고, 마지막 선택을 기억하지 않는다.

### 근거 — "동기화"는 수단 자체가 없다

**`NSUbiquitousKeyValueStore` 사용처가 코드베이스에 0건이다.**
설정은 세 군데로 흩어져 있다.

### 설정 전수 조사

| 키 | 저장처 | 동기화 |
|---|---|---|
| `pdf_include_*` 10개 + `pdf_pin_size_multiplier` | `PDFExportSettings` | ✅ |
| `songListSortOption` / `songListShowFavoritesOnly` | `SongListViewModel:45-48` | ✅ |
| `setlistListSortOption` / `setlistListShowFavoritesOnly` | `@AppStorage` | ✅ |
| `setlistFolderLayout` | `@AppStorage` | ✅ |
| `shareIncludeAnnotations` / `shareIncludePins` | `@AppStorage` | ✅ |
| `chordPickerAutoSound` / `chordSoundHintDismissed` | `@AppStorage` | ✅ |
| `appTheme` | `AppTheme.swift:158` | ✅ |
| `TeamLibraryPrefKey.songSort` / `.setlistSort` | `@AppStorage` | ✅ |
| `setlistDetailLayout` | `@AppStorage` | ❌ **기기별** |
| `sheetMusicChipScale` | `@AppStorage` | ❌ **기기별** |
| `sectionPinSize` | `@AppStorage` | ❌ **기기별** |
| `hasCompletedOnboarding` | `@AppStorage` | ❌ (4번에서 별도 처리) |
| `cloudKitContainerInitFailed` / `...Error` | `MusiconApp.swift:95-99` | ❌ 진단용 |
| `hasRequestedReview` / `pdfExportCount` 등 | `AppReviewManager` | ❌ 기기별 카운터 |

> ⚠️ **"모든 설정 동기화"를 그대로 받으면 안 된다.**
> `sheetMusicChipScale`·`sectionPinSize`는 화면 크기에 맞춰 조정하는 값이고
> `setlistDetailLayout`은 iPad/iPhone 레이아웃 선택이다. 이걸 동기화하면
> 아이패드에서 맞춘 악보 배율이 아이폰 화면을 망가뜨린다.

### 설계

**`CloudSyncedDefaults`** — `UserDefaults` + `NSUbiquitousKeyValueStore` 미러링 래퍼.

```
쓰기: UserDefaults(즉시 반영) + KVS(기기 간 전파) 양쪽에 기록
읽기: UserDefaults 우선 (로컬이 항상 최신)
수신: NSUbiquitousKeyValueStore.didChangeExternallyNotification
      → 변경된 키만 UserDefaults에 반영 → @AppStorage가 자동 갱신
```

- 동기화 대상 키를 **화이트리스트로 명시**한다. 기본은 비동기화.
- 충돌은 last-writer-wins (KVS 기본 동작). 설정값이라 이 정도로 충분하다.
- KVS 제한: 총 1MB / 키 1024개 / 키당 1MB — 위 목록은 한참 여유.
- `NSUbiquitousKeyValueStore.default.synchronize()`는 앱 포그라운드 진입 시 호출.

**Entitlement 확인 필요**: KVS는 `com.apple.developer.ubiquity-kvstore-identifier`가
필요하다. 현재 entitlements에 있는지 확인하고 없으면 추가한다.

**PDF 레이아웃 기억**: `@AppStorage("pdfExportLayout")` 추가 후
`SetlistDetailView`의 하드코딩 호출을 마지막 선택값으로 교체. 동기화 대상에 포함.

### 같이 고칠 것 (5번 작업 중 발견된 결함)

| 위치 | 문제 |
|---|---|
| `PDFExportSettingsView.swift:33-35` | "미리보기", "현재 설정 기준 PDF 샘플입니다..." **하드코딩 한국어** — 10개 언어 현지화 누락 |
| `PDFExportSettingsView.swift:48-50` | `includeSetlistNotes`의 description이 title과 같은 키(`pdfSettingsSetlistNotes`) — desc 키 누락 |
| `PDFExportSettings.swift:99-113` | init의 `loadSettings()`가 프로퍼티 할당마다 `didSet → saveSettings()`를 트리거해 기동 시 11회 중복 write |

---

## 6. 악보 핀 선택/일괄 삭제 (추가 요청)

### 근거

핀 삭제 수단은 핀마다 붙는 X 버튼(`SectionPin.swift`, `PinBadgeView.deleteButton`)
하나뿐이었다. 핀이 여러 개면 일일이 눌러야 해서 번거롭다는 피드백.

### 설계

핀 편집 화면 하단에 플로팅 삭제 바를 둔다. 버튼은 **두 개만** 쓴다 —
좁은 화면에서 세 개를 늘어놓으면 바가 넘친다.

```
[ 선택 / 선택 취소 / 선택 삭제(n개) ]   [ 모두 삭제 (N) ]
```

왼쪽 버튼 하나가 세 상태를 오간다:

| 상태 | 라벨 | 동작 |
|---|---|---|
| 다중 선택 꺼짐 | 선택 | 다중 선택 시작 |
| 켜짐 · 0개 선택 | 선택 취소 | 모드 종료(빠져나갈 길) |
| 켜짐 · n개 선택 | 선택 삭제(n개) | 선택분 삭제 후 모드 종료 |

**다중 선택 모드에서 달라지는 것**
- 핀 탭 → 크기 조절 대상 선택이 아니라 **체크 토글**
- 핀마다 붙는 X 버튼을 숨긴다(체크 표시와 겹쳐 시끄럽다)
- 빈 곳을 탭해도 **새 핀을 만들지 않는다**. 지우러 들어온 모드에서 핀이 늘면 당황스럽다

**"모두 삭제"는 이 페이지의 핀만** 지운다. 여러 장짜리 악보에서 다른 페이지까지
날리면 되돌릴 방법이 없다. 확인 다이얼로그에 개수를 표시한다.
선택 삭제는 확인 없이 즉시 실행 — 핀은 `editBuffer`에만 반영되고
"완료"를 눌러야 저장되므로 되돌릴 여지가 있다.

### 구현 위치

상위 뷰어가 아니라 `PinEditPageView` 안이다. `displayPins`·`selectedPinId`가
이 뷰의 `@State`라 바깥에서 건드릴 수 없고, 여기 두면 이 편집기를 쓰는
**4개 화면에 자동으로 동일 적용**된다 — `ImageViewer`,
`CreateSongImageViewer`, `SetlistItemImageViewer`, `SetlistSheetMusicView`.

> ⚠️ 삭제 시 `displayPins`(화면)와 `editBuffer.pins`(저장 버퍼)를 **항상 같이**
> 손봐야 한다. `editBuffer`만 지우면 화면에 남고, `displayPins`만 지우면
> 완료 시 되살아난다.

---

## 부수 발견

**`DefaultSectionSettingsView.swift`는 죽은 코드다.** 참조가 0건이고
실사용 화면은 `UnifiedSectionManagementView`(iPhone·iPad 공용)다.
`getDisplayOrder`·`toggleQuickAdd`에 같은 버그가 남아 있지만 도달 불가.
삭제 여부는 별도 판단.

**`PDFLayout.displayName`이 rawValue를 그대로 반환한다** (`PDFLayout.swift:14-15`).
rawValue가 `"가로 2단"` / `"세로 1단"` 한국어라 **10개 언어 전부에서 한국어로 나온다.**
`description`도 마찬가지로 하드코딩 한국어다.
rawValue는 `@AppStorage("pdfExportLayout")`의 저장값으로도 쓰이므로,
고칠 때 rawValue는 유지하고 `displayName`/`description`만 로컬라이즈 키로 바꿔야 한다.

**`SongListView.swift:209`에 하드코딩 한국어 알럿 메시지**가 있다
(`"선택한 \(count)곡을 삭제합니다..."`). 태그 일괄 삭제(2번)는 10개 언어로
처리했으므로, 곡 쪽도 같은 방식으로 맞추면 일관된다.

## 작업 중 드러난 연쇄 결함 (이미 수정됨)

3번(Tag 섹션) 작업이 기존 버그 두 개를 드러냈고 같이 고쳤다:

- **빠른 추가 카운트 불일치** — 버튼을 그리는 쪽은 `SectionDefault` 레코드가 없으면
  활성으로 폴백하는데 카운트는 레코드만 셌다. 신규 사용자는 화면에 버튼 7개가
  보이는데 카운터는 `0/7`이었고, 커스텀을 7개 더 켜서 실제 14개까지 늘릴 수 있었다.
- **순서 배지 공백** — 위 카운트를 고치자 `빠른 추가 (8/10)`인데 배지는 8개 모두
  빈 원인 모순이 드러났다. `getDisplayOrder`·`getQuickAddSections`가 같은 잘못된
  가정을 쓰고 있었다. 정렬 기준도 저장된 `order`에서 **실제 렌더 순서**로 바꿨다.
