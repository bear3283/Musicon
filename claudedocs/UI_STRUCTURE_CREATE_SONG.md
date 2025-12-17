# 곡 추가(Create Song) UI 구조 분석

## 1. 진입점 및 네비게이션 흐름

```
SongListView (곡 목록 화면)
  ├─ Toolbar → "+" 버튼 클릭
  └─ .sheet(isPresented: $showingCreateSheet)
       └─ CreateSongView (곡 추가 화면) ← 진입점
```

**파일 위치:**
- `/Musicon/Views/Songs/SongListView.swift` (Line 162-164)

---

## 2. CreateSongView 전체 UI 계층 구조

```
CreateSongView
└─ NavigationStack
    ├─ Toolbar
    │   ├─ cancellationAction: "취소" 버튼
    │   └─ confirmationAction: "추가" 버튼 (title 검증)
    │
    └─ ScrollView
        └─ VStack (spacing: Spacing.xl)
            │
            ├─ [1] 기본 정보 섹션
            │   └─ VStack
            │       ├─ Text("기본 정보") - 섹션 제목
            │       └─ TextField(title) - 곡 제목 입력
            │
            ├─ Divider
            │
            ├─ [2] 음악 정보 섹션
            │   └─ VStack
            │       ├─ Text("음악 정보") - 섹션 제목
            │       └─ HStack (3개 Picker 가로 배치)
            │           ├─ Picker(key) - 코드 선택 (C~B, 17개)
            │           ├─ Picker(tempo) - 템포 선택 (40~200 BPM)
            │           └─ Picker(timeSignature) - 박자 선택 (7개)
            │
            ├─ Divider
            │
            ├─ [3] 곡 구조 섹션
            │   └─ CreateSongStructureSection
            │       ├─ 섹션 추가 버튼들 (빠른 추가)
            │       ├─ 섹션 목록 (일반/편집 모드)
            │       └─ 드래그앤드롭 재정렬 (편집 모드)
            │
            ├─ Divider
            │
            ├─ [4] 악보 섹션
            │   └─ sheetMusicSection
            │       ├─ 악보 이미지 목록 (ScrollView - 가로)
            │       └─ 추가 버튼
            │           ├─ PhotosPicker (사진 라이브러리)
            │           └─ FileImporter (파일 앱)
            │
            ├─ Divider
            │
            └─ [5] 메모 섹션
                └─ notesSection
                    └─ TextEditor(notes) - 자유 메모 입력
```

**파일 위치:**
- `/Musicon/Views/Songs/SongListView.swift` (Line 255-413)

---

## 3. 각 섹션 상세 분석

### 3.1 기본 정보 섹션 (Line 297-306)

```swift
VStack(alignment: .leading, spacing: Spacing.md) {
    Text(LocalizedString.musicBasicInfo.localized)  // "기본 정보"
        .font(.titleMedium)

    TextField(LocalizedString.songTitlePlaceholder.localized, text: $title)
        .textFieldStyle(.roundedBorder)
        .accessibilityLabel("곡 제목")
        .accessibilityHint("곡의 제목을 입력하세요")
}
```

**입력 필드:**
- `title: String` - 곡 제목 (필수, 공백 불가)

**검증:**
- 저장 시 `title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty` 체크
- 비어있으면 저장 버튼 비활성화

---

### 3.2 음악 정보 섹션 (Line 310-367)

```
HStack (3개 Picker - wheel 스타일)
├─ VStack
│   ├─ Text("코드")
│   └─ Picker(selection: $key)
│       └─ 17개 옵션: C, C#, Db, D, D#, Eb, E, F, F#, Gb, G, G#, Ab, A, A#, Bb, B
│
├─ VStack
│   ├─ Text("템포 (BPM)")
│   └─ Picker(selection: $tempo)
│       └─ 161개 옵션: 40~200 (1씩 증가)
│
└─ VStack
    ├─ Text("박자")
    └─ Picker(selection: $timeSignature)
        └─ 7개 옵션: 4/4, 3/4, 6/8, 2/4, 5/4, 7/8, 12/8
```

**입력 필드:**
- `key: String` - 코드 (기본값: "C")
- `tempo: Int` - 템포 (기본값: 100)
- `timeSignature: String` - 박자 (기본값: "4/4")

**레이아웃:**
- 높이: 120pt
- 배경: systemGray6
- 코너 반경: CornerRadius.medium

---

### 3.3 곡 구조 섹션 - CreateSongStructureSection

**파일 위치:**
- `/Musicon/Components/Songs/CreateSongStructureSection.swift`

```
CreateSongStructureSection
├─ Header
│   ├─ Text("구조")
│   └─ ScrollView (horizontal) - 빠른 추가 버튼
│       ├─ Button("세트 적용") - 템플릿 적용
│       ├─ ForEach(quickAddSectionTypes) - 기본 섹션
│       ├─ ForEach(quickAddCustomSections) - 커스텀 섹션
│       └─ Button("자율 섹션 추가")
│
├─ 섹션 목록 표시
│   ├─ Empty State (섹션이 없을 때)
│   ├─ 편집 모드 (isEditing: true)
│   │   └─ FlowLayout - 드래그앤드롭
│   │       └─ ForEach(sections)
│   │           ├─ Button(섹션) + 삭제 버튼
│   │           ├─ Draggable 수정자
│   │           └─ DropDestination (화살표 영역)
│   │
│   └─ 일반 모드 (isEditing: false)
│       └─ FlowLayout - 읽기 전용
│           └─ ForEach(sections)
│               ├─ Button(섹션)
│               └─ Arrow (→)
│
└─ Sheets
    ├─ CreateSectionView - 자율 섹션 추가
    ├─ EditTempSectionView - 섹션 편집
    └─ ApplyTemplateToCreateView - 템플릿 적용
```

**데이터 구조:**
```swift
struct TempSection: Identifiable {
    let id: UUID
    var type: SectionType           // 섹션 타입
    var order: Int                  // 정렬 순서
    var customLabel: String?        // 커스텀 라벨 (숫자)
    var customName: String?         // 커스텀 이름
    var customColor: String?        // 커스텀 색상 (Hex)
}
```

**기능:**
1. 빠른 추가: 버튼 클릭으로 즉시 섹션 추가
2. 자율 추가: 모달에서 이름/라벨 입력
3. 편집: 탭하여 타입/라벨 변경
4. 삭제: X 버튼으로 제거
5. 재정렬: 드래그앤드롭으로 순서 변경

---

### 3.4 악보 섹션 (Line 417-536)

```
sheetMusicSection
├─ Text("악보")
│
├─ 악보 이미지 표시
│   ├─ Empty State (이미지 없을 때)
│   │   ├─ Image(systemName: "music.note.list")
│   │   └─ Text("악보 이미지가 없습니다")
│   │
│   └─ ScrollView (horizontal) - 이미지 목록
│       └─ HStack
│           └─ ForEach(sheetMusicImages)
│               ├─ Image (resizable)
│               │   └─ height: iPad 600pt, iPhone 400pt
│               └─ overlay: 삭제 버튼 (X)
│
└─ 이미지 추가 버튼
    ├─ PhotosPicker
    │   ├─ maxSelectionCount: 10
    │   ├─ matching: .images
    │   └─ onChange → loadImagesFromPhotos()
    │
    └─ Button (FileImporter)
        └─ fileImporter → loadImagesFromFiles()
```

**입력 필드:**
- `sheetMusicImages: [Data]` - 최대 10개 이미지

**검증:**
- 10개 초과 시 `showingImageLimitError` 표시
- 이미지 로딩 중 `isLoadingImages` 상태 표시

**이미지 처리 흐름:**
```
사용자 선택
  ├─ PhotosPicker → PhotosPickerItem 배열
  │   └─ loadImagesFromPhotos()
  │       └─ item.loadTransferable(type: Data.self)
  │           └─ sheetMusicImages.append(data)
  │
  └─ FileImporter → URL 배열
      └─ loadImagesFromFiles()
          └─ Data(contentsOf: url)
              └─ sheetMusicImages.append(data)
```

---

### 3.5 메모 섹션 (Line 538-554)

```swift
notesSection
└─ VStack(alignment: .leading, spacing: Spacing.md) {
    Text(LocalizedString.songNotes.localized)  // "메모"
        .font(.titleMedium)

    TextEditor(text: $notes)
        .frame(minHeight: 100)
        .padding(Spacing.sm)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
        .overlay(RoundedRectangle - stroke)
        .focused($isNotesFocused)
}
```

**입력 필드:**
- `notes: String` - 자유 메모 (선택적)

---

## 4. 데이터 흐름 (저장 로직)

```
사용자가 "추가" 버튼 클릭
  ↓
addSong() 함수 실행 (Line 614-670)
  ↓
1. 제목 검증
   - trimmedTitle.isEmpty → ValidationError
  ↓
2. Song 객체 생성
   - Song(title, tempo, key, timeSignature)
  ↓
3. 섹션 추가
   - sections 배열 순회
   - TempSection → SongSection 변환
   - song.sections.append(section)
   - modelContext.insert(section)
  ↓
4. 악보 이미지 추가
   - song.sheetMusicImages = sheetMusicImages
  ↓
5. 메모 추가
   - if !notes.isEmpty: song.notes = notes
  ↓
6. 검증 및 저장
   - song.validate()
   - modelContext.insert(song)
  ↓
7. 화면 닫기
   - dismiss()
```

**Song 모델 구조:**
```swift
@Model final class Song {
    var id: UUID
    var title: String              // 필수
    var createdAt: Date
    var updatedAt: Date
    var tempo: Int?                // 선택적
    var key: String?               // 선택적
    var timeSignature: String?     // 선택적
    var notes: String?             // 선택적
    var sheetMusicImages: [Data]   // 최대 10개

    @Relationship(deleteRule: .cascade)
    var sections: [SongSection]?   // 곡 구조

    @Relationship(deleteRule: .cascade)
    var annotations: [SheetMusicAnnotation]?
}
```

---

## 5. iPhone vs iPad 레이아웃 차이점

### CreateSongView (곡 추가)
- **공통:** 세로 스크롤 레이아웃 (차이 없음)
- **악보 이미지 높이:**
  - iPhone: 400pt
  - iPad: 600pt

### SongDetailView (곡 상세)
```
iPhone (iPhoneLayout)
└─ VStack - 세로 1단
    ├─ SongInfoSection
    ├─ SongStructureSection
    └─ SheetMusicSection (height: 520pt)

iPad (iPadLayout)
└─ VStack - 세로 1단 (여백 증가)
    ├─ SongInfoSection
    ├─ SongStructureSection
    └─ SheetMusicSection (height: 720pt)
    └─ padding: Spacing.xxl (vs Spacing.md)
```

---

## 6. 관련 컴포넌트 및 뷰

### 재사용 컴포넌트
```
CreateSongStructureSection
  ├─ CreateSectionView (자율 섹션 추가 모달)
  ├─ EditTempSectionView (섹션 편집 모달)
  └─ ApplyTemplateToCreateView (템플릿 적용 모달)

SongInfoSection (곡 상세 화면에서도 사용)
  └─ 편집 모드/보기 모드 전환 가능

SheetMusicSection (곡 상세 화면 전용)
  └─ 악보 이미지 뷰어 + 주석 기능
```

### 지원 뷰
```
SongFilterView (Line 943-1089)
  └─ 코드/템포/박자 필터링

CreatePhotoPickerView (Line 867-941)
  └─ 사진 선택 모달 (현재 미사용 - PhotosPicker 직접 사용)
```

---

## 7. 접근성 (Accessibility)

모든 주요 입력 요소에 접근성 지원:
```swift
// 예시
.accessibilityLabel("곡 제목")
.accessibilityHint("곡의 제목을 입력하세요")
.accessibilityAddTraits(.isButton)
```

**지원 항목:**
- TextField (곡 제목)
- Picker (코드/템포/박자)
- Button (섹션 추가/편집/삭제)
- PhotosPicker (악보 이미지)
- TextEditor (메모)

---

## 8. 주요 파일 요약

| 파일 | 경로 | 역할 |
|------|------|------|
| SongListView.swift | `/Musicon/Views/Songs/` | 곡 목록 + CreateSongView 포함 |
| Song.swift | `/Musicon/Models/` | Song 데이터 모델 |
| CreateSongStructureSection.swift | `/Musicon/Components/Songs/` | 곡 구조 편집 컴포넌트 |
| SongInfoSection.swift | `/Musicon/Components/Songs/` | 곡 정보 표시/편집 |
| SongDetailView.swift | `/Musicon/Views/Songs/` | 곡 상세 화면 |

---

## 9. 상태 관리

```swift
@State private var title = ""
@State private var key = "C"
@State private var tempo = 100
@State private var timeSignature = "4/4"
@State private var sections: [TempSection] = []
@State private var isEditingStructure = false
@State private var selectedItems: [PhotosPickerItem] = []
@State private var sheetMusicImages: [Data] = []
@State private var showFileImporter = false
@State private var isLoadingImages = false
@State private var showingImageLimitError = false
@State private var notes = ""
@FocusState private var isNotesFocused: Bool
@State private var showingValidationError = false
@State private var validationErrorMessage = ""

@Environment(\.modelContext) private var modelContext
@Environment(\.dismiss) private var dismiss

@Query private var sectionDefaults: [SectionDefault]
@Query private var customSections: [CustomSectionType]
@Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]
```

---

## 10. 에러 처리

```
ValidationError
├─ emptyTitle - "제목을 입력해주세요"
├─ invalidTempo - "템포는 0~300 사이여야 합니다"
├─ imageCompressionFailed - "이미지 압축 실패"
└─ imageLimitExceeded - "최대 10개 이미지만 추가 가능"

Alert 표시
├─ showingValidationError - 검증 실패 시
└─ showingImageLimitError - 이미지 10개 초과 시
```
