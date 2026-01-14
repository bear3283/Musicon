# 조직/관리 개선 계획 (Organization & Management Improvement Plan)

**작성일**: 2026-01-14
**버전**: 1.0
**상태**: 계획 단계

---

## 📋 목차

1. [개요](#개요)
2. [현재 상태 분석](#현재-상태-분석)
3. [Phase 1: 태그 시스템](#phase-1-태그-시스템)
4. [Phase 2: 폴더/카테고리 시스템](#phase-2-폴더카테고리-시스템)
5. [Phase 3: 정렬 옵션 & 즐겨찾기](#phase-3-정렬-옵션--즐겨찾기)
6. [Phase 4: 통계 대시보드](#phase-4-통계-대시보드)
7. [구현 로드맵](#구현-로드맵)
8. [기술적 고려사항](#기술적-고려사항)

---

## 개요

### 목적
Musicon 앱의 곡(Song)과 콘티(Setlist) 관리 기능을 개선하여 사용자가 대량의 콘텐츠를 효율적으로 조직하고 검색할 수 있도록 한다.

### 범위
- 태그 기반 분류 시스템
- 계층적 폴더 구조
- 다양한 정렬 및 필터링 옵션
- 라이브러리 통계 및 인사이트

### 예상 기간
**총 3.5-4주** (74-99시간)

---

## 현재 상태 분석

### ✅ 기존 기능

**검색 기능**:
- Song: title, key, tempo, timeSignature 기반 검색
- Setlist: title 기반 검색

**필터 기능**:
- Song: 키 선택, 템포 범위, 박자 선택
- Setlist: 날짜 범위, 곡 수 범위

**정렬**:
- 생성일 기준 (최신순) 고정

### ❌ 부족한 기능

1. **태그 시스템**: 유연한 분류 불가능
2. **폴더/카테고리**: 계층적 구조 없음
3. **정렬 옵션**: 단일 정렬만 가능
4. **즐겨찾기**: 빠른 접근 수단 없음
5. **통계**: 라이브러리 인사이트 없음
6. **저장된 필터**: 자주 쓰는 필터 재사용 불가

---

## Phase 1: 태그 시스템

### 목표
곡과 콘티에 태그를 붙여 유연한 분류와 빠른 검색 제공

### 우선순위
⭐⭐⭐⭐⭐ (최고)

### 예상 시간
**1주 (16-22시간)**

---

### 기능 명세

#### 1.1 태그 생성 및 관리
- 태그 이름, 색상 지정
- 태그 CRUD (생성, 읽기, 수정, 삭제)
- 사용 빈도 자동 추적
- 태그 자동완성

#### 1.2 태그 할당
- 곡/콘티에 여러 태그 추가
- 드롭다운 또는 시트에서 선택
- 빠른 태그 추가 (자주 사용하는 태그)
- 태그 제거

#### 1.3 태그 기반 필터
- 단일/복수 태그 선택
- AND 조건 (모든 태그 포함)
- OR 조건 (하나라도 포함)
- 태그별 곡 수 표시

---

### 데이터 모델 설계

```swift
// Models/Tag.swift
import Foundation
import SwiftData

@Model
final class Tag {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = "#FFD700"  // 기본: 골드
    var createdAt: Date = Date()
    var usageCount: Int = 0  // 사용 빈도 추적

    // CloudKit 호환: 관계는 옵셔널 배열로
    @Relationship(inverse: \Song.tags)
    var songs: [Song]?

    @Relationship(inverse: \Setlist.tags)
    var setlists: [Setlist]?

    init(name: String, colorHex: String = "#FFD700") {
        self.name = name
        self.colorHex = colorHex
    }

    func validate() throws {
        guard !name.isEmpty else {
            throw ValidationError.emptyTitle
        }

        guard name.count <= 20 else {
            throw ValidationError.tagNameTooLong
        }
    }
}

// Song.swift에 추가
@Model
final class Song {
    // ... 기존 속성 ...

    // 태그 관계 추가
    @Relationship(deleteRule: .nullify)
    var tags: [Tag]?
}

// Setlist.swift에 추가
@Model
final class Setlist {
    // ... 기존 속성 ...

    // 태그 관계 추가
    @Relationship(deleteRule: .nullify)
    var tags: [Setlist]?
}
```

---

### UI 컴포넌트

#### 1. TagManagementView.swift
**위치**: Settings → Tag Management

**기능**:
- 태그 목록 (이름, 색상, 사용 횟수)
- 태그 추가 버튼
- 스와이프로 편집/삭제
- 색상 피커
- 사용하지 않는 태그 경고

**레이아웃**:
```
NavigationStack {
    List {
        ForEach(tags) { tag in
            HStack {
                Circle().fill(Color(hex: tag.colorHex))
                Text(tag.name)
                Spacer()
                Text("\(tag.usageCount) songs")
            }
        }
    }
    .toolbar {
        Button("Add Tag") { showingAddTag = true }
    }
}
```

#### 2. TagSelectionSheet.swift
**위치**: SongDetailView, SetlistDetailView에서 호출

**기능**:
- 검색 가능한 태그 목록
- 선택된 태그 표시 (칩 형태)
- 새 태그 빠르게 생성
- 자주 사용하는 태그 상단 표시

**레이아웃**:
```
NavigationStack {
    VStack {
        // 선택된 태그 칩
        ScrollView(.horizontal) {
            HStack {
                ForEach(selectedTags) { tag in
                    TagChip(tag: tag, onRemove: { removeTag(tag) })
                }
            }
        }

        // 검색 바
        SearchField(text: $searchText)

        // 태그 목록
        List {
            Section("Frequently Used") {
                ForEach(frequentTags) { tag in
                    TagRow(tag: tag, isSelected: isSelected(tag))
                }
            }

            Section("All Tags") {
                ForEach(filteredTags) { tag in
                    TagRow(tag: tag, isSelected: isSelected(tag))
                }
            }
        }
    }
    .toolbar {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") { dismiss() }
        }
    }
}
```

#### 3. TagFilterView.swift
**위치**: SongListView, SetlistListView의 필터 시트

**기능**:
- 태그 목록 (곡 수 표시)
- 다중 선택
- AND/OR 토글
- 적용/초기화 버튼

**레이아웃**:
```
NavigationStack {
    Form {
        Section {
            Picker("Filter Mode", selection: $filterMode) {
                Text("Any (OR)").tag(FilterMode.or)
                Text("All (AND)").tag(FilterMode.and)
            }
            .pickerStyle(.segmented)
        }

        Section("Select Tags") {
            ForEach(tags) { tag in
                HStack {
                    Circle().fill(Color(hex: tag.colorHex))
                    Text(tag.name)
                    Spacer()
                    Text("\(tag.songCount)")
                    if selectedTags.contains(tag.id) {
                        Image(systemName: "checkmark")
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    toggleTag(tag)
                }
            }
        }
    }
    .toolbar {
        ToolbarItem(placement: .cancellationAction) {
            Button("Reset") { resetFilters() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Apply") { applyFilters() }
        }
    }
}
```

#### 4. TagChip.swift
**재사용 컴포넌트**

```swift
struct TagChip: View {
    let tag: Tag
    var onRemove: (() -> Void)?
    var isInteractive: Bool = true

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color(hex: tag.colorHex))
                .frame(width: 8, height: 8)

            Text(tag.name)
                .font(.caption)
                .fontWeight(.medium)

            if let onRemove = onRemove {
                Button {
                    onRemove()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(hex: tag.colorHex).opacity(0.2))
        .cornerRadius(12)
    }
}
```

---

### 구현 순서

#### Week 1 (5일)

**Day 1-2: 데이터 모델 & 마이그레이션**
- [ ] Tag 모델 생성 (`Models/Tag.swift`)
- [ ] Song에 `tags: [Tag]?` 관계 추가
- [ ] Setlist에 `tags: [Tag]?` 관계 추가
- [ ] ValidationError에 태그 관련 에러 추가
- [ ] CloudKit 호환성 확인 (옵셔널 관계, deleteRule: .nullify)
- [ ] 마이그레이션 테스트 (기존 데이터 영향 없음 확인)
- [ ] DemoDataProvider에 샘플 태그 추가

**Day 3: 태그 관리 UI**
- [ ] `Views/Settings/TagManagementView.swift` 생성
- [ ] 태그 목록 표시 (이름, 색상, 사용 횟수)
- [ ] 태그 추가 시트 (`AddTagView.swift`)
- [ ] 태그 편집 시트 (`EditTagView.swift`)
- [ ] 색상 피커 통합 (ColorPicker)
- [ ] 태그 삭제 기능 (스와이프 액션)
- [ ] SettingsView에 링크 추가

**Day 4: 태그 선택 UI**
- [ ] `Components/Shared/TagSelectionSheet.swift` 생성
- [ ] 검색 기능 (태그 이름 필터링)
- [ ] 자동완성 제안
- [ ] 빠른 추가 버튼
- [ ] 자주 사용하는 태그 섹션
- [ ] SongDetailView에 태그 표시 및 편집
- [ ] SetlistDetailView에 태그 표시 및 편집

**Day 5: 태그 필터 & 통합**
- [ ] `Components/Shared/TagFilterView.swift` 생성
- [ ] AND/OR 필터 모드
- [ ] SongListView에 태그 필터 추가
- [ ] SetlistListView에 태그 필터 추가
- [ ] TagChip 컴포넌트 생성
- [ ] 태그별 곡 수 계산 로직
- [ ] 전체 통합 테스트

---

### 기술적 고려사항

#### SwiftData 마이그레이션
- **변경 사항**: Tag 모델 추가, Song/Setlist에 관계 추가
- **마이그레이션 타입**: 경량 마이그레이션 (Lightweight Migration)
- **기존 데이터**: 영향 없음 (새 옵셔널 관계)
- **버전 관리**: `ModelConfiguration` 버전 증가 필요 없음

```swift
// MusiconApp.swift
let schema = Schema([
    Song.self,
    Setlist.self,
    Tag.self,  // 새로 추가
    // ... 기타 모델들
])
```

#### CloudKit 동기화
- **Public Database**: Tag도 공유 가능하도록 저장
- **공유 시**: 곡/콘티의 태그도 함께 전달
- **색상 저장**: Hex String으로 저장 (`#FFD700`)
- **충돌 해결**: 태그 이름 중복 시 병합

```swift
// CloudKitRecordConverter.swift에 추가
static func convertToRecord(tag: Tag) -> CKRecord {
    let record = CKRecord(recordType: "Tag")
    record["id"] = tag.id.uuidString as CKRecordValue
    record["name"] = tag.name as CKRecordValue
    record["colorHex"] = tag.colorHex as CKRecordValue
    record["usageCount"] = tag.usageCount as CKRecordValue
    return record
}
```

#### 성능 최적화
- **인덱싱**: Tag.name에 인덱스 추가 (빠른 검색)
- **사용 빈도**: usageCount는 백그라운드에서 계산
- **캐싱**: 자주 사용하는 태그 목록 캐싱 (5분)
- **Lazy Loading**: 태그 목록이 많을 때 페이징

```swift
// 인덱스 추가
@Model
final class Tag {
    @Attribute(.unique) var name: String = ""  // 중복 방지 + 인덱싱
    // ...
}
```

#### 사용자 경험
- **태그 제안**: 비슷한 곡에 사용된 태그 자동 제안
- **색상 자동 선택**: 새 태그 생성 시 무작위 색상
- **태그 통계**: "이 태그는 15개 곡에서 사용 중입니다"
- **삭제 확인**: 사용 중인 태그 삭제 시 경고

---

### 테스트 시나리오

#### 단위 테스트
- [ ] Tag 생성 및 유효성 검사
- [ ] Song에 태그 추가/제거
- [ ] 태그 필터링 로직 (AND/OR)
- [ ] 사용 빈도 계산

#### 통합 테스트
- [ ] 태그 생성 → 곡에 할당 → 필터링
- [ ] 태그 삭제 → 곡의 태그 관계 nullify 확인
- [ ] CloudKit 동기화 (태그 포함 공유)
- [ ] 마이그레이션 (기존 DB → 태그 추가)

#### UI 테스트
- [ ] 태그 관리 화면 네비게이션
- [ ] 태그 선택 시트 상호작용
- [ ] 태그 필터 적용/해제
- [ ] 태그 칩 표시 및 제거

---

## Phase 2: 폴더/카테고리 시스템

### 목표
계층적 폴더 구조로 곡과 콘티를 체계적으로 관리

### 우선순위
⭐⭐⭐⭐ (높음)

### 예상 시간
**1주 (23-31시간)**

---

### 기능 명세

#### 2.1 폴더 생성 및 관리
- 폴더 이름, 아이콘, 색상
- 중첩 폴더 (최대 2단계 권장)
- 폴더 CRUD
- 기본 폴더: "모든 곡", "즐겨찾기"

#### 2.2 폴더 할당
- 곡/콘티를 폴더로 이동
- 드래그 앤 드롭 (iPad)
- 일괄 이동
- 하나의 항목은 하나의 폴더에만

#### 2.3 폴더 네비게이션
- 사이드바 (iPad) / 리스트 (iPhone)
- 브레드크럼 네비게이션
- 폴더별 곡 수 표시
- 빠른 이동

---

### 데이터 모델 설계

```swift
// Models/Folder.swift
import Foundation
import SwiftData

@Model
final class Folder {
    var id: UUID = UUID()
    var name: String = ""
    var iconName: String = "folder"
    var colorHex: String = "#FFD700"
    var createdAt: Date = Date()
    var order: Int = 0  // 표시 순서

    // 계층 구조
    @Relationship(inverse: \Folder.subfolders)
    var parentFolder: Folder?

    @Relationship(deleteRule: .cascade)
    var subfolders: [Folder]?

    // 콘텐츠 관계 (1:N - 곡/콘티는 하나의 폴더에만)
    @Relationship(inverse: \Song.folder)
    var songs: [Song]?

    @Relationship(inverse: \Setlist.folder)
    var setlists: [Setlist]?

    // 시스템 폴더 여부
    var isSystem: Bool = false  // "모든 곡", "즐겨찾기"는 삭제 불가
    var systemType: SystemFolderType?

    enum SystemFolderType: String, Codable {
        case allSongs = "all_songs"
        case favorites = "favorites"
    }

    init(name: String, iconName: String = "folder", colorHex: String = "#FFD700", isSystem: Bool = false) {
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.isSystem = isSystem
    }

    func validate() throws {
        guard !name.isEmpty else {
            throw ValidationError.emptyTitle
        }

        // 순환 참조 방지
        if let parent = parentFolder {
            var current: Folder? = parent
            while current != nil {
                if current?.id == self.id {
                    throw ValidationError.circularFolderReference
                }
                current = current?.parentFolder
            }
        }

        // 최대 깊이 제한 (2단계)
        var depth = 0
        var current: Folder? = parentFolder
        while current != nil {
            depth += 1
            current = current?.parentFolder
        }
        if depth >= 2 {
            throw ValidationError.folderDepthExceeded
        }
    }

    // 전체 경로 계산
    func fullPath() -> String {
        if let parent = parentFolder {
            return "\(parent.fullPath()) / \(name)"
        }
        return name
    }
}

// Song.swift에 추가
@Model
final class Song {
    // ... 기존 속성 ...

    // 폴더 관계 추가 (옵셔널 - 폴더 없을 수도 있음)
    @Relationship(deleteRule: .nullify)
    var folder: Folder?
}

// Setlist.swift에 추가
@Model
final class Setlist {
    // ... 기존 속성 ...

    // 폴더 관계 추가
    @Relationship(deleteRule: .nullify)
    var folder: Folder?
}
```

---

### UI 컴포넌트

#### 1. FolderSidebarView.swift (iPad)
```swift
struct FolderSidebarView: View {
    @Query private var folders: [Folder]
    @Binding var selectedFolder: Folder?

    var body: some View {
        List(selection: $selectedFolder) {
            // 시스템 폴더
            Section("Library") {
                ForEach(systemFolders) { folder in
                    FolderRow(folder: folder)
                }
            }

            // 사용자 폴더
            Section("Folders") {
                ForEach(userFolders) { folder in
                    FolderRow(folder: folder)
                        .dropDestination(for: Song.self) { songs, _ in
                            moveSongs(songs, to: folder)
                            return true
                        }
                }
            }
        }
        .listStyle(.sidebar)
        .toolbar {
            Button {
                showingAddFolder = true
            } label: {
                Label("Add Folder", systemImage: "folder.badge.plus")
            }
        }
    }
}

struct FolderRow: View {
    let folder: Folder
    @Query private var songs: [Song]

    var songCount: Int {
        songs.filter { $0.folder?.id == folder.id }.count
    }

    var body: some View {
        HStack {
            Image(systemName: folder.iconName)
                .foregroundColor(Color(hex: folder.colorHex))

            Text(folder.name)

            Spacer()

            Text("\(songCount)")
                .foregroundColor(.secondary)
                .font(.caption)
        }
    }
}
```

#### 2. FolderListView.swift (iPhone)
```swift
struct FolderListView: View {
    @Query private var folders: [Folder]
    @State private var navigationPath: [Folder] = []

    var body: some View {
        NavigationStack(path: $navigationPath) {
            List {
                ForEach(currentFolders) { folder in
                    NavigationLink(value: folder) {
                        FolderRow(folder: folder)
                    }
                }
            }
            .navigationTitle(currentFolder?.name ?? "Folders")
            .navigationDestination(for: Folder.self) { folder in
                SongListView(folder: folder)
            }
            .toolbar {
                Button {
                    showingAddFolder = true
                } label: {
                    Label("Add Folder", systemImage: "folder.badge.plus")
                }
            }
        }
    }
}
```

#### 3. FolderSelectionSheet.swift
```swift
struct FolderSelectionSheet: View {
    @Query private var folders: [Folder]
    @Binding var selectedFolder: Folder?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // "None" 옵션
                Button {
                    selectedFolder = nil
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "folder.badge.minus")
                        Text("No Folder")
                        Spacer()
                        if selectedFolder == nil {
                            Image(systemName: "checkmark")
                                .foregroundColor(.accentGold)
                        }
                    }
                }

                // 폴더 목록
                Section("Folders") {
                    ForEach(folders.filter { !$0.isSystem }) { folder in
                        Button {
                            selectedFolder = folder
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: folder.iconName)
                                    .foregroundColor(Color(hex: folder.colorHex))
                                Text(folder.name)
                                Spacer()
                                if selectedFolder?.id == folder.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentGold)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Folder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("New Folder") {
                        showingAddFolder = true
                    }
                }
            }
        }
    }
}
```

#### 4. FolderManagementView.swift (Settings)
```swift
struct FolderManagementView: View {
    @Query(sort: \Folder.order) private var folders: [Folder]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        List {
            Section("System Folders") {
                ForEach(systemFolders) { folder in
                    FolderDetailRow(folder: folder)
                }
            }

            Section("My Folders") {
                ForEach(userFolders) { folder in
                    FolderDetailRow(folder: folder)
                }
                .onDelete(perform: deleteFolders)
                .onMove(perform: moveFolders)
            }
        }
        .navigationTitle("Folder Management")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddFolder = true
                } label: {
                    Label("Add Folder", systemImage: "plus")
                }
            }
        }
    }
}
```

---

### 구현 순서

#### Week 2 (5일)

**Day 1-2: 데이터 모델 & 초기 설정**
- [ ] Folder 모델 생성 (`Models/Folder.swift`)
- [ ] Song에 `folder: Folder?` 관계 추가
- [ ] Setlist에 `folder: Folder?` 관계 추가
- [ ] ValidationError에 폴더 관련 에러 추가 (순환 참조, 깊이 초과)
- [ ] 시스템 폴더 생성 로직 (첫 실행 시 "모든 곡", "즐겨찾기")
- [ ] FolderManager 서비스 생성 (폴더 CRUD, 유효성 검사)
- [ ] 마이그레이션 및 테스트

**Day 3: 폴더 네비게이션 (기본)**
- [ ] `Views/Folders/FolderListView.swift` 생성
- [ ] 폴더 목록 표시
- [ ] 폴더 진입/나가기 네비게이션
- [ ] 브레드크럼 UI
- [ ] 폴더별 곡 수 표시
- [ ] RootView에 통합

**Day 4: 폴더 관리 UI**
- [ ] `Views/Settings/FolderManagementView.swift` 생성
- [ ] AddFolderView 시트
- [ ] EditFolderView 시트
- [ ] 아이콘/색상 선택 UI
- [ ] 폴더 삭제 (하위 항목 처리)
- [ ] 폴더 순서 변경 (드래그)
- [ ] SettingsView에 링크 추가

**Day 5: 이동 & 통합**
- [ ] `Components/Shared/FolderSelectionSheet.swift` 생성
- [ ] 곡/콘티 이동 기능 (SongDetailView, SetlistDetailView)
- [ ] 일괄 이동 (선택 모드)
- [ ] 드래그 앤 드롭 (iPad, FolderSidebarView)
- [ ] SongListView에 폴더 필터 추가
- [ ] SetlistListView에 폴더 필터 추가
- [ ] 전체 통합 테스트

---

### 기술적 고려사항

#### 데이터 무결성
```swift
// FolderManager.swift
class FolderManager {
    static func validateFolderHierarchy(_ folder: Folder) throws {
        // 순환 참조 방지
        var visited: Set<UUID> = []
        var current: Folder? = folder.parentFolder

        while let currentFolder = current {
            if visited.contains(currentFolder.id) {
                throw ValidationError.circularFolderReference
            }
            visited.insert(currentFolder.id)
            current = currentFolder.parentFolder
        }
    }

    static func deleteFolder(_ folder: Folder, modelContext: ModelContext) throws {
        // 시스템 폴더는 삭제 불가
        guard !folder.isSystem else {
            throw ValidationError.cannotDeleteSystemFolder
        }

        // 하위 폴더가 있으면 경고
        if let subfolders = folder.subfolders, !subfolders.isEmpty {
            throw ValidationError.folderHasSubfolders
        }

        // 폴더 삭제 시 곡/콘티는 "모든 곡"으로 이동
        if let songs = folder.songs {
            let allSongsFolder = try findSystemFolder(.allSongs, in: modelContext)
            songs.forEach { $0.folder = allSongsFolder }
        }

        modelContext.delete(folder)
    }
}
```

#### CloudKit 호환
- **Folder는 Private Database**: 사용자별 폴더 구조
- **공유된 곡**: 폴더 정보는 포함하지 않음
- **동기화 제외**: 폴더는 로컬에만 저장

```swift
// CloudKitSharingService.swift에서 제외
// 공유 시 folder 관계는 nil로 설정
func exportSongToPublic(song: Song) {
    // ...
    record["folder"] = nil  // 폴더 정보는 공유하지 않음
}
```

#### 성능 최적화
```swift
// 폴더 트리 캐싱
class FolderCache {
    private var cachedTree: [Folder]?
    private var lastUpdate: Date?

    func getFolderTree(from context: ModelContext) -> [Folder] {
        if let cached = cachedTree,
           let lastUpdate = lastUpdate,
           Date().timeIntervalSince(lastUpdate) < 300 {  // 5분 캐시
            return cached
        }

        // 새로 계산
        let descriptor = FetchDescriptor<Folder>(
            sortBy: [SortDescriptor(\.order)]
        )
        cachedTree = try? context.fetch(descriptor)
        lastUpdate = Date()

        return cachedTree ?? []
    }
}
```

---

### 테스트 시나리오

#### 단위 테스트
- [ ] Folder 생성 및 유효성 검사
- [ ] 순환 참조 방지 검증
- [ ] 최대 깊이 제한 검증
- [ ] 폴더 삭제 시 곡 이동 확인

#### 통합 테스트
- [ ] 시스템 폴더 자동 생성
- [ ] 폴더 계층 구조 탐색
- [ ] 곡 이동 및 폴더 할당
- [ ] 폴더 삭제 시 cascade 동작

#### UI 테스트
- [ ] 폴더 네비게이션
- [ ] 드래그 앤 드롭 (iPad)
- [ ] 폴더 선택 시트
- [ ] 브레드크럼 네비게이션

---

## Phase 3: 정렬 옵션 & 즐겨찾기

### 목표
다양한 정렬 방식과 즐겨찾기로 빠른 접근 제공

### 우선순위
⭐⭐⭐ (중간)

### 예상 시간
**3-4일 (11-15시간)**

---

### 기능 명세

#### 3.1 정렬 옵션
- 제목 (A-Z, Z-A)
- 생성일 (최신순, 오래된순)
- 수정일 (최근 수정)
- 템포 (느림→빠름, 빠름→느림)
- 키 (음악 이론 순서: C, C#, D, ...)
- 사용 빈도 (세트리스트에 가장 많이 포함)

#### 3.2 즐겨찾기
- 별표 토글
- 즐겨찾기 필터
- 즐겨찾기 폴더 (자동)

#### 3.3 저장된 필터 (선택 사항)
- 현재 필터 설정 저장
- 이름 지정
- 빠른 적용
- 관리 (편집/삭제)

---

### 데이터 모델 설계

```swift
// Song.swift에 추가
@Model
final class Song {
    // ... 기존 속성 ...

    // 즐겨찾기 추가
    var isFavorite: Bool = false
    var favoriteAddedAt: Date?

    // 사용 빈도 계산 (computed property)
    var usageCount: Int {
        return setlistItems?.count ?? 0
    }
}

// Setlist.swift에 추가
@Model
final class Setlist {
    // ... 기존 속성 ...

    // 즐겨찾기 추가
    var isFavorite: Bool = false
    var favoriteAddedAt: Date?
}

// Models/SortOption.swift (Enum)
enum SongSortOption: String, CaseIterable, Identifiable {
    case titleAsc = "title_asc"
    case titleDesc = "title_desc"
    case createdAtDesc = "created_desc"
    case createdAtAsc = "created_asc"
    case updatedAtDesc = "updated_desc"
    case tempoAsc = "tempo_asc"
    case tempoDesc = "tempo_desc"
    case keyMusical = "key_musical"
    case usageDesc = "usage_desc"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .titleAsc: return "Title (A-Z)"
        case .titleDesc: return "Title (Z-A)"
        case .createdAtDesc: return "Newest First"
        case .createdAtAsc: return "Oldest First"
        case .updatedAtDesc: return "Recently Modified"
        case .tempoAsc: return "Tempo (Slow to Fast)"
        case .tempoDesc: return "Tempo (Fast to Slow)"
        case .keyMusical: return "Key (Musical Order)"
        case .usageDesc: return "Most Used"
        }
    }

    var icon: String {
        switch self {
        case .titleAsc, .titleDesc: return "textformat"
        case .createdAtDesc, .createdAtAsc: return "calendar"
        case .updatedAtDesc: return "clock"
        case .tempoAsc, .tempoDesc: return "metronome"
        case .keyMusical: return "music.note"
        case .usageDesc: return "chart.bar"
        }
    }
}

// Models/SavedFilter.swift (선택 사항)
@Model
final class SavedFilter {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date()

    // 필터 타입
    var filterType: FilterType = .song

    // 필터 설정 (JSON으로 직렬화)
    var filterData: Data = Data()

    enum FilterType: String, Codable {
        case song
        case setlist
    }

    // 편의 메서드
    func loadFilter() throws -> SongFilter {
        let decoder = JSONDecoder()
        return try decoder.decode(SongFilter.self, from: filterData)
    }

    func saveFilter(_ filter: SongFilter) throws {
        let encoder = JSONEncoder()
        filterData = try encoder.encode(filter)
    }
}

struct SongFilter: Codable {
    var selectedKeys: [String]
    var minTempo: Int?
    var maxTempo: Int?
    var selectedTimeSignatures: [String]
    var selectedTagIds: [UUID]
    var folderId: UUID?
    var onlyFavorites: Bool
    var sortOption: SongSortOption
}
```

---

### UI 컴포넌트

#### 1. SortMenuView.swift
```swift
struct SortMenuView: View {
    @Binding var selectedSort: SongSortOption
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(SongSortOption.allCases) { option in
                    Button {
                        selectedSort = option
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: option.icon)
                                .foregroundColor(.accentGold)
                                .frame(width: 24)

                            Text(option.displayName)

                            Spacer()

                            if selectedSort == option {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentGold)
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }
            }
            .navigationTitle("Sort By")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
```

#### 2. FavoriteToggleButton.swift
```swift
struct FavoriteToggleButton: View {
    @Bindable var song: Song
    @State private var isAnimating = false

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                song.isFavorite.toggle()
                if song.isFavorite {
                    song.favoriteAddedAt = Date()
                } else {
                    song.favoriteAddedAt = nil
                }
                isAnimating = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isAnimating = false
            }
        } label: {
            Image(systemName: song.isFavorite ? "star.fill" : "star")
                .foregroundColor(song.isFavorite ? .yellow : .gray)
                .scaleEffect(isAnimating ? 1.3 : 1.0)
        }
    }
}
```

#### 3. SavedFilterManagementView.swift (선택 사항)
```swift
struct SavedFilterManagementView: View {
    @Query private var savedFilters: [SavedFilter]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        List {
            ForEach(savedFilters) { filter in
                VStack(alignment: .leading) {
                    Text(filter.name)
                        .font(.headline)

                    Text("Created \(filter.createdAt.formatted())")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .swipeActions {
                    Button(role: .destructive) {
                        modelContext.delete(filter)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle("Saved Filters")
        .toolbar {
            Button {
                // Save current filter
            } label: {
                Label("Save Current", systemImage: "plus")
            }
        }
    }
}
```

---

### 구현 순서

#### Week 3 (3-4일)

**Day 1: 정렬 기능**
- [ ] SongSortOption enum 생성
- [ ] SortMenuView 생성
- [ ] SongListView에 정렬 적용
  - [ ] @Query 동적 SortDescriptor
  - [ ] 키 정렬 (음악 이론 순서)
  - [ ] 사용 빈도 정렬 (computed property)
- [ ] SetlistListView에 정렬 적용
- [ ] 정렬 선택 UI (툴바 메뉴)
- [ ] 선택한 정렬 UserDefaults 저장

**Day 2: 즐겨찾기**
- [ ] Song/Setlist에 isFavorite, favoriteAddedAt 추가
- [ ] FavoriteToggleButton 생성
- [ ] SongDetailView에 즐겨찾기 버튼 추가
- [ ] SetlistDetailView에 즐겨찾기 버튼 추가
- [ ] 즐겨찾기 필터 추가 (토글)
- [ ] 즐겨찾기 시스템 폴더 (자동 필터)

**Day 3: 저장된 필터 (선택 사항)**
- [ ] SavedFilter 모델 생성
- [ ] SongFilter struct 정의 (Codable)
- [ ] 현재 필터 저장 기능
- [ ] SavedFilterManagementView
- [ ] 빠른 적용 버튼
- [ ] 필터 편집/삭제

**Day 4: 통합 & 테스트**
- [ ] 모든 정렬/필터 조합 테스트
- [ ] 성능 최적화 (대량 데이터)
- [ ] UI 폴리싱
- [ ] 접근성 개선 (VoiceOver)

---

### 기술적 고려사항

#### 정렬 성능
```swift
// SongListView.swift
struct SongListView: View {
    @AppStorage("songSortOption") private var sortOption: SongSortOption = .createdAtDesc

    // 동적 Query 생성
    @Query private var songs: [Song]

    init() {
        let descriptor = FetchDescriptor<Song>(
            sortBy: [sortOption.sortDescriptor]
        )
        _songs = Query(descriptor)
    }
}

extension SongSortOption {
    var sortDescriptor: SortDescriptor<Song> {
        switch self {
        case .titleAsc:
            return SortDescriptor(\.title, order: .forward)
        case .titleDesc:
            return SortDescriptor(\.title, order: .reverse)
        case .createdAtDesc:
            return SortDescriptor(\.createdAt, order: .reverse)
        case .createdAtAsc:
            return SortDescriptor(\.createdAt, order: .forward)
        case .updatedAtDesc:
            return SortDescriptor(\.updatedAt, order: .reverse)
        case .tempoAsc:
            return SortDescriptor(\.tempo, order: .forward)
        case .tempoDesc:
            return SortDescriptor(\.tempo, order: .reverse)
        default:
            // 복합 정렬은 메모리에서 처리
            return SortDescriptor(\.createdAt, order: .reverse)
        }
    }
}
```

#### 즐겨찾기 폴더 자동 생성
```swift
// FolderManager.swift
static func ensureSystemFolders(in context: ModelContext) throws {
    // "즐겨찾기" 폴더는 가상 폴더 (실제 폴더 아님)
    // isFavorite == true 필터로 동작
}
```

#### 저장된 필터 제한
- 최대 10개까지만 저장
- 오래된 순으로 자동 삭제
- 이름 중복 방지

---

### 테스트 시나리오

#### 단위 테스트
- [ ] 모든 정렬 옵션 검증
- [ ] 즐겨찾기 토글
- [ ] 필터 직렬화/역직렬화

#### 통합 테스트
- [ ] 정렬 + 필터 조합
- [ ] 즐겨찾기 + 폴더 필터
- [ ] 저장된 필터 적용

#### 성능 테스트
- [ ] 1000개 곡 정렬 속도
- [ ] 복합 필터 적용 속도

---

## Phase 4: 통계 대시보드

### 목표
곡 라이브러리에 대한 인사이트와 분석 제공

### 우선순위
⭐⭐ (낮음 - 선택 사항)

### 예상 시간
**1주 (24-31시간)**

---

### 기능 명세

#### 4.1 기본 통계
- 전체 곡 수
- 전체 콘티 수
- 태그별 곡 수
- 폴더별 곡 수
- 평균 템포
- 가장 많이 사용된 키

#### 4.2 시간별 분석
- 월별 추가된 곡 (차트)
- 최근 활동 (7일, 30일)
- 가장 오래된/최신 곡

#### 4.3 사용 패턴
- 가장 많이 사용된 곡 (Top 10)
- 사용하지 않은 곡 (90일+)
- 세트리스트 평균 곡 수
- 세트리스트 평균 공연 시간 (템포 기반 추정)

#### 4.4 추천 (선택 사항)
- "연습이 필요한 곡" (오래 안 사용)
- "인기 조합" (자주 같이 사용되는 곡)
- "비슷한 곡" (키, 템포, 태그 유사도)

---

### 데이터 모델 설계

```swift
// Models/Statistics.swift (계산된 값, DB 저장 안 함)
struct LibraryStatistics {
    // 기본
    let totalSongs: Int
    let totalSetlists: Int
    let totalTags: Int
    let totalFolders: Int

    // 템포 분석
    let averageTempo: Double
    let minTempo: Int
    let maxTempo: Int
    let tempoDistribution: [TempoRange: Int]

    // 키 분석
    let keyDistribution: [String: Int]
    let mostUsedKey: String?

    // 시간 분석
    let songsAddedThisWeek: Int
    let songsAddedThisMonth: Int
    let monthlyAdditions: [MonthYear: Int]

    // 사용 패턴
    let topUsedSongs: [(Song, Int)]  // (곡, 사용 횟수)
    let unusedSongs: [Song]  // 90일+ 미사용
    let averageSetlistLength: Double
    let totalPerformanceTime: TimeInterval  // 추정

    struct TempoRange: Hashable {
        let min: Int
        let max: Int
        let label: String  // "매우 느림", "느림", "보통", "빠름", "매우 빠름"

        static let ranges: [TempoRange] = [
            TempoRange(min: 0, max: 70, label: "매우 느림"),
            TempoRange(min: 71, max: 100, label: "느림"),
            TempoRange(min: 101, max: 130, label: "보통"),
            TempoRange(min: 131, max: 160, label: "빠름"),
            TempoRange(min: 161, max: 300, label: "매우 빠름")
        ]
    }

    struct MonthYear: Hashable {
        let month: Int
        let year: Int

        var displayName: String {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy년 M월"
            let date = Calendar.current.date(from: DateComponents(year: year, month: month))!
            return formatter.string(from: date)
        }
    }
}

// Services/StatisticsService.swift
class StatisticsService {
    static func calculateStatistics(
        songs: [Song],
        setlists: [Setlist],
        tags: [Tag],
        folders: [Folder]
    ) -> LibraryStatistics {
        // 기본 통계
        let totalSongs = songs.count
        let totalSetlists = setlists.count
        let totalTags = tags.count
        let totalFolders = folders.filter { !$0.isSystem }.count

        // 템포 분석
        let tempos = songs.compactMap { $0.tempo }
        let averageTempo = tempos.isEmpty ? 0 : Double(tempos.reduce(0, +)) / Double(tempos.count)
        let minTempo = tempos.min() ?? 0
        let maxTempo = tempos.max() ?? 0

        var tempoDistribution: [LibraryStatistics.TempoRange: Int] = [:]
        for range in LibraryStatistics.TempoRange.ranges {
            let count = tempos.filter { $0 >= range.min && $0 <= range.max }.count
            tempoDistribution[range] = count
        }

        // 키 분석
        var keyDistribution: [String: Int] = [:]
        for song in songs {
            if let key = song.key {
                keyDistribution[key, default: 0] += 1
            }
        }
        let mostUsedKey = keyDistribution.max(by: { $0.value < $1.value })?.key

        // 시간 분석
        let calendar = Calendar.current
        let now = Date()
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: now)!
        let monthAgo = calendar.date(byAdding: .day, value: -30, to: now)!

        let songsAddedThisWeek = songs.filter { $0.createdAt >= weekAgo }.count
        let songsAddedThisMonth = songs.filter { $0.createdAt >= monthAgo }.count

        var monthlyAdditions: [LibraryStatistics.MonthYear: Int] = [:]
        for song in songs {
            let components = calendar.dateComponents([.year, .month], from: song.createdAt)
            let monthYear = LibraryStatistics.MonthYear(month: components.month!, year: components.year!)
            monthlyAdditions[monthYear, default: 0] += 1
        }

        // 사용 패턴
        let songUsage = songs.map { ($0, $0.usageCount) }
        let topUsedSongs = songUsage.sorted { $0.1 > $1.1 }.prefix(10).map { $0 }

        let unusedSongs = songs.filter { song in
            guard let lastUsed = song.setlistItems?.compactMap({ $0.setlist?.updatedAt }).max() else {
                return song.createdAt < monthAgo  // 생성 후 한 번도 안 쓴 경우
            }
            return lastUsed < monthAgo
        }

        let averageSetlistLength = setlists.isEmpty ? 0 : Double(setlists.map { $0.items?.count ?? 0 }.reduce(0, +)) / Double(setlists.count)

        // 총 공연 시간 추정 (템포 120 = 4분 가정)
        let totalPerformanceTime = setlists.reduce(0.0) { total, setlist in
            let setlistTime = (setlist.items ?? []).compactMap { item -> TimeInterval? in
                guard let tempo = item.song?.tempo else { return nil }
                return 4.0 * 60.0 * (120.0 / Double(tempo))  // 템포에 따른 시간 조정
            }.reduce(0, +)
            return total + setlistTime
        }

        return LibraryStatistics(
            totalSongs: totalSongs,
            totalSetlists: totalSetlists,
            totalTags: totalTags,
            totalFolders: totalFolders,
            averageTempo: averageTempo,
            minTempo: minTempo,
            maxTempo: maxTempo,
            tempoDistribution: tempoDistribution,
            keyDistribution: keyDistribution,
            mostUsedKey: mostUsedKey,
            songsAddedThisWeek: songsAddedThisWeek,
            songsAddedThisMonth: songsAddedThisMonth,
            monthlyAdditions: monthlyAdditions,
            topUsedSongs: topUsedSongs,
            unusedSongs: unusedSongs,
            averageSetlistLength: averageSetlistLength,
            totalPerformanceTime: totalPerformanceTime
        )
    }
}
```

---

### UI 컴포넌트

#### 1. StatisticsDashboardView.swift
```swift
import SwiftUI
import Charts

struct StatisticsDashboardView: View {
    @Query private var songs: [Song]
    @Query private var setlists: [Setlist]
    @Query private var tags: [Tag]
    @Query private var folders: [Folder]

    @State private var statistics: LibraryStatistics?

    var body: some View {
        ScrollView {
            if let stats = statistics {
                LazyVStack(spacing: 20) {
                    // 기본 통계 카드
                    StatisticsGridView(stats: stats)

                    // 템포 분포 차트
                    TempoDistributionChart(distribution: stats.tempoDistribution)

                    // 키 분포 차트
                    KeyDistributionChart(distribution: stats.keyDistribution)

                    // 월별 추가 곡 차트
                    MonthlyAdditionsChart(additions: stats.monthlyAdditions)

                    // Top 10 곡
                    TopSongsListView(topSongs: stats.topUsedSongs)

                    // 미사용 곡
                    UnusedSongsListView(unusedSongs: stats.unusedSongs)
                }
                .padding()
            } else {
                ProgressView("Calculating statistics...")
            }
        }
        .navigationTitle("Statistics")
        .task {
            calculateStatistics()
        }
    }

    private func calculateStatistics() {
        Task {
            let stats = StatisticsService.calculateStatistics(
                songs: songs,
                setlists: setlists,
                tags: tags,
                folders: folders
            )
            await MainActor.run {
                self.statistics = stats
            }
        }
    }
}

struct StatisticsGridView: View {
    let stats: LibraryStatistics

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            StatCard(title: "Total Songs", value: "\(stats.totalSongs)", icon: "music.note", color: .blue)
            StatCard(title: "Total Setlists", value: "\(stats.totalSetlists)", icon: "list.bullet", color: .green)
            StatCard(title: "Tags", value: "\(stats.totalTags)", icon: "tag", color: .orange)
            StatCard(title: "Folders", value: "\(stats.totalFolders)", icon: "folder", color: .purple)
            StatCard(title: "Avg Tempo", value: "\(Int(stats.averageTempo))", icon: "metronome", color: .red)
            StatCard(title: "Most Used Key", value: stats.mostUsedKey ?? "N/A", icon: "music.note.list", color: .pink)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Spacer()
            }

            Text(value)
                .font(.title)
                .fontWeight(.bold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}
```

#### 2. Charts (Swift Charts)
```swift
struct TempoDistributionChart: View {
    let distribution: [LibraryStatistics.TempoRange: Int]

    var body: some View {
        VStack(alignment: .leading) {
            Text("Tempo Distribution")
                .font(.headline)
                .padding(.horizontal)

            Chart {
                ForEach(LibraryStatistics.TempoRange.ranges, id: \.label) { range in
                    BarMark(
                        x: .value("Tempo", range.label),
                        y: .value("Count", distribution[range] ?? 0)
                    )
                    .foregroundStyle(.accentGold)
                }
            }
            .frame(height: 200)
            .padding()
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}

struct MonthlyAdditionsChart: View {
    let additions: [LibraryStatistics.MonthYear: Int]

    var sortedData: [(MonthYear, Int)] {
        additions.sorted { $0.key.year < $1.key.year || ($0.key.year == $1.key.year && $0.key.month < $1.key.month) }
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text("Songs Added per Month")
                .font(.headline)
                .padding(.horizontal)

            Chart {
                ForEach(sortedData.suffix(6), id: \.0) { monthYear, count in
                    LineMark(
                        x: .value("Month", monthYear.displayName),
                        y: .value("Count", count)
                    )
                    .foregroundStyle(.accentGold)

                    PointMark(
                        x: .value("Month", monthYear.displayName),
                        y: .value("Count", count)
                    )
                    .foregroundStyle(.accentGold)
                }
            }
            .frame(height: 200)
            .padding()
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
}
```

---

### 구현 순서

#### Week 4 (5일)

**Day 1-2: 통계 계산 엔진**
- [ ] LibraryStatistics struct 정의
- [ ] StatisticsService 생성
- [ ] 기본 통계 계산 로직
- [ ] 시간별 분석 로직 (월별, 주별)
- [ ] 사용 패턴 분석 로직
- [ ] 단위 테스트

**Day 3-4: Dashboard UI**
- [ ] StatisticsDashboardView 레이아웃
- [ ] StatisticsGridView (카드 레이아웃)
- [ ] Swift Charts 통합
  - [ ] TempoDistributionChart
  - [ ] KeyDistributionChart
  - [ ] MonthlyAdditionsChart
- [ ] 반응형 디자인 (iPad/iPhone)
- [ ] RootView에 통계 탭 추가

**Day 5: 추천 & 인사이트 (선택 사항)**
- [ ] TopSongsListView
- [ ] UnusedSongsListView
- [ ] 추천 알고리즘 (간단한 휴리스틱)
- [ ] 통합 및 테스트

---

### 기술적 고려사항

#### 성능
```swift
// 통계는 캐싱 (5분 간격 갱신)
class StatisticsCache {
    private var cachedStats: LibraryStatistics?
    private var lastUpdate: Date?

    func getStatistics(
        songs: [Song],
        setlists: [Setlist],
        tags: [Tag],
        folders: [Folder]
    ) -> LibraryStatistics {
        if let cached = cachedStats,
           let lastUpdate = lastUpdate,
           Date().timeIntervalSince(lastUpdate) < 300 {  // 5분 캐시
            return cached
        }

        // 백그라운드에서 계산
        let stats = StatisticsService.calculateStatistics(
            songs: songs,
            setlists: setlists,
            tags: tags,
            folders: folders
        )

        cachedStats = stats
        lastUpdate = Date()

        return stats
    }
}
```

#### Swift Charts 요구사항
- **iOS 16+**: Swift Charts는 iOS 16부터 사용 가능
- **대안**: iOS 15 지원 시 서드파티 차트 라이브러리 고려

---

### 테스트 시나리오

#### 단위 테스트
- [ ] 통계 계산 정확성
- [ ] 템포/키 분포 계산
- [ ] 월별 집계

#### 성능 테스트
- [ ] 1000개 곡 통계 계산 시간
- [ ] 캐싱 효과 검증

#### UI 테스트
- [ ] 차트 렌더링
- [ ] 드릴다운 네비게이션

---

## 구현 로드맵

### 타임라인 & 우선순위

| Phase | 기능 | 우선순위 | 예상 시간 | 누적 시간 | 시작일 | 완료 목표일 |
|-------|------|---------|----------|-----------|--------|------------|
| **Phase 1** | 🏷️ 태그 시스템 | ⭐⭐⭐⭐⭐ | 1주 (16-22h) | 1주 | TBD | TBD+1주 |
| **Phase 2** | 📁 폴더/카테고리 | ⭐⭐⭐⭐ | 1주 (23-31h) | 2주 | TBD+1주 | TBD+2주 |
| **Phase 3** | 🔍 정렬 & 즐겨찾기 | ⭐⭐⭐ | 3-4일 (11-15h) | 2.5주 | TBD+2주 | TBD+2.5주 |
| **Phase 4** | 📊 통계 대시보드 | ⭐⭐ | 1주 (24-31h) | 3.5주 | TBD+2.5주 | TBD+3.5주 |

**전체 예상 시간**: **74-99시간** (약 3.5-4주)

---

### 권장 구현 순서

#### 옵션 A: 단계적 접근 (안정적)
```
1. Phase 3 (즐겨찾기 + 정렬) → 빠른 가치 제공
2. Phase 1 (태그) → 핵심 기능
3. Phase 2 (폴더) → 계층 구조
4. Phase 4 (통계) → 인사이트
```
**장점**: 빠른 피드백, 점진적 개선
**단점**: 아키텍처 변경 횟수 많음

#### 옵션 B: 핵심 우선 (추천) ⭐
```
1. Phase 1 (태그) → 가장 영향력 큼
2. Phase 3 (정렬 & 즐겨찾기) → 보완
3. Phase 2 (폴더) → 확장
4. Phase 4 (통계) → 최종
```
**장점**: 견고한 기반, 확장 용이
**단점**: 초기 결과까지 시간 소요

#### 옵션 C: MVP 접근 (빠른 시작)
```
1. 즐겨찾기 + 기본 정렬 (Phase 3 일부)
2. 태그 기본 (Phase 1 일부)
3. 사용자 피드백 기반 추가 개발
```
**장점**: 최소 시간으로 가치 제공
**단점**: 추후 리팩토링 필요

---

### Quick Wins (우선 구현 추천)

시간 대비 가치가 높은 기능들:

| 기능 | Phase | 시간 | 우선순위 | 이유 |
|-----|-------|------|---------|------|
| **즐겨찾기** | 3 | 2-3h | ⚡⚡⚡ | 즉시 유용, 구현 간단 |
| **정렬 옵션** | 3 | 3-4h | ⚡⚡⚡ | 기존 UI 최소 변경 |
| **태그 기본** | 1 | 1-2일 | ⚡⚡ | 모델 + 기본 UI만 |

---

## 기술적 고려사항

### SwiftData 마이그레이션 전략

#### 경량 마이그레이션 (Lightweight Migration)
- **적용**: Phase 1 (Tag), Phase 2 (Folder), Phase 3 (즐겨찾기)
- **조건**: 새 모델 추가, 옵셔널 속성 추가
- **영향**: 기존 데이터 보존, 자동 마이그레이션

```swift
// 마이그레이션 체크
let schema = Schema([
    Song.self,
    Setlist.self,
    Tag.self,      // 새로 추가
    Folder.self,   // 새로 추가
    // ...
])

let config = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    cloudKitDatabase: .automatic
)
```

#### 커스텀 마이그레이션 (필요 시)
- **적용**: 복잡한 데이터 변환이 필요한 경우
- **예**: 기존 notes 필드 → 새 Note 모델로 분리

---

### CloudKit 호환성

#### Private Database
- **Folder**: 사용자별 폴더 구조
- **SavedFilter**: 사용자별 저장 필터
- **통계**: 계산된 값, 저장 안 함

#### Public Database
- **Tag**: 공유 시 태그도 함께 전달
- **isFavorite**: 공유 시 제외 (수신자가 별도 설정)

```swift
// CloudKitSharingService.swift
func exportSongToPublic(song: Song) {
    // ...

    // 태그는 포함
    if let tags = song.tags {
        let tagRecords = tags.map { convertToRecord(tag: $0) }
        record["tags"] = tagRecords as CKRecordValue
    }

    // 폴더는 제외
    record["folder"] = nil

    // 즐겨찾기는 제외
    record["isFavorite"] = false
}
```

---

### 성능 최적화 전략

#### 인덱싱
```swift
@Model
final class Tag {
    @Attribute(.unique) var name: String = ""  // 인덱스 자동 생성
}

@Model
final class Song {
    @Attribute(.indexed) var isFavorite: Bool = false  // 필터 성능 향상
}
```

#### 캐싱
- **통계**: 5분 간격 갱신
- **폴더 트리**: 5분 간격 갱신
- **자주 사용하는 태그**: 메모리 캐싱

#### Lazy Loading
```swift
// 대량 태그 시 페이징
@Query(
    filter: #Predicate<Tag> { _ in true },
    sort: [SortDescriptor(\.usageCount, order: .reverse)],
    fetchLimit: 20  // 상위 20개만
)
private var topTags: [Tag]
```

---

### 접근성 (Accessibility)

#### VoiceOver 지원
```swift
// TagChip.swift
TagChip(tag: tag)
    .accessibilityLabel("\(tag.name) tag")
    .accessibilityHint("Double tap to filter by this tag")
    .accessibilityAddTraits(.isButton)

// FavoriteToggleButton.swift
FavoriteToggleButton(song: song)
    .accessibilityLabel(song.isFavorite ? "Remove from favorites" : "Add to favorites")
    .accessibilityHint("Double tap to toggle favorite status")
```

#### 다크 모드
- 모든 색상은 adaptive colors 사용
- 차트는 다크 모드에서 가독성 유지

---

### 테스트 전략

#### 단위 테스트
```swift
// TagTests.swift
func testTagCreation() {
    let tag = Tag(name: "Gospel", colorHex: "#FF0000")
    XCTAssertEqual(tag.name, "Gospel")
    XCTAssertEqual(tag.colorHex, "#FF0000")
    XCTAssertEqual(tag.usageCount, 0)
}

func testTagValidation() {
    let tag = Tag(name: "", colorHex: "#FF0000")
    XCTAssertThrowsError(try tag.validate())
}
```

#### 통합 테스트
```swift
// TagFilterTests.swift
func testTagFilterAND() {
    // Given: 3개 태그, 2개 곡 (각각 다른 태그)
    // When: 태그 A AND B로 필터
    // Then: 두 태그 모두 가진 곡만 표시
}
```

#### UI 테스트
```swift
// TagManagementUITests.swift
func testAddTag() {
    app.buttons["Add Tag"].tap()
    app.textFields["Tag Name"].typeText("Gospel")
    // 색상 선택
    app.buttons["Save"].tap()
    XCTAssertTrue(app.staticTexts["Gospel"].exists)
}
```

---

### 에러 처리

#### ValidationError 확장
```swift
// Models/Enums/ValidationError.swift에 추가
enum ValidationError: LocalizedError {
    // 기존 에러들...

    // Phase 1: 태그
    case emptyTagName
    case tagNameTooLong
    case duplicateTagName

    // Phase 2: 폴더
    case emptyFolderName
    case circularFolderReference
    case folderDepthExceeded
    case cannotDeleteSystemFolder
    case folderHasSubfolders

    var errorDescription: String? {
        switch self {
        case .emptyTagName:
            return "Tag name cannot be empty"
        case .tagNameTooLong:
            return "Tag name is too long (max 20 characters)"
        case .duplicateTagName:
            return "A tag with this name already exists"
        case .circularFolderReference:
            return "Folder cannot be its own parent"
        case .folderDepthExceeded:
            return "Maximum folder depth (2 levels) exceeded"
        case .cannotDeleteSystemFolder:
            return "System folders cannot be deleted"
        case .folderHasSubfolders:
            return "Cannot delete folder with subfolders"
        default:
            return "An error occurred"
        }
    }
}
```

---

## 마일스톤 체크리스트

### Phase 1: 태그 시스템
- [ ] Tag 모델 생성 및 관계 설정
- [ ] TagManagementView 구현
- [ ] TagSelectionSheet 구현
- [ ] TagFilterView 구현
- [ ] TagChip 컴포넌트
- [ ] SongListView/SetlistListView 통합
- [ ] CloudKit 동기화 테스트
- [ ] 전체 통합 테스트

### Phase 2: 폴더/카테고리
- [ ] Folder 모델 생성 및 계층 구조
- [ ] 시스템 폴더 자동 생성
- [ ] FolderListView 구현 (iPhone)
- [ ] FolderSidebarView 구현 (iPad)
- [ ] FolderManagementView 구현
- [ ] FolderSelectionSheet 구현
- [ ] 드래그 앤 드롭 (iPad)
- [ ] 전체 통합 테스트

### Phase 3: 정렬 & 즐겨찾기
- [ ] SongSortOption enum 및 구현
- [ ] SortMenuView 구현
- [ ] isFavorite 필드 추가
- [ ] FavoriteToggleButton 구현
- [ ] 즐겨찾기 필터 통합
- [ ] SavedFilter 모델 (선택)
- [ ] SavedFilterManagementView (선택)
- [ ] 전체 통합 테스트

### Phase 4: 통계 대시보드
- [ ] LibraryStatistics struct 정의
- [ ] StatisticsService 구현
- [ ] StatisticsDashboardView 레이아웃
- [ ] Swift Charts 통합
- [ ] TopSongsListView 구현
- [ ] UnusedSongsListView 구현
- [ ] 캐싱 전략 구현
- [ ] 전체 통합 테스트

---

## 참고 자료

### SwiftData
- [Apple SwiftData Documentation](https://developer.apple.com/documentation/swiftdata)
- [SwiftData Migration Guide](https://developer.apple.com/documentation/swiftdata/migrating-data)

### Swift Charts
- [Swift Charts Documentation](https://developer.apple.com/documentation/charts)
- [WWDC 2022: Hello Swift Charts](https://developer.apple.com/videos/play/wwdc2022/10136/)

### CloudKit
- [CloudKit Best Practices](https://developer.apple.com/documentation/cloudkit/designing_and_creating_a_cloudkit_database)
- [Sharing CloudKit Data with Other iCloud Users](https://developer.apple.com/documentation/cloudkit/shared_records)

---

## 변경 이력

| 날짜 | 버전 | 변경 사항 | 작성자 |
|-----|------|----------|--------|
| 2026-01-14 | 1.0 | 초기 계획 수립 | Claude Code |

---

## 라이선스 & 크레딧

**작성**: Claude Sonnet 4.5
**프로젝트**: Musicon
**문서 타입**: 기술 설계 문서 (Technical Design Document)

---

**다음 단계**:
이 계획을 바탕으로 Phase를 선택하여 구현을 시작하거나, 추가 논의가 필요한 부분을 검토합니다.
