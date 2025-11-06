# Musicon 전체 UX 흐름 가이드 (Android 개발용)

## 📱 앱 개요

Musicon은 **찬양/밴드 음악 관리 앱**으로, 다음 핵심 기능을 제공합니다:
- 곡(Song) 관리: 음악 정보, 구조, 악보 저장
- 콘티(Setlist) 관리: 공연 순서 구성 및 악보 통합 보기
- 설정: 섹션 기본값, iCloud 동기화 설정

**핵심 차별점**:
- 곡 구조를 "섹션"(V1, C, B 등)으로 세분화하여 관리
- 콘티에서 원곡을 독립적으로 복제하여 공연별 커스터마이징 가능
- 악보 페이지 넘김 최적화 (전체 화면, 페이지 인디케이터)

---

## 🏗️ 앱 구조 및 네비게이션

### 1. 진입점 (RootView)

#### iPhone 레이아웃
```
TabView (하단 탭바)
├── 곡 목록 (SongListView) - 아이콘: music.note
├── 콘티 목록 (SetlistListView) - 아이콘: music.note.list
└── 설정 (SettingsView) - 아이콘: gearshape
```

#### iPad 레이아웃
```
NavigationSplitView (좌측 사이드바 + 우측 상세)
├── 사이드바 (SidebarView)
│   ├── 곡 목록 선택
│   ├── 콘티 목록 선택
│   └── 설정 버튼 (우측 상단)
└── 상세 영역 (Detail)
    ├── SongListContentView (곡 목록 선택 시)
    ├── SetlistListContentView (콘티 목록 선택 시)
    └── ContentPlaceholderView (미선택 시 플레이스홀더)
```

**주요 차이점**:
- iPhone: 하단 탭바로 전환, 전체 화면 활용
- iPad: 좌우 분할 뷰, 우측에 설정 버튼, 큰 여백(Spacing.xxl)

---

## 📚 곡(Song) 기능 상세 UX 흐름

### 2-1. 곡 목록 화면 (SongListView)

#### 레이아웃
```
NavigationStack
├── 네비게이션 바
│   ├── 타이틀: "곡 목록"
│   ├── 좌측: 필터 버튼 (line.3.horizontal.decrease.circle)
│   └── 우측: 추가 버튼 (plus.circle)
├── 검색 바 (searchable)
└── 리스트/빈 상태
    ├── List (곡이 있을 때)
    │   └── ForEach(곡) → SongRowView
    │       ├── 제목 (titleSmall)
    │       └── 배지 (HStack)
    │           ├── 코드 (C, D, Eb 등) - 파란색
    │           ├── 템포 (120 BPM) - 초록색
    │           └── 박자 (4/4) - 주황색
    └── 빈 상태 (곡이 없을 때)
        ├── 아이콘: music.note (60pt)
        ├── 제목: "등록된 곡이 없습니다"
        └── 설명: "오른쪽 상단 + 버튼을 눌러..."
```

#### 인터랙션
1. **검색**:
   - 실시간 필터링: 제목, 코드, 템포, 박자로 검색
   - 검색어 입력 시 즉시 리스트 업데이트

2. **필터**:
   - 버튼 클릭 → 필터 시트 (SongFilterView) 표시
   - 활성 필터가 있으면 버튼 아이콘이 filled로 변경
   - 필터 항목:
     ```
     Form
     ├── 코드 필터 (다중 선택 Toggle)
     ├── 템포 필터 (최소/최대 TextField)
     └── 박자 필터 (다중 선택 Toggle)
     ```
   - 하단 버튼: 취소, 초기화, 적용

3. **곡 행 클릭**:
   - NavigationLink로 SongDetailView로 이동
   - Swipe Actions:
     - 좌측 스와이프 → 삭제 버튼 (빨간색)
     - 삭제 클릭 → 확인 Alert 표시

4. **추가 버튼 (+)**:
   - Sheet으로 CreateSongView 표시

#### 필터링 로직
```kotlin
// Android 구현 참고
fun filteredSongs(): List<Song> {
    var result = allSongs

    // 검색
    if (searchText.isNotEmpty()) {
        result = result.filter {
            it.title.contains(searchText, ignoreCase = true) ||
            it.key?.contains(searchText, ignoreCase = true) == true ||
            // ...
        }
    }

    // 코드 필터
    if (selectedKeys.isNotEmpty()) {
        result = result.filter { it.key in selectedKeys }
    }

    // 템포 범위 필터
    if (minTempo != null) {
        result = result.filter { it.tempo >= minTempo }
    }
    // ...
}
```

---

### 2-2. 곡 추가 화면 (CreateSongView)

#### 레이아웃
```
NavigationStack
├── 네비게이션 바
│   ├── 타이틀: "곡 추가"
│   ├── 좌측: 취소 버튼
│   └── 우측: 추가 버튼 (비활성화: 제목 비어있을 때)
└── ScrollView
    ├── 기본 정보 섹션
    │   ├── 라벨: "기본 정보"
    │   └── TextField: 제목 입력
    │
    ├── Divider
    │
    ├── 음악 정보 섹션
    │   ├── 라벨: "음악 정보"
    │   └── HStack (120pt 높이)
    │       ├── 코드 Picker (Wheel 스타일)
    │       ├── 템포 Picker (40-200 BPM)
    │       └── 박자 Picker (4/4, 3/4, 6/8 등)
    │
    ├── Divider
    │
    ├── 곡 구조 섹션 ⭐
    │   ├── HStack
    │   │   ├── 라벨: "곡 구조"
    │   │   └── 빠른 추가 버튼 (수평 스크롤)
    │   │       ├── V 버튼 (Verse)
    │   │       ├── C 버튼 (Chorus)
    │   │       ├── P 버튼 (Pre-Chorus)
    │   │       ├── B 버튼 (Bridge)
    │   │       ├── I 버튼 (Intro)
    │   │       ├── O 버튼 (Outro)
    │   │       ├── Inst 버튼 (Instrumental)
    │   │       └── ✏️ 버튼 (Custom)
    │   │
    │   └── 섹션 표시 (FlowLayout)
    │       └── ForEach(섹션)
    │           ├── 섹션 버튼 (클릭 → 편집)
    │           ├── X 버튼 (삭제)
    │           └── → 화살표 (다음 섹션 있을 때)
    │
    ├── Divider
    │
    ├── 악보 섹션
    │   ├── 라벨: "악보"
    │   ├── 이미지 리스트 (수평 스크롤, 최대 10장)
    │   └── 추가 버튼
    │       └── ConfirmationDialog
    │           ├── 사진 라이브러리에서 선택
    │           └── 파일에서 선택
    │
    ├── Divider
    │
    └── 메모 섹션
        ├── 라벨: "메모"
        └── TextEditor (최소 100pt 높이)
```

#### 핵심 인터랙션: 곡 구조 편집 ⭐

**1. 빠른 추가 (Quick Add)**
```
사용자가 "V" 버튼 클릭
↓
자동으로 TempSection 생성
├── type: .verse
├── order: 현재 섹션 개수
├── customLabel: nil (기본값)
└── customName: nil
↓
섹션 리스트에 표시: "V"
```

**2. 커스텀 섹션 추가 (✏️ 버튼)**
```
✏️ 버튼 클릭
↓
CreateSectionView Sheet 표시
├── 커스텀 이름 입력 (예: "Special")
├── 라벨 입력 (예: "1")
└── 미리보기: "Special1"
↓
추가 버튼 클릭
↓
TempSection 생성
├── type: .custom
├── customName: "Special"
└── customLabel: "1"
↓
섹션 리스트에 표시: "Special1"
```

**3. 섹션 편집**
```
섹션 버튼 클릭
↓
EditTempSectionView Sheet 표시
├── 타입 변경 Picker (V, C, P, B, I, O, Inst, Custom)
├── 커스텀 이름 (Custom 타입일 때만)
├── 라벨 입력 (숫자)
└── 미리보기
↓
완료 버튼 클릭
↓
섹션 업데이트
```

**4. 섹션 삭제**
```
X 버튼 클릭
↓
삭제 확인 Alert
↓
확인 클릭
↓
섹션 제거 + 순서 재정렬
```

**5. 섹션 표시 로직**
```kotlin
// Android 구현 참고
fun displayLabel(section: TempSection): String {
    // 1. customName이 있으면 우선 사용
    if (section.customName.isNotEmpty()) {
        return if (section.customLabel.isNotEmpty()) {
            "${section.customName}${section.customLabel}" // "Special1"
        } else {
            section.customName // "Special"
        }
    }

    // 2. customName이 없으면 기본 타입 이름 사용
    val baseName = section.type.rawValue // "V", "C", "B" 등
    return if (section.customLabel.isNotEmpty()) {
        "$baseName${section.customLabel}" // "V1", "C2"
    } else {
        baseName // "V", "C"
    }
}
```

#### 저장 프로세스
```
추가 버튼 클릭
↓
1. 제목 검증 (비어있으면 Alert)
↓
2. Song 객체 생성
├── title, key, tempo, timeSignature 설정
├── 섹션 복사 (TempSection → SongSection)
├── 악보 이미지 복사
└── 메모 저장
↓
3. ModelContext에 insert
↓
4. dismiss() - 화면 닫기
```

---

### 2-3. 곡 상세 화면 (SongDetailView)

#### 레이아웃 (편집 모드 OFF)

**iPhone 레이아웃**
```
NavigationStack
├── 네비게이션 바
│   ├── 타이틀: 곡 제목
│   └── 우측: 편집 버튼
└── ScrollView
    ├── 곡 정보 섹션 (SongInfoSection)
    │   ├── 음악 정보 카드
    │   │   ├── 코드: C (배지)
    │   │   ├── 템포: 120 BPM (배지)
    │   │   └── 박자: 4/4 (배지)
    │   └── 메모 (있을 때만)
    │
    ├── Divider
    │
    ├── 곡 구조 섹션 (SongStructureSection)
    │   └── FlowLayout
    │       └── ForEach(섹션)
    │           ├── 섹션 칩 (V1, C, B 등)
    │           └── → 화살표
    │
    ├── Divider
    │
    └── 악보 섹션 (SheetMusicSection)
        └── 수평 스크롤 (420pt 높이)
            └── ForEach(이미지)
                └── 이미지 (클릭 → 전체화면)
```

**iPad 레이아웃**
```
ScrollView (여백: xxl)
├── 곡 정보 섹션 (동일)
├── Divider
├── 곡 구조 섹션 (동일)
├── Divider
└── 악보 섹션 (700pt 높이로 크게 표시)
```

#### 레이아웃 (편집 모드 ON)

```
ScrollView
├── 곡 정보 편집 (SongInfoSection isEditing=true)
│   ├── 코드 Picker
│   ├── 템포 Picker
│   ├── 박자 Picker
│   └── 메모 TextEditor
│
├── Divider
│
├── 곡 구조 편집 (SongStructureSection isEditing=true)
│   ├── 빠른 추가 버튼 (수평 스크롤)
│   └── 섹션 리스트
│       └── ForEach(섹션)
│           ├── 섹션 버튼 (클릭 → 편집 Sheet)
│           └── X 버튼 (삭제)
│
├── Divider
│
└── 악보 편집 (SheetMusicSection)
    ├── 이미지 리스트
    └── 추가/삭제 버튼
```

#### 편집 모드 인터랙션

**1. 편집 버튼 토글**
```
편집 버튼 클릭
↓
isEditing 상태 토글 (애니메이션)
↓
모든 섹션이 편집 모드로 전환
├── Picker 활성화
├── TextEditor 활성화
└── 섹션 추가/삭제 버튼 표시
↓
완료 버튼 클릭
↓
변경사항 자동 저장 (SwiftData)
↓
isEditing = false
```

**2. 곡 구조 편집**
- 생성 화면과 동일한 UX
- 섹션 추가, 편집, 삭제 가능
- 변경사항 즉시 반영

**3. 악보 편집**
- 이미지 추가 (사진/파일)
- X 버튼으로 개별 삭제
- 최대 10장 제한

---

## 🎵 콘티(Setlist) 기능 상세 UX 흐름

### 3-1. 콘티 목록 화면 (SetlistListView)

#### 레이아웃
```
NavigationStack
├── 네비게이션 바
│   ├── 타이틀: "콘티 목록"
│   ├── 좌측: 필터 버튼
│   └── 우측: 추가 버튼
├── 검색 바
└── List
    └── ForEach(콘티) → SetlistRowView
        ├── 제목 (titleSmall)
        └── HStack
            ├── 곡 개수 아이콘 + 텍스트
            └── 공연 날짜 (있을 때만)
```

#### 필터 기능 (SetlistFilterView)
```
Form
├── 날짜 범위 필터
│   ├── 시작 날짜 DatePicker
│   └── 종료 날짜 DatePicker
└── 곡 개수 필터
    ├── 최소 곡 개수 TextField
    └── 최대 곡 개수 TextField
```

---

### 3-2. 콘티 추가 화면 (CreateSetlistView)

#### 레이아웃
```
NavigationStack
├── 네비게이션 바
│   ├── 타이틀: "콘티 추가"
│   ├── 좌측: 취소
│   └── 우측: 추가 (제목 필수)
└── Form
    ├── 기본 정보
    │   └── TextField: 제목
    ├── 공연 정보
    │   ├── Toggle: 공연 날짜 설정
    │   └── DatePicker (Toggle ON일 때)
    └── 메모
        └── TextEditor
```

#### 저장 프로세스
```
추가 버튼 클릭
↓
Setlist 객체 생성 (빈 items)
↓
ModelContext에 insert
↓
dismiss()
↓
SetlistDetailView로 네비게이션
```

---

### 3-3. 콘티 상세 화면 (SetlistDetailView) ⭐⭐⭐

**가장 복잡하고 중요한 화면**

#### 모드별 레이아웃

**1. 편집 모드 (isEditing = true)**
```
List
├── 콘티 정보 섹션 (SetlistInfoSection)
│   ├── 제목 TextField
│   ├── 공연 날짜 Toggle + DatePicker
│   └── 메모 TextEditor
│
├── Divider
│
├── "곡 목록" 헤더
│
├── 곡 리스트 (드래그 가능)
│   └── ForEach(곡) → SetlistSongSimpleCard
│       ├── 순서 번호 (1, 2, 3...)
│       ├── 곡 제목
│       ├── 음악 정보 (코드, 템포, 박자)
│       └── 삭제 버튼
│   .onMove() - 드래그 앤 드롭으로 순서 변경
│
└── 곡 추가 버튼
```

**2. 일반 모드 - 빈 상태 (isEditing = false, 곡 없음)**
```
VStack (수직 중앙 정렬)
├── 콘티 정보 섹션 (읽기 전용)
├── Divider
├── "곡 목록" 헤더
├── 빈 상태 표시
│   ├── 아이콘: music.note.list
│   ├── "곡이 없습니다"
│   └── "곡 추가 버튼을 눌러..."
└── 곡 추가 버튼
```

**3. 일반 모드 - 곡 있음 (isEditing = false, 곡 1개 이상)** ⭐⭐⭐
```
ZStack
├── TabView (페이지 스타일)
│   └── ForEach(곡) → ScrollView
│       └── VStack
│           ├── 콘티 정보 섹션 (각 페이지마다 표시)
│           ├── Divider
│           ├── "곡 목록" 헤더
│           └── SetlistSongDetailCard
│               ├── 순서 번호 + 제목
│               ├── 음악 정보 배지
│               ├── 곡 구조 (FlowLayout)
│               └── 악보 (수평 스크롤)
│                   └── 악보 이미지 (큰 크기)
│
└── 커스텀 페이지 인디케이터 (하단 중앙)
    └── HStack (검은 반투명 배경)
        └── ForEach(곡 개수) → Circle
            ├── 현재 페이지: 흰색
            └── 다른 페이지: 흰색 50% 투명도
```

#### 핵심 인터랙션

**1. 페이지 네비게이션 (일반 모드)**
```
좌우 스와이프
↓
TabView가 페이지 전환
↓
currentSongIndex 업데이트
↓
페이지 인디케이터 표시 (2초 후 자동 숨김)
```

**2. 페이지 인디케이터 로직**
```kotlin
// Android 구현 참고
fun showIndicatorTemporarily() {
    // 기존 타이머 취소
    hideTask?.cancel()

    // 인디케이터 표시 (애니메이션)
    showPageIndicator = true

    // 2초 후 숨기기
    hideTask = launch {
        delay(2000)
        if (!isCancelled) {
            showPageIndicator = false // 애니메이션
        }
    }
}
```

**3. 곡 추가 (AddSongToSetlistView Sheet)**
```
Sheet 표시
├── 검색 가능한 곡 목록
└── ForEach(곡)
    └── 행 클릭
        ↓
        SetlistItem 생성 (원곡 복제)
        ├── order: 현재 아이템 개수
        ├── originalSong: 원곡 참조
        ├── title: 원곡 제목 복사
        ├── key, tempo, timeSignature: 원곡 정보 복사
        ├── sheetMusicImages: 원곡 악보 복사
        └── sections: 원곡 섹션 복사 (SetlistItemSection)
        ↓
        ModelContext에 insert
        ↓
        Sheet 닫기
```

**4. 곡 순서 변경 (편집 모드)**
```
곡 행 드래그
↓
.onMove(from, to) 호출
↓
1. 내부 배열 순서 변경
2. 각 아이템의 order 속성 업데이트
3. setlist.updatedAt 갱신
↓
SwiftData 자동 저장
```

**5. 곡 삭제**
```
편집 모드에서 삭제 버튼 클릭
↓
SetlistItem 삭제
├── setlist.items에서 제거
├── ModelContext.delete(item)
└── 순서 재정렬
↓
setlist.updatedAt 갱신
```

**6. PDF 내보내기 (공유 버튼)**
```
공유 버튼 클릭
↓
로딩 오버레이 표시
↓
백그라운드 스레드에서 PDF 생성
├── SetlistPDFRenderer.generatePDF()
└── A4 사이즈, 각 곡마다 페이지 생성
    ├── 콘티 정보 (첫 페이지)
    ├── 곡 정보 (순서, 제목, 음악 정보)
    ├── 곡 구조
    └── 악보 이미지
↓
PDF 생성 완료
↓
로딩 오버레이 숨김
↓
ShareSheet 표시
├── 시스템 공유 UI
└── 저장, 메일, 메시지 등 선택 가능
↓
앱 리뷰 요청 트리거 (AppReviewManager)
```

---

### 3-4. 악보 전체 화면 (SetlistSheetMusicView) ⭐

#### 레이아웃
```
ZStack
├── TabView (페이지 스타일, 전체 화면)
│   └── ForEach(모든 악보 이미지)
│       └── ZoomableScrollView
│           └── 이미지 (pinch zoom 지원)
│
└── 페이지 인디케이터 (하단)
    ├── 현재 페이지 / 전체 페이지
    └── 곡 제목 (현재 악보가 속한 곡)
```

#### 인터랙션
```
악보 보기 버튼 클릭
↓
iPad: fullScreenCover 표시
iPhone: sheet(large detent) 표시
↓
모든 곡의 악보를 평면화하여 순서대로 표시
├── 곡1 악보1, 악보2
├── 곡2 악보1, 악보2, 악보3
└── ...
↓
좌우 스와이프로 페이지 넘김
↓
Pinch Zoom 지원 (확대/축소)
↓
완료 버튼 클릭 → 닫기
```

**악보 평면화 로직**
```kotlin
// Android 구현 참고
data class SheetMusicPage(
    val songIndex: Int,
    val imageData: ByteArray,
    val songTitle: String
)

fun flattenSheetMusic(setlist: Setlist): List<SheetMusicPage> {
    val pages = mutableListOf<SheetMusicPage>()

    setlist.items.forEachIndexed { index, item ->
        item.sheetMusicImages.forEach { imageData ->
            pages.add(SheetMusicPage(
                songIndex = index,
                imageData = imageData,
                songTitle = item.title
            ))
        }
    }

    return pages
}
```

---

## ⚙️ 설정(Settings) 기능

### 4-1. 설정 메인 화면 (SettingsView)

#### 레이아웃
```
NavigationStack
└── List
    ├── 섹션 관리 Section
    │   └── NavigationLink → DefaultSectionSettingsView
    │       ├── 아이콘: music.note.list (금색)
    │       ├── 제목: "섹션 관리"
    │       └── 설명: "기본 섹션 설정 관리"
    │   Footer: "V, C, B 등 기본 섹션의 버튼 텍스트와..."
    │
    ├── iCloud 동기화 Section
    │   └── Button
    │       ├── "iCloud 동기화"
    │       ├── 상태 아이콘 (available/unavailable/error)
    │       └── 우측 화살표
    │   Footer: 계정 상태 메시지
    │
    ├── 앱 정보 Section
    │   └── HStack
    │       ├── "앱 버전"
    │       └── "1.2.0"
    │
    └── 지원 Section
        ├── 이메일 문의 Button
        └── App Store 리뷰 작성 Button
```

---

### 4-2. 섹션 관리 화면 (DefaultSectionSettingsView)

#### 레이아웃
```
NavigationStack
├── 네비게이션 바
│   ├── 타이틀: "섹션 관리"
│   ├── 좌측: EditButton (커스텀 섹션 있을 때만)
│   └── 우측: 완료 버튼
└── List
    ├── 섹션 관리 Section
    │   ├── 기본 섹션 목록
    │   │   └── ForEach(V, C, P, B, I, O, Inst)
    │   │       └── Button → EditSectionTypeView
    │   │           ├── 색상 원 (섹션 타입별 색상)
    │   │           ├── 타입 이름 (예: "Verse")
    │   │           └── 설정 정보
    │   │               ├── "버튼: V"
    │   │               └── "생성: Verse1"
    │   │
    │   └── 커스텀 섹션 목록 (있을 경우)
    │       └── ForEach(커스텀 섹션)
    │           └── Button → EditCustomSectionTypeView
    │               ├── 색상 원
    │               ├── 커스텀 이름
    │               └── "커스텀 섹션" 라벨
    │           .onDelete() - 삭제 가능
    │           .onMove() - 순서 변경 가능
    │
    └── 초기화 Section
        └── Button (destructive)
            ├── 아이콘: arrow.counterclockwise
            └── "기본 섹션 초기화"
```

#### 핵심 개념: 기본 섹션 커스터마이제이션 ⭐

**1. 기본 섹션 설정 시스템**
```
각 섹션 타입마다 2가지 설정 가능:
├── buttonText: 버튼에 표시될 텍스트
│   예: V → V, Verse, 절 등으로 변경 가능
│
└── defaultNumber: 생성 시 기본 번호
    예: 1 → V1, 2 → V2, 3 → V3

설정 저장:
- SectionDefault 모델에 저장
- SectionDefaultsManager로 관리
- 곡/콘티 생성 시 이 설정을 참조
```

**2. 설정 적용 흐름**
```
사용자가 Verse 섹션 설정 변경
├── buttonText: "절"
└── defaultNumber: 1

↓

곡 추가 화면의 빠른 추가 버튼에 "절" 표시

↓

"절" 버튼 클릭 시 자동으로 "절1" 섹션 생성
```

**3. 섹션 편집 화면 (EditSectionTypeView)**
```
NavigationStack
└── Form
    ├── 버튼 텍스트 Section
    │   └── TextField
    │       ├── 기본값: 타입의 rawValue (예: V)
    │       └── 플레이스홀더: "버튼에 표시될 텍스트"
    │
    ├── 기본 번호 Section
    │   └── TextField (숫자 키패드)
    │       ├── 기본값: 1
    │       └── 플레이스홀더: "생성 시 기본 번호"
    │
    └── 미리보기 Section
        └── HStack
            ├── "버튼:" + [버튼 텍스트]
            └── "생성:" + [버튼 텍스트 + 기본 번호]
```

**4. 초기화 기능**
```
"기본 섹션 초기화" 버튼 클릭
↓
확인 Alert 표시
├── 제목: "기본 섹션 초기화"
├── 메시지: "모든 기본 섹션의 커스터마이제이션이..."
├── 취소 버튼
└── 초기화 버튼 (destructive)
↓
초기화 실행 (SectionDefaultsManager.resetAllDefaults)
├── 모든 SectionDefault 삭제
└── 기본값으로 복원
```

---

## 📊 데이터 모델 관계도

```
┌─────────────────┐
│ Song            │
├─────────────────┤
│ - id: UUID      │
│ - title         │
│ - key           │
│ - tempo         │
│ - timeSignature │
│ - notes         │
│ - sheetMusicImages: [Data] │
└─────────────────┘
        │
        │ 1:N (cascade delete)
        ↓
┌─────────────────┐
│ SongSection     │
├─────────────────┤
│ - id: UUID      │
│ - type: SectionType │
│ - order         │
│ - customLabel   │
│ - customName    │
└─────────────────┘

┌─────────────────┐
│ Setlist         │
├─────────────────┤
│ - id: UUID      │
│ - title         │
│ - performanceDate │
│ - notes         │
└─────────────────┘
        │
        │ 1:N (cascade delete)
        ↓
┌─────────────────┐
│ SetlistItem     │ ← originalSong 참조 (옵셔널)
├─────────────────┤
│ - id: UUID      │
│ - order         │
│ - title (복제)  │
│ - key (복제)    │
│ - tempo (복제)  │
│ - timeSignature (복제) │
│ - notes (독립)  │
│ - sheetMusicImages (복제) │
└─────────────────┘
        │
        │ 1:N (cascade delete)
        ↓
┌─────────────────┐
│ SetlistItemSection │
├─────────────────┤
│ - id: UUID      │
│ - type: SectionType │
│ - order         │
│ - customLabel   │
│ - customName    │
└─────────────────┘

┌─────────────────┐
│ SectionDefault  │
├─────────────────┤
│ - id: UUID      │
│ - sectionType   │
│ - buttonText    │
│ - defaultNumber │
└─────────────────┘

┌─────────────────┐
│ CustomSectionType │
├─────────────────┤
│ - id: UUID      │
│ - name          │
│ - color         │
│ - order         │
└─────────────────┘
```

**핵심 설계 특징**:
1. **독립성**: SetlistItem은 원곡(Song)의 복제본으로, 콘티별로 독립적 수정 가능
2. **참조**: originalSong은 옵셔널 참조로, 원곡 삭제 시에도 콘티 아이템 유지
3. **Cascade Delete**:
   - Song 삭제 → SongSection 자동 삭제
   - Setlist 삭제 → SetlistItem 자동 삭제
   - SetlistItem 삭제 → SetlistItemSection 자동 삭제

---

## 🎨 디자인 시스템

### 색상 팔레트
```kotlin
// Android 구현 참고 (colors.xml)
<color name="accentGold">#D4AF37</color>
<color name="textPrimary">#000000</color>
<color name="textSecondary">#666666</color>
<color name="textTertiary">#999999</color>
<color name="backgroundPrimary">#FFFFFF</color>
<color name="backgroundSecondary">#F5F5F5</color>

// 섹션 타입별 색상
<color name="sectionVerse">#3399CC</color>     // 진한 하늘색
<color name="sectionChorus">#E6B833</color>    // 진한 노랑
<color name="sectionPreChorus">#E64D80</color> // 진한 핑크
<color name="sectionBridge">#E68033</color>    // 진한 주황
<color name="sectionIntro">#3366E6</color>     // 진한 파랑
<color name="sectionOutro">#33B366</color>     // 진한 초록
<color name="sectionInstrumental">#9933CC</color> // 진한 보라
<color name="sectionCustom">#808080</color>    // 진한 회색

// 배지 색상
<color name="codeBlue">#3399CC</color>
<color name="tempoGreen">#33B366</color>
<color name="signatureOrange">#E68033</color>
```

### 타이포그래피
```kotlin
// Typography.kt
val titleLarge = TextStyle(fontSize = 34.sp, fontWeight = FontWeight.Bold)
val titleMedium = TextStyle(fontSize = 28.sp, fontWeight = FontWeight.Bold)
val titleSmall = TextStyle(fontSize = 22.sp, fontWeight = FontWeight.Bold)

val bodyLarge = TextStyle(fontSize = 17.sp, fontWeight = FontWeight.Regular)
val bodyMedium = TextStyle(fontSize = 15.sp, fontWeight = FontWeight.Regular)

val labelLarge = TextStyle(fontSize = 14.sp, fontWeight = FontWeight.Regular)
val labelMedium = TextStyle(fontSize = 12.sp, fontWeight = FontWeight.Regular)
val labelSmall = TextStyle(fontSize = 11.sp, fontWeight = FontWeight.Regular)
```

### 간격 시스템
```kotlin
// Dimens.kt
object Spacing {
    val xs = 4.dp
    val sm = 8.dp
    val md = 12.dp
    val lg = 16.dp
    val xl = 24.dp
    val xxl = 32.dp
}

object CornerRadius {
    val small = 4.dp
    val medium = 8.dp
    val large = 12.dp
}
```

---

## 🔄 애니메이션 및 전환

### 주요 애니메이션
```kotlin
// 1. 리스트 아이템 추가/삭제
.transition(.opacity.combined(with: .move(edge: .trailing)))
.animation(.easeInOut(duration: 0.3), value: items.count)

// 2. 편집 모드 전환
withAnimation(.easeInOut(duration: 0.3)) {
    isEditing.toggle()
}

// 3. 페이지 인디케이터 표시/숨김
withAnimation {
    showPageIndicator = true
}

// 4. 드래그 앤 드롭 순서 변경
withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
    moveItem(from: from, to: to)
}

// 5. 로딩 오버레이
.animation(.easeInOut(duration: 0.2), value: isExportingPDF)
```

---

## 🌐 로컬라이제이션

### 다국어 지원
- **한국어(ko)**: 기본 언어
- **영어(en)**: 2차 지원

### 주요 문자열 카테고리
```
LocalizedString enum:
├── 탭 (tabSongs, tabSetlists, tabSettings)
├── 네비게이션 (navLibrary, navStart)
├── 곡 (songsTitle, songsAdd, songsEmpty...)
├── 콘티 (setlistsTitle, setlistsAdd...)
├── 섹션 (sectionVerse, sectionChorus...)
├── 음악 정보 (musicKey, musicTempo...)
├── 액션 (actionAdd, actionEdit, actionDelete...)
├── Alert (alertDeleteSongTitle...)
└── 접근성 (a11ySongAdd, a11ySongAddHint...)
```

---

## ♿️ 접근성 (Accessibility)

### VoiceOver 지원
```kotlin
// 곡 행
SongRowView
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Amazing Grace, 코드: C, 템포: 120 BPM, 박자: 4/4")
    .accessibilityAddTraits(.isButton)
    .accessibilityHint("곡 상세 정보를 보려면 두 번 탭하세요")

// 버튼
Button("+") { }
    .accessibilityLabel("곡 추가")
    .accessibilityHint("새로운 곡을 추가하려면 두 번 탭하세요")
```

### Dynamic Type 지원
- 모든 텍스트는 시스템 폰트 크기 설정 반영
- 레이아웃은 텍스트 크기에 따라 자동 조정

---

## 📱 반응형 디자인

### iPhone vs iPad 차이점

#### 레이아웃
```kotlin
// Device detection
object DeviceType {
    val isIPad = UIDevice.current.userInterfaceIdiom == .pad
}

// Spacing
val padding = if (DeviceType.isIPad) Spacing.xxl else Spacing.lg

// Navigation
if (DeviceType.isIPad) {
    NavigationSplitView { /* ... */ }
} else {
    TabView { /* ... */ }
}
```

#### 화면별 차이
| 화면 | iPhone | iPad |
|------|--------|------|
| 네비게이션 | TabView (하단) | SplitView (좌측) |
| 여백 | Spacing.lg (16pt) | Spacing.xxl (32pt) |
| 네비게이션 바 | .large | .inline |
| 악보 높이 | 420pt | 700pt |
| 악보 전체 화면 | sheet(.large) | fullScreenCover |
| 설정 접근 | TabView 탭 | Sidebar 우측 버튼 |

---

## 🔐 iCloud 동기화

### CloudKit 통합
```kotlin
// CloudKitManager
class CloudKitManager {
    enum AccountStatus {
        case available
        case noAccount
        case restricted
        case couldNotDetermine
        case temporarilyUnavailable
    }

    func checkAccountStatus() async
    fun openSettings() // 설정 앱으로 이동
    fun statusDescription(AccountStatus) -> String
    func statusIcon(AccountStatus) -> String
    func statusColor(AccountStatus) -> Color
    fun userMessage(AccountStatus) -> String
}
```

### 동기화 동작
- SwiftData + CloudKit 자동 동기화
- 변경사항 자동 업로드
- 다른 기기에서 자동 다운로드
- 충돌 해결 자동 처리

---

## 🎯 핵심 UX 원칙

### 1. 단순함
- 불필요한 단계 최소화
- 명확한 정보 계층
- 즉각적인 피드백

### 2. 일관성
- 동일한 패턴 반복 사용
- 일관된 색상 및 타이포그래피
- 예측 가능한 동작

### 3. 효율성
- 빠른 곡/콘티 추가 (빠른 추가 버튼)
- 드래그 앤 드롭 순서 변경
- 스와이프 제스처 삭제

### 4. 안전성
- 중요한 작업 전 확인 Alert
- Cascade Delete로 데이터 정합성 유지
- 독립적인 콘티 아이템 (원곡 삭제 영향 없음)

### 5. 접근성
- VoiceOver 완벽 지원
- Dynamic Type 지원
- 명확한 레이블 및 힌트

---

## 🚀 성능 최적화

### 이미지 처리
```kotlin
// 압축
fun addSheetMusicImage(image: UIImage) {
    val data = image.jpegData(compressionQuality = 0.8) // 80% 품질
    sheetMusicImages.append(data)
}

// 제한
val MAX_SHEET_MUSIC_IMAGES = 10
```

### PDF 생성
```kotlin
// 백그라운드 스레드
Task.detached(priority = .userInitiated) {
    pdfRenderer.generatePDF()
}

// 로딩 UI 표시
isExportingPDF = true
```

### 리스트 최적화
```kotlin
// LazyLoading (SwiftUI 기본)
List {
    ForEach(items) { item in
        // Only renders visible items
    }
}
```

---

## 📝 Android 구현 시 주의사항

### 1. 네비게이션
```kotlin
// Jetpack Compose Navigation
NavHost(navController, startDestination = "songs") {
    composable("songs") { SongListScreen() }
    composable("song/{songId}") { backStackEntry ->
        val songId = backStackEntry.arguments?.getString("songId")
        SongDetailScreen(songId)
    }
    // ...
}
```

### 2. 데이터베이스
```kotlin
// Room Database
@Entity
data class Song(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val title: String,
    val key: String?,
    // ...
)

@Dao
interface SongDao {
    @Query("SELECT * FROM song ORDER BY createdAt DESC")
    fun getAllSongs(): Flow<List<Song>>

    @Insert
    suspend fun insert(song: Song)
    // ...
}
```

### 3. 이미지 저장
```kotlin
// Byte Array로 저장
@Entity
data class Song(
    // ...
    @TypeConverters(ByteArrayListConverter::class)
    val sheetMusicImages: List<ByteArray> = emptyList()
)

class ByteArrayListConverter {
    @TypeConverter
    fun fromList(value: List<ByteArray>): String {
        // Serialize to Base64 string
    }

    @TypeConverter
    fun toList(value: String): List<ByteArray> {
        // Deserialize from Base64 string
    }
}
```

### 4. PDF 생성
```kotlin
// iText 또는 Android PdfDocument
val document = PdfDocument()
val pageInfo = PdfDocument.PageInfo.Builder(595, 842, 1).create() // A4
val page = document.startPage(pageInfo)

// Draw content
val canvas = page.canvas
canvas.drawText(setlist.title, x, y, paint)
// ...

document.finishPage(page)
document.writeTo(FileOutputStream(file))
document.close()
```

### 5. 공유 기능
```kotlin
// Android Share Sheet
val intent = Intent(Intent.ACTION_SEND).apply {
    type = "application/pdf"
    putExtra(Intent.EXTRA_STREAM, pdfUri)
    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
}
startActivity(Intent.createChooser(intent, "공유"))
```

---

## 🎬 사용자 시나리오 예시

### 시나리오 1: 새로운 곡 추가
```
1. 곡 목록 화면에서 + 버튼 탭
2. 제목 입력: "Amazing Grace"
3. 음악 정보 설정: C, 120 BPM, 4/4
4. 곡 구조 추가:
   - I 버튼 탭 → "I" 섹션 추가
   - V 버튼 3번 탭 → "V", "V", "V" 섹션 추가
   - V 섹션 클릭 → 라벨 "1" 입력 → "V1"로 변경
   - 두 번째 V 섹션 클릭 → 라벨 "2" 입력 → "V2"로 변경
   - 세 번째 V 섹션 클릭 → 라벨 "3" 입력 → "V3"로 변경
   - C 버튼 2번 탭 → "C", "C" 섹션 추가
   - 첫 번째 C 섹션 클릭 → 라벨 "1" 입력 → "C1"로 변경
   - 두 번째 C 섹션 클릭 → 라벨 "2" 입력 → "C2"로 변경
   - O 버튼 탭 → "O" 섹션 추가
   - 결과: I → V1 → C1 → V2 → C2 → V3 → C1 → O
5. 악보 추가:
   - 악보 추가 버튼 탭
   - "사진 라이브러리에서 선택" 탭
   - 악보 이미지 3장 선택
6. 메모 입력: "느린 템포로 연주"
7. 추가 버튼 탭
8. 곡 목록에 "Amazing Grace" 추가됨
```

### 시나리오 2: 콘티 구성 및 공연
```
1. 콘티 목록 화면에서 + 버튼 탭
2. 제목 입력: "주일 예배"
3. 공연 날짜 설정: 2024-01-14
4. 추가 버튼 탭
5. 콘티 상세 화면으로 이동
6. 편집 버튼 탭
7. 곡 추가 버튼 탭
8. "Amazing Grace" 선택 → 1번 곡으로 추가
9. "How Great Thou Art" 선택 → 2번 곡으로 추가
10. "10,000 Reasons" 선택 → 3번 곡으로 추가
11. 드래그 앤 드롭으로 순서 변경: 3번 곡을 1번으로
12. 완료 버튼 탭 (편집 모드 종료)
13. 공연 시작:
    - 1번 곡(10,000 Reasons) 악보 표시
    - 좌측 스와이프 → 2번 곡(Amazing Grace)
    - 곡 정보 및 구조 확인
    - 악보 Pinch Zoom으로 확대
    - 좌측 스와이프 → 3번 곡(How Great Thou Art)
14. 악보 전체 화면:
    - 악보 보기 버튼 탭
    - 모든 곡의 악보가 순서대로 표시
    - 페이지 넘기며 연주
15. 공유:
    - 공유 버튼 탭
    - PDF 생성 대기
    - "메일"로 공유 선택
    - 밴드 멤버들에게 전송
```

### 시나리오 3: 섹션 설정 커스터마이즈
```
1. 설정 탭
2. 섹션 관리 탭
3. Verse 섹션 탭
4. 버튼 텍스트를 "V"에서 "절"로 변경
5. 기본 번호를 1로 설정
6. 완료 탭
7. 곡 추가 화면으로 이동
8. 빠른 추가 버튼에 "절" 표시 확인
9. "절" 버튼 3번 탭
10. 자동으로 "절1", "절2", "절3" 섹션 생성됨
```

---

## 끝

이 문서는 Musicon의 전체 UX 흐름을 Android 개발에 활용할 수 있도록 상세하게 기술했습니다.

**핵심 포인트**:
1. 섹션 기반 곡 구조 관리
2. 독립적인 콘티 아이템 (복제 시스템)
3. 전체 화면 악보 보기 (페이지 넘김 최적화)
4. 기본 섹션 커스터마이제이션
5. iPhone/iPad 반응형 디자인

Android 구현 시 위의 UX 흐름을 Material Design 가이드라인에 맞게 적응하되, 핵심 인터랙션과 사용자 경험은 동일하게 유지하는 것을 권장합니다.
