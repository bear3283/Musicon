# 빠른 악보 일괄 등록 기능 설계

**브렌치**: `feature/quick-sheet-music-import`  
**작성일**: 2026-04-02  
**목적**: 여러 PDF/이미지 파일을 한 번에 선택해 곡을 빠르게 등록하는 기능

---

## 1. 문제 정의

현재 흐름의 불편함:
- 곡 하나를 등록하려면 제목 → 음악 정보 → 악보 → 구조... 순서로 긴 폼을 작성
- 악보 파일이 10개 있으면, 10번 반복해야 함
- 일단 악보만 빠르게 올려두고 나중에 정보를 채우고 싶어도 방법이 없음

---

## 2. 해결 방향: 악보 우선 빠른 등록

**핵심 원칙**: 악보 파일만 있으면 곡을 만들 수 있다. 나머지는 나중에.

```
파일 선택 → 제목 확인 → 등록 완료 (3단계)
```

---

## 3. 사용자 흐름

```
SongListView
    └─ 툴바 "빠른 등록" 버튼 탭
        └─ QuickImportView (sheet 표시)
            ├─ 파일 선택 버튼 (PDF/이미지, 복수 선택)
            ├─ 사진 라이브러리 버튼
            │
            ├─ 선택된 항목 미리보기 그리드
            │   └─ QuickImportItemCard (항목마다)
            │       ├─ 썸네일 이미지
            │       ├─ 제목 편집 (파일명 자동 입력)
            │       ├─ 페이지 수 표시
            │       └─ 삭제 버튼 (X)
            │
            ├─ 공통 설정 (선택 사항)
            │   ├─ 태그 일괄 지정
            │   └─ 폴더 일괄 지정
            │
            └─ "N곡 등록하기" 버튼 → Song 생성 & dismiss
```

---

## 4. 데이터 구조

### QuickImportItem (뷰 내부 임시 구조체)

```swift
struct QuickImportItem: Identifiable {
    let id = UUID()
    var title: String           // 파일명 기반, 사용자 편집 가능
    var pages: [Data]           // JPEG 이미지 데이터 (PDF 변환 포함)
    var sourceFileName: String  // 원본 파일명 (표시용)

    var thumbnail: UIImage? { pages.first.flatMap { UIImage(data: $0) } }
    var pageCount: Int { pages.count }
}
```

**새 SwiftData 모델 없음** — 기존 `Song` 모델 그대로 사용.

### Song 생성 로직

```swift
func createSongs() {
    for item in importItems {
        let song = Song(title: item.title)
        song.sheetMusicImages = item.pages   // 기존 필드
        song.tags = selectedTags             // 공통 태그 (선택 사항)
        song.folder = selectedFolder         // 공통 폴더 (선택 사항)
        modelContext.insert(song)
    }
    dismiss()
}
```

---

## 5. 신규 파일

### 5-1. `Views/Songs/QuickImportView.swift`

**주요 State:**
```swift
@State private var importItems: [QuickImportItem] = []
@State private var showFileImporter = false
@State private var selectedPhotos: [PhotosPickerItem] = []
@State private var selectedTags: [Tag] = []
@State private var selectedFolder: Folder? = nil
@State private var isProcessing = false
@State private var showingTagSelection = false
@State private var showingFolderSelection = false
```

**레이아웃:**
```
NavigationStack
├─ 상단 툴바: "취소" / "빠른 악보 등록"
│
├─ ScrollView
│   ├─ [importItems가 비어있을 때] 안내 메시지 + 파일/사진 추가 버튼
│   │
│   └─ [항목이 있을 때]
│       ├─ 추가 버튼 영역 (상단 고정)
│       ├─ LazyVGrid(2열) → QuickImportItemCard 반복
│       └─ 공통 설정 섹션 (태그, 폴더)
│
└─ 하단 고정: "N곡 등록하기" 버튼 (importItems 비면 비활성화)
```

**파일 처리:**
- PDF → `convertPDFToImages()` (SheetMusicSection과 동일 로직 재사용)
- 이미지 → JPEG 변환 (압축률 0.85)
- 파일명에서 확장자 제거 → title 초기값

### 5-2. `Components/Songs/QuickImportItemCard.swift`

```
┌─────────────────────────┐
│  [썸네일 이미지]          │  ← 첫 번째 페이지
│  (4:3 비율 고정)         │
├─────────────────────────┤
│  [TextField: 곡 제목]    │  ← 편집 가능
│  📄 3페이지              │  ← 페이지 수
│                   [✕]  │  ← 삭제
└─────────────────────────┘
```

**바인딩:**
```swift
struct QuickImportItemCard: View {
    @Binding var item: QuickImportItem
    let onDelete: () -> Void
}
```

---

## 6. 수정 파일

### 6-1. `Views/Songs/SongListView.swift`

툴바에 빠른 등록 버튼 추가 (기존 "+" 버튼 왼쪽):

```swift
// 기존 + 버튼 앞에 추가
Button {
    vm.showingQuickImport = true
} label: {
    Image(systemName: "rectangle.stack.badge.plus")
        .font(.title3)
        .foregroundStyle(Color.accentGold)
}
.accessibilityLabel("악보 빠른 등록")

// sheet 추가
.sheet(isPresented: $vm.showingQuickImport) {
    QuickImportView()
}
```

### 6-2. `ViewModels/SongListViewModel.swift`

```swift
@Published var showingQuickImport = false
```

---

## 7. 파일 처리 상세 로직

```
사용자가 파일 선택
    │
    ├─ .pdf 확장자
    │   └─ PDFDocument 로드
    │       └─ 각 페이지 → UIGraphicsImageRenderer (scale 2.0)
    │           └─ JPEG(0.85) → pages 배열
    │
    └─ 이미지 (.jpg, .png, .heic 등)
        └─ UIImage 로드
            └─ JPEG(0.85) → pages 배열 (1개)

파일명 처리:
    "악보_주님의은혜.pdf" → title = "악보_주님의은혜"
    "IMG_1234.jpg"        → title = "IMG_1234"  (사용자가 수정 권장)
```

---

## 8. 제한사항 & 예외처리

| 상황 | 처리 방식 |
|------|-----------|
| 단일 곡 최대 10페이지 초과 | 10페이지까지만 추가, Alert 표시 |
| PDF 변환 실패 | 해당 항목 건너뜀, 완료 후 실패 목록 표시 |
| 제목이 비어있는 항목 | "제목 없음 N" 자동 부여 |
| 동일 파일명 중복 | 허용 (같은 제목의 곡 여러 개 등록 가능) |
| 0개 항목에서 등록 시도 | 버튼 비활성화 (disabled) |

---

## 9. 구현 순서

1. `SongListViewModel`에 `showingQuickImport` 추가
2. `SongListView` 툴바 버튼 & sheet 추가
3. `QuickImportItemCard` 컴포넌트 구현
4. `QuickImportView` 구현 (PDF 변환 로직은 SheetMusicSection에서 추출 재사용)
5. 테스트: PDF 다중 선택 → 변환 → 등록 → SongListView에 반영 확인

---

## 10. 아이콘

- 빠른 등록 버튼: `rectangle.stack.badge.plus` (SF Symbols)
- 파일 추가: `doc.badge.plus`
- 사진 추가: `photo.badge.plus`
- 페이지 수: `doc.text` 또는 `book.pages`

---

## 11. 향후 확장 가능성 (이번 구현 범위 외)

- 카메라로 악보 촬영 후 바로 등록
- OCR로 제목 자동 인식
- AirDrop으로 받은 파일 자동 감지
- 드래그 앤 드롭 (iPad)
