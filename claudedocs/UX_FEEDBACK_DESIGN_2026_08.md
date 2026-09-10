# 사용 피드백 4건 — 설계안 (2026-08-17)

사용자가 앱을 쓰면서 보고한 4건. 코드 근거와 수정 설계를 정리한다.
**전 항목 `@Model` 변경 없음 → CloudKit 스키마 배포 불필요.**

| # | 내용 | 성격 | 난이도 |
|---|---|---|---|
| 1 | 곡에서 곡을 찾을 수 있는 기능 | 버그(발견 불가) | 낮음 |
| 2 | 콘티 목록 스크롤 시 헤더가 같이 움직임 | 버그 | 중간 |
| 3 | 팀 자료실 곡 추가 정렬 | 결함 + 미구현 | 낮음 |
| 4 | 콘티 곡에서 바로 팀 자료실로 넣기 | 신규 기능 | 중간 |

---

## 1 + 2는 같은 뿌리 — `.searchable` placement 미지정

### 근거

검색은 **이미 구현되어 있다**:

| 화면 | 위치 |
|---|---|
| 곡 목록 (iPhone) | `SongListView.swift:80` |
| 곡 목록 (iPad) | `IPadSongListView.swift:72` |
| 콘티 목록 (iPhone) | `SetlistListView.swift:206` |
| 콘티 목록 (iPad) | `IPadSetlistListView.swift:180` |

전부 `placement`를 지정하지 않았다:

```swift
.searchable(text: $vm.searchText, prompt: LocalizedString.songsSearch.localized)
```

`placement` 기본값은 `.automatic` → `.navigationBarDrawer(displayMode: .automatic)`.
**이 모드는 스크롤을 내리면 검색 필드가 네비게이션 바 아래로 숨는다.**

여기에 `navigationTitle("")` + `.navigationBarTitleDisplayMode(.inline)`이 겹친다
(`SongListView.swift:78-79`, `SetlistListView.swift:203-204`). 제목이 비어 있으니
스크롤된 상태의 네비게이션 바에는 **아무 단서도 남지 않는다.**

결과:
- **1번**: 목록을 조금만 내리면 검색 입구가 사라져 "검색 기능이 없다"고 느낀다
- **2번**: "스크롤을 드래그할 때 헤더가 같이 움직인다" = 검색 바가 스크롤에 딸려 올라가 사라지는 현상

### 설계

```swift
.searchable(
    text: $vm.searchText,
    placement: .navigationBarDrawer(displayMode: .always),
    prompt: LocalizedString.songsSearch.localized
)
```

`.always`면 스크롤과 무관하게 검색 필드가 고정된다. 4개 화면 모두 동일 적용.

**대안(검토했으나 비추천)**: 툴바에 검색 버튼을 추가해 탭하면 검색 활성화.
아이콘이 3개(필터·즐겨찾기·정렬) 이미 있어 4번째는 과밀하고, `.always`로 해결되는 문제다.

### 곡 검색 범위 확장 (같이 처리 권장)

`SongListViewModel.swift:85-92` — 현재 검색 대상은 4개뿐이다:

```swift
$0.title / $0.key / $0.tempo / $0.timeSignature
```

빠진 것: **메모(`notes`), 태그명, 폴더명, 섹션 라벨**. 곡이 많아질수록 제목을
정확히 기억해야만 찾을 수 있다. `notes`와 태그명 정도는 추가할 값이 크다.

```swift
|| ($0.notes?.localizedStandardContains(searchText) ?? false)
|| ($0.tags?.contains { $0.name.localizedStandardContains(searchText) } ?? false)
```

> ⚠️ `sections`·`folder`까지 넣으면 곡 수 × 섹션 수만큼 문자열 비교가 늘어난다.
> `filteredSongs(from:)`는 매 렌더 호출되므로 메모·태그까지만 권장.

---

## 2번의 두 번째 원인 — 폴더 브라우저

`.searchable` 수정만으로 부족할 수 있다. `SetlistFolderBrowser`에 구조적 문제가 둘 더 있다.

### 근거

`SetlistListView.swift:165-171` — 폴더 브라우저는 리스트 **위의 형제 뷰**다
(곡 목록의 `TagFilterChipBar`와 같은 배치):

```swift
VStack(spacing: 0) {
    if !rootFolders.isEmpty && !isSelectionMode {
        SetlistFolderBrowser(...)     // 고정
    }
    setlistCardList                   // 스크롤
}
```

**문제 A — 스크롤 제스처 충돌** (`SetlistFolderBrowser.swift:60-69`):

```swift
.contentShape(Rectangle())
.gesture(
    DragGesture(minimumDistance: 24)
        .onEnded { value in
            if value.translation.width > 60 && abs(value.translation.height) < 44 {
                goBack()
            }
        }
)
```

`.contentShape(Rectangle())` + `.gesture(...)`가 **패딩 포함 전 영역**에 걸려 있다.
`.gesture()`는 기본적으로 하위/인접 제스처보다 우선하므로, 이 영역에서 시작한
드래그는 스크롤로 이어지지 않는다. 사용자가 화면 상단을 잡고 목록을 넘기려 하면
아무 일도 안 일어나거나 폴더 뒤로가기가 튄다.

**문제 B — 가변 높이, 스크롤 불가** (`SetlistFolderBrowser.swift:36-49`):

`LazyVGrid`가 `ScrollView` 없이 자연 높이로 펼쳐진다. 폴더가 많으면 헤더가
화면을 잠식하고 **그 안에서는 스크롤도 안 된다**. 곡 목록의 `TagFilterChipBar`는
높이가 고정이라 같은 문제가 없다 — 사용자가 콘티 목록에서만 불편을 느낀 이유다.

### 설계 (세 가지 안)

**안 A — 제스처 범위 축소 + 높이 상한** (최소 변경, 권장)

1. `DragGesture`를 브라우저 전체가 아니라 **breadcrumb 헤더 행에만** 부착
   (`SetlistFolderBrowser.swift:75` `header`). 폴더 카드 영역은 스크롤에 양보.
2. 스크롤과 공존이 필요하면 `.gesture` → `.simultaneousGesture`.
3. 폴더 그리드에 최대 높이(예: 2행)를 주고 초과분은 내부 `ScrollView`로.

**안 B — 브라우저를 List의 첫 섹션으로 이동**

```swift
List {
    Section { SetlistFolderBrowser(...) }
        .listRowInsets(EdgeInsets())
    ForEach(filteredSetlists) { ... }
}
```

폴더 영역이 목록과 **함께** 스크롤된다. 화면을 잠식하지 않고 제스처 충돌도 없다.
단 폴더 경로(breadcrumb)가 스크롤로 사라지므로, 경로만 `Section(header:)`로 빼서
`.listStyle(.plain)` 기본 sticky 동작에 맡기는 조합이 좋다.

**안 C — 폴더를 가로 스크롤 칩으로 축약**

높이를 1행으로 고정. 정보량은 줄지만 목록 영역이 최대로 확보된다.

> **권장: 안 A → 반응 확인 후 필요하면 안 B.**
> 안 B는 "폴더는 항상 위에 고정"이라는 현재 정보 구조를 바꾸는 결정이라
> 사용자 의도 확인이 필요하다. 안 A는 되돌리기 쉽다.

---

## 3. 팀 자료실 곡 추가 정렬

### 근거 — 정렬 기준이 두 화면에서 서로 다르다

**추가 화면** (`AddToTeamPicker.swift:174-175`):

```swift
personalSongs = (try? ctx.fetch(FetchDescriptor<Song>(sortBy: [SortDescriptor(\.title)]))) ?? []
```

→ **제목 오름차순 하드코딩.** 사용자 제어 없음. **검색도 없음**(`songList`은 단순 `List`/`ForEach`).

**자료실 화면** (`TeamContentService.swift:220`):

```swift
func songs(teamID: UUID, folderID: UUID?) -> [TeamSong] {
    let all = (try? context.fetch(FetchDescriptor<TeamSong>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))) ?? []
    return all.filter { $0.teamID == teamID && $0.folderID == folderID }
}
```

→ **최근 수정순 하드코딩.**

제목순으로 골라 추가했는데 자료실에서는 최근 수정순으로 뒤섞인다.
"방금 추가한 곡이 어디 갔지?"가 불만의 실체로 보인다.

### 설계

**1) 기존 `SongSortOption` 재사용** (`Models/Enums/SortOption.swift:13-21`)

7개 케이스 + `localizedName` + `iconName`이 이미 있다. 새 enum을 만들지 말 것.

**2) 정렬 컨트롤 추가 — 두 화면 모두**

- `TeamContentBrowserView`: 툴바에 정렬 Menu (곡/콘티 목록과 동일한 `arrow.up.arrow.down.circle` 패턴)
- `AddToTeamPicker`: 같은 Menu + **`.searchable` 추가**

**3) `@AppStorage`로 영속** — 곡/콘티 목록이 이미 이 패턴
(`SetlistListView`·`IPadSetlistListView` 공용 키, `SongListViewModel`의 `UserDefaults`).
키는 자료실/추가 화면이 **공유**해야 두 화면의 순서가 일치한다:

```
teamLibrarySortOption   // 자료실 + 추가 피커 공용
```

**4) `TeamContentService.songs/setlists`에 정렬 파라미터**

```swift
func songs(teamID: UUID, folderID: UUID?, sort: SongSortOption = .updatedAtDesc) -> [TeamSong]
```

기본값을 현재 동작(`updatedAtDesc`)으로 두면 기존 호출처가 그대로 컴파일된다.

✅ 확인 완료: `TeamSong`에 `createdAt`·`updatedAt`이 모두 있다
(`Models/Team/TeamSong.swift:53-54`). `SongSortOption` 7개 케이스 중 `tempoAsc/Desc`까지
포함해 **전부 그대로 매핑 가능**하다 (`TeamSong.tempo` 존재).

---

## 4. 콘티 곡 → 팀 자료실 (신규)

### 근거 — 현재 push 경로가 없다

팀에 콘텐츠를 넣는 유일한 경로는 **pull 방식**이다
(`TeamContentBrowserView.swift:97-101`):

```
팀 자료실 → "+" → "내 곡/콘티 추가" → AddToTeamPicker
```

그리고 `AddToTeamPicker`는 `Song`과 `Setlist`만 나열한다(`:174-175`).
**콘티 안의 개별 곡(`SetlistItem`)은 애초에 추가 대상이 아니다.** 즉 pull로도 불가능하다.

`TeamContentService.addSong(_ song: Song, toTeam:folderID:)`(`:144`)은 `Song`을
요구하므로 `SetlistItem`을 그대로 넘길 수 없다.

**활용할 자산**: `SetlistItemToSongService.saveAsNewSong(_ item:into:)`가 이미
`SetlistItem → Song` 값 복사(구조·핀·필기·악보·메모)를 구현해 두었다. 단
개인 저장소에 **persist하고 제목에 "수정본" 접미사를 붙인다** → 그대로 재사용하면
원치 않는 개인 곡이 생긴다.

### 설계

**1) 서비스 — `TeamContentService`에 오버로드 신설**

```swift
/// 콘티 곡(SetlistItem)을 팀 자료실에 값 복사로 추가.
/// 개인 저장소에 Song을 만들지 않는다 — 원치 않는 개인 곡 생성 방지.
@discardableResult
func addSong(fromSetlistItem item: SetlistItem, toTeam teamID: UUID, folderID: UUID? = nil) -> TeamSong
```

`addSong(_ song:)`(`:144-166`)과 동일한 필드 매핑을 `SetlistItem` 기준으로 수행:
`title / key / tempo / timeSignature / notes / youtubeLink / sheetMusicImages /
sectionPinsJSON / chordPinsJSON / annotationDataPerImage / annotationCanvasSizesJSON`.
구조는 이미 있는 `sectionsJSON(from: [SetlistItemSection]?)`(`:42`) 오버로드를 쓴다.

- `originPersonalSongID`: `item.originalSong?.id` (연결이 있으면 출처 보존, 없으면 nil)
- 제목: **접미사 없이 `item.title` 그대로.** "수정본"은 개인 라이브러리 승격용 규칙이고,
  팀 자료실에 올릴 때는 콘티에서 쓰던 이름이 맞다.

> 비영속 `Song`을 만들어 기존 `addSong`을 재사용하는 방법도 검토했으나,
> SwiftData에서 컨테이너에 insert되지 않은 `@Model` 객체의 관계 접근은
> 동작이 불명확하다. 필드 매핑을 직접 하는 편이 안전하다.

**2) UI 진입점 — 기존 액션 옆에 배치**

`SetlistSongDetailCard.swift:319`의 "새 곡으로 저장" 바로 아래에 추가한다.
같은 성격(콘티 곡을 밖으로 내보내는 동작)이라 사용자가 찾기 쉽다.

```
콘티 곡 상세 … 메뉴
├─ 새 곡으로 저장           (기존)
└─ 팀 자료실에 추가          (신규)
```

**3) 팀/폴더 선택 시트 — `TeamTargetPicker` 신설**

`AddToTeamPicker`의 역방향이다. 대상이 이미 정해져 있고 **목적지를 고른다**:

```
┌─ 팀 자료실에 추가 ────────┐
│ 팀                        │
│  ○ 새노래 찬양팀           │
│  ● 청년부 워십             │
│ 폴더 (선택)                │
│  ○ 자료실 최상위           │
│  ● 2026 여름수양회         │
│         [취소]  [추가]     │
└──────────────────────────┘
```

- 편집권(`membership.can(.editContent)`)이 있는 팀만 나열
- 폴더는 `TeamContentService.folders(teamID:parentID:)`(`:215`)로 조회
- **편집권 팀이 0개면 메뉴 항목 자체를 숨긴다** (비활성화보다 낫다)

**4) 아키텍처 제약 — 컨테이너가 다르다**

콘티 화면은 **개인 컨테이너**(`MusiconApp.sharedModelContainer`, `.automatic`),
팀은 **저장소 B**(`TeamDataStore.container`, `cloudKitDatabase: .none`)다.
`SetlistSongDetailCard`의 `@Environment(\.modelContext)`는 개인 컨텍스트이므로
팀 조회·쓰기에는 `TeamDataStore.container.mainContext`를 별도로 잡아야 한다.

`SetlistItem`(개인)에서 값을 읽어 `TeamSong`(저장소 B)에 쓰는 **단방향 값 복사**라
두 컨테이너를 섞지 않는다 — 팀 격리 원칙(`TeamDataStore.swift:7` 주석)에 부합한다.

**5) 추가 후 처리 — 기존 패턴 준수**

`TeamSongDetailView`의 구조 편집 반영 로직(`:127-147`)과 동일하게:

```
addSong(fromSetlistItem:) → try context.save()
  → TeamActivityService.log(changeType: .songAdded, ...)
  → TeamSyncService.shared.sync(team:context:)
  → 완료 알럿
```

**6) 스키마 영향: 없음**

`TeamSong`에 새 필드가 필요하지 않다. 저장소 B는 `cloudKitDatabase: .none`이라
애초에 CloudKit 배포와 무관하다.

---

## 권장 진행 순서

| 순서 | 항목 | 이유 |
|---|---|---|
| 1 | `.searchable` placement `.always` (4화면) | 1·2번을 한 번에, 4줄 변경 |
| 2 | 곡 검색 범위에 메모·태그 추가 | 1번 보강, 독립적 |
| 3 | 팀 자료실/추가 피커 정렬 + 검색 통일 | 3번, 기존 enum 재사용 |
| 4 | 폴더 브라우저 제스처·높이 (안 A) | 2번 잔여, 사용자 확인 후 안 B 여부 결정 |
| 5 | 콘티 곡 → 팀 자료실 | 4번, 신규 기능이라 마지막 |

1~3은 저위험. 4는 제스처 동작이라 실기기 확인이 필요하고, 5는 새 화면이 생긴다.

## 확인이 필요한 결정

- **폴더 브라우저**: 위에 고정(안 A) vs 목록과 함께 스크롤(안 B). 정보 구조 변경이라
  사용자 판단 필요.
- **콘티 곡 → 팀 추가 시 제목**: 접미사 없이 그대로(설계안) vs "수정본" 표기 유지.
