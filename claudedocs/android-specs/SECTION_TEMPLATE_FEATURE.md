# 섹션 세트 (Section Template) 기능 명세서

## 📋 개요

**섹션 세트**는 자주 사용하는 곡 구조 패턴을 미리 저장해두고, 새 곡이나 콘티 아이템을 만들 때 한 번에 적용할 수 있는 기능입니다.

### 사용 예시
예를 들어 "일반 찬양곡" 패턴이 항상 `I → V → C → V → C → O` 라면, 이를 세트로 저장해두고 버튼 한 번으로 적용할 수 있습니다.

---

## 🎯 핵심 가치

### 문제점
- 곡마다 비슷한 구조를 매번 반복적으로 입력해야 함
- 섹션을 하나씩 추가하는 것이 번거로움
- 팀 내에서 공통으로 사용하는 구조 패턴을 공유하기 어려움

### 해결책
- 자주 사용하는 구조를 **세트로 저장**
- **한 번의 탭**으로 전체 구조 적용
- 곡 생성, 곡 편집, 콘티 편집 모두에서 사용 가능

---

## 📊 데이터 모델

### 1. SectionTemplate (섹션 세트)
```swift
class SectionTemplate {
    id: UUID               // 고유 ID
    name: String           // 세트 이름 (예: "일반 찬양곡", "빠른 찬양")
    order: Int             // 목록 정렬 순서
    createdAt: Date        // 생성 날짜
    items: [TemplateSectionItem]  // 포함된 섹션들

    // 계산 속성
    previewText: String    // 미리보기 (예: "I - V - C - V - C - O")
    itemCount: Int         // 섹션 개수
}
```

### 2. TemplateSectionItem (세트 내 섹션 항목)
```swift
class TemplateSectionItem {
    id: UUID                   // 고유 ID
    order: Int                 // 섹션 순서
    sectionType: SectionType   // 섹션 타입 (I, V, C, B, P, O, custom)
    customSectionName: String? // 커스텀 섹션일 경우 이름
    template: SectionTemplate  // 상위 템플릿 (역참조)

    // 계산 속성
    displayName: String        // 표시할 이름
}
```

### 안드로이드 Room 엔티티 예시
```kotlin
@Entity(tableName = "section_templates")
data class SectionTemplate(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val name: String,
    val order: Int,
    val createdAt: Long = System.currentTimeMillis()
)

@Entity(
    tableName = "template_section_items",
    foreignKeys = [
        ForeignKey(
            entity = SectionTemplate::class,
            parentColumns = ["id"],
            childColumns = ["templateId"],
            onDelete = ForeignKey.CASCADE
        )
    ]
)
data class TemplateSectionItem(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val templateId: String,
    val order: Int,
    val sectionType: String,  // "I", "V", "C", "B", "P", "O", "custom"
    val customSectionName: String? = null
)

// DAO with Relation
data class SectionTemplateWithItems(
    @Embedded val template: SectionTemplate,
    @Relation(
        parentColumn = "id",
        entityColumn = "templateId"
    )
    val items: List<TemplateSectionItem>
)
```

---

## 🔧 주요 기능

### 1. 섹션 세트 생성
**위치**: 설정 → 섹션 세트 → + 버튼

**기능**:
- 세트 이름 입력
- 섹션 추가 (빠른 추가 버튼 또는 자유 입력)
- 드래그 앤 드롭으로 순서 조정
- 섹션 삭제

**UI 구성**:
```
┌─────────────────────────────┐
│ 새 섹션 세트               │
├─────────────────────────────┤
│ 세트 이름                   │
│ ┌───────────────────────┐   │
│ │ 일반 찬양곡           │   │
│ └───────────────────────┘   │
│                             │
│ 섹션 구조                   │
│ ┌───────────────────────┐   │
│ │ [I] [V] [C] [자율+] │   │  ← 빠른 추가 버튼
│ └───────────────────────┘   │
│                             │
│ ╔═══════════════════════╗   │
│ ║ 1. [I]  ☰  🗑️        ║   │  ← 드래그 핸들, 삭제
│ ║ 2. [V]  ☰  🗑️        ║   │
│ ║ 3. [C]  ☰  🗑️        ║   │
│ ║ 4. [V]  ☰  🗑️        ║   │
│ ║ 5. [C]  ☰  🗑️        ║   │
│ ║ 6. [O]  ☰  🗑️        ║   │
│ ╚═══════════════════════╝   │
│                             │
│         [저장]  [취소]      │
└─────────────────────────────┘
```

### 2. 섹션 세트 목록
**위치**: 설정 → 섹션 세트

**기능**:
- 저장된 세트 목록 표시
- 각 세트의 미리보기 (I - V - C - V - C - O)
- 탭하여 편집
- 스와이프하여 삭제
- 드래그하여 순서 변경

**목록 아이템 UI**:
```
┌─────────────────────────────┐
│ [📚] 일반 찬양곡            │
│      I - V - C - V - C - O  │  ← 미리보기
│      6개 섹션               │
├─────────────────────────────┤
│ [📚] 빠른 찬양              │
│      V - C - V - C          │
│      4개 섹션               │
├─────────────────────────────┤
│ [📚] 경배와 찬양            │
│      I - V - V - C - B - C  │
│      6개 섹션               │
└─────────────────────────────┘
```

### 3. 세트 적용 - 곡 생성 시
**위치**: 새 곡 만들기 → 구조 섹션

**동작**:
```
1. 구조 섹션 상단에 [📚] 세트 적용 버튼 표시
2. 버튼 탭 → 세트 목록 시트 표시
3. 세트 선택 → 해당 구조가 곡에 자동 추가
```

**적용 시트 UI**:
```
┌─────────────────────────────┐
│ 섹션 세트 적용              │
├─────────────────────────────┤
│ ● 일반 찬양곡               │
│   I - V - C - V - C - O     │
│   6개 섹션                  │
├─────────────────────────────┤
│ ● 빠른 찬양                 │
│   V - C - V - C             │
│   4개 섹션                  │
├─────────────────────────────┤
│          [취소]             │
└─────────────────────────────┘
```

### 4. 세트 적용 - 곡 편집 시
**위치**: 곡 상세 → 구조 섹션

**동작**:
- 기존 섹션이 있어도 덮어쓰기 (확인 다이얼로그 표시)
- 적용 후 개별 섹션 추가/삭제/순서 변경 가능

### 5. 세트 적용 - 콘티 편집 시
**위치**: 콘티 아이템 편집 → 구조 섹션

**동작**:
- 곡 편집과 동일한 방식으로 작동
- 콘티별로 독립적인 구조 관리

---

## 🎨 UX 플로우

### 세트 생성 플로우
```
설정 화면
  ↓
섹션 세트 메뉴
  ↓
+ 버튼 탭
  ↓
세트 이름 입력
  ↓
섹션 추가 (빠른 추가 또는 자유 입력)
  ↓
순서 조정 (드래그 앤 드롭)
  ↓
저장
  ↓
목록으로 돌아감
```

### 세트 적용 플로우
```
새 곡 만들기 / 곡 편집
  ↓
구조 섹션
  ↓
[📚] 세트 적용 버튼 탭
  ↓
세트 목록 시트 표시
  ↓
원하는 세트 선택
  ↓
구조에 자동 적용
  ↓
필요 시 추가 편집
```

---

## 💻 안드로이드 구현 가이드

### 1. 데이터 레이어

#### Room Database
```kotlin
// Dao
@Dao
interface SectionTemplateDao {
    @Transaction
    @Query("SELECT * FROM section_templates ORDER BY `order` ASC")
    fun getAllTemplatesWithItems(): Flow<List<SectionTemplateWithItems>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertTemplate(template: SectionTemplate): Long

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertItems(items: List<TemplateSectionItem>)

    @Transaction
    suspend fun insertTemplateWithItems(
        template: SectionTemplate,
        items: List<TemplateSectionItem>
    ) {
        insertTemplate(template)
        insertItems(items)
    }

    @Delete
    suspend fun deleteTemplate(template: SectionTemplate)

    @Query("UPDATE section_templates SET `order` = :order WHERE id = :id")
    suspend fun updateOrder(id: String, order: Int)
}
```

#### Repository
```kotlin
class SectionTemplateRepository(
    private val dao: SectionTemplateDao
) {
    val allTemplates: Flow<List<SectionTemplateWithItems>> =
        dao.getAllTemplatesWithItems()

    suspend fun createTemplate(
        name: String,
        sections: List<Pair<String, String?>> // (sectionType, customName)
    ) {
        val template = SectionTemplate(
            name = name,
            order = getNextOrder()
        )

        val items = sections.mapIndexed { index, (type, customName) ->
            TemplateSectionItem(
                templateId = template.id,
                order = index,
                sectionType = type,
                customSectionName = customName
            )
        }

        dao.insertTemplateWithItems(template, items)
    }

    suspend fun applySectionTemplate(
        templateId: String,
        targetSongId: String
    ) {
        // 템플릿의 섹션들을 곡에 복사
        val template = dao.getTemplateWithItems(templateId)
        val songSections = template.items.map { item ->
            SongSection(
                songId = targetSongId,
                order = item.order,
                type = item.sectionType,
                customName = item.customSectionName
            )
        }
        songDao.replaceSections(targetSongId, songSections)
    }
}
```

### 2. ViewModel

```kotlin
class SectionTemplateViewModel(
    private val repository: SectionTemplateRepository
) : ViewModel() {

    val templates: StateFlow<List<SectionTemplateWithItems>> =
        repository.allTemplates.stateIn(
            viewModelScope,
            SharingStarted.WhileSubscribed(5000),
            emptyList()
        )

    fun createTemplate(name: String, sections: List<SectionData>) {
        viewModelScope.launch {
            repository.createTemplate(
                name = name,
                sections = sections.map { it.type to it.customName }
            )
        }
    }

    fun applyTemplate(templateId: String, targetSongId: String) {
        viewModelScope.launch {
            repository.applySectionTemplate(templateId, targetSongId)
        }
    }

    fun deleteTemplate(template: SectionTemplate) {
        viewModelScope.launch {
            repository.deleteTemplate(template)
        }
    }

    fun reorderTemplates(from: Int, to: Int) {
        viewModelScope.launch {
            val currentTemplates = templates.value.toMutableList()
            val item = currentTemplates.removeAt(from)
            currentTemplates.add(to, item)

            currentTemplates.forEachIndexed { index, template ->
                repository.updateOrder(template.template.id, index)
            }
        }
    }
}
```

### 3. UI 레이어 (Jetpack Compose)

#### 세트 목록 화면
```kotlin
@Composable
fun SectionTemplateListScreen(
    viewModel: SectionTemplateViewModel = hiltViewModel(),
    onNavigateToCreate: () -> Unit,
    onNavigateToEdit: (String) -> Unit
) {
    val templates by viewModel.templates.collectAsState()

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("섹션 세트") },
                actions = {
                    IconButton(onClick = onNavigateToCreate) {
                        Icon(Icons.Default.Add, "새 세트")
                    }
                }
            )
        }
    ) { padding ->
        if (templates.isEmpty()) {
            EmptyTemplateState(modifier = Modifier.padding(padding))
        } else {
            LazyColumn(modifier = Modifier.padding(padding)) {
                items(
                    items = templates,
                    key = { it.template.id }
                ) { templateWithItems ->
                    SectionTemplateItem(
                        template = templateWithItems,
                        onClick = { onNavigateToEdit(templateWithItems.template.id) },
                        onDelete = { viewModel.deleteTemplate(templateWithItems.template) }
                    )
                }
            }
        }
    }
}

@Composable
fun SectionTemplateItem(
    template: SectionTemplateWithItems,
    onClick: () -> Unit,
    onDelete: () -> Unit
) {
    val dismissState = rememberSwipeToDismissBoxState(
        confirmValueChange = {
            if (it == SwipeToDismissBoxValue.EndToStart) {
                onDelete()
                true
            } else false
        }
    )

    SwipeToDismissBox(
        state = dismissState,
        backgroundContent = {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color.Red),
                contentAlignment = Alignment.CenterEnd
            ) {
                Icon(
                    Icons.Default.Delete,
                    contentDescription = "삭제",
                    modifier = Modifier.padding(16.dp),
                    tint = Color.White
                )
            }
        }
    ) {
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 8.dp)
                .clickable(onClick = onClick)
        ) {
            Column(modifier = Modifier.padding(16.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        Icons.Default.List,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.primary
                    )
                    Spacer(modifier = Modifier.width(12.dp))
                    Text(
                        text = template.template.name,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold
                    )
                }

                Spacer(modifier = Modifier.height(8.dp))

                // 미리보기
                Text(
                    text = template.previewText,
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )

                Text(
                    text = "${template.items.size}개 섹션",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

// 미리보기 텍스트 생성
val SectionTemplateWithItems.previewText: String
    get() = items.sortedBy { it.order }
        .joinToString(" - ") {
            it.customSectionName ?: it.sectionType
        }
```

#### 세트 생성/편집 화면
```kotlin
@Composable
fun AddEditTemplateScreen(
    templateId: String? = null,
    viewModel: SectionTemplateViewModel = hiltViewModel(),
    onNavigateBack: () -> Unit
) {
    var name by remember { mutableStateOf("") }
    var sections by remember { mutableStateOf<List<SectionData>>(emptyList()) }
    var showSectionPicker by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(if (templateId == null) "새 세트" else "세트 편집") },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.Default.ArrowBack, "뒤로")
                    }
                },
                actions = {
                    TextButton(
                        onClick = {
                            viewModel.createTemplate(name, sections)
                            onNavigateBack()
                        },
                        enabled = name.isNotBlank() && sections.isNotEmpty()
                    ) {
                        Text("저장")
                    }
                }
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .padding(padding)
                .fillMaxSize()
        ) {
            // 세트 이름
            OutlinedTextField(
                value = name,
                onValueChange = { name = it },
                label = { Text("세트 이름") },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(16.dp)
            )

            // 빠른 추가 버튼들
            Text(
                text = "섹션 구조",
                style = MaterialTheme.typography.titleMedium,
                modifier = Modifier.padding(horizontal = 16.dp)
            )

            LazyRow(
                modifier = Modifier.padding(16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                items(SectionType.values()) { type ->
                    AssistChip(
                        onClick = {
                            sections = sections + SectionData(
                                order = sections.size,
                                type = type.name,
                                customName = null
                            )
                        },
                        label = { Text(type.displayName) }
                    )
                }

                item {
                    AssistChip(
                        onClick = { showSectionPicker = true },
                        label = { Text("자율 +") }
                    )
                }
            }

            // 섹션 목록 (드래그 가능)
            ReorderableList(
                items = sections,
                onMove = { from, to ->
                    sections = sections.toMutableList().apply {
                        add(to, removeAt(from))
                    }.mapIndexed { index, section ->
                        section.copy(order = index)
                    }
                },
                onDelete = { section ->
                    sections = sections.filter { it != section }
                }
            ) { section ->
                SectionItemRow(
                    section = section,
                    onDelete = {
                        sections = sections.filter { it != section }
                    }
                )
            }
        }
    }

    if (showSectionPicker) {
        SectionPickerDialog(
            onDismiss = { showSectionPicker = false },
            onSectionSelected = { type, customName ->
                sections = sections + SectionData(
                    order = sections.size,
                    type = type,
                    customName = customName
                )
                showSectionPicker = false
            }
        )
    }
}
```

#### 세트 적용 시트
```kotlin
@Composable
fun ApplySectionTemplateSheet(
    viewModel: SectionTemplateViewModel = hiltViewModel(),
    targetSongId: String,
    onDismiss: () -> Unit,
    onApplied: () -> Unit
) {
    val templates by viewModel.templates.collectAsState()

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(modifier = Modifier.padding(16.dp)) {
            Text(
                text = "섹션 세트 적용",
                style = MaterialTheme.typography.titleLarge,
                modifier = Modifier.padding(bottom = 16.dp)
            )

            LazyColumn {
                items(templates) { template ->
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 8.dp)
                            .clickable {
                                viewModel.applyTemplate(
                                    template.template.id,
                                    targetSongId
                                )
                                onApplied()
                                onDismiss()
                            }
                    ) {
                        Column(modifier = Modifier.padding(16.dp)) {
                            Text(
                                text = template.template.name,
                                style = MaterialTheme.typography.titleMedium,
                                fontWeight = FontWeight.Bold
                            )
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = template.previewText,
                                style = MaterialTheme.typography.bodyMedium
                            )
                            Text(
                                text = "${template.items.size}개 섹션",
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            TextButton(
                onClick = onDismiss,
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("취소")
            }
        }
    }
}
```

---

## 🎯 핵심 구현 포인트

### 1. 드래그 앤 드롭 순서 변경
- iOS: `.onMove` modifier 사용
- Android: `ReorderableList` 또는 `LazyColumn` + drag gesture

### 2. 빠른 추가 버튼
- 기본 섹션 타입 버튼들을 수평 스크롤로 배치
- 각 버튼 탭 시 즉시 목록에 추가

### 3. 세트 적용 시 기존 섹션 처리
- 경고 다이얼로그: "기존 구조를 덮어쓰시겠습니까?"
- 확인 시 기존 섹션 삭제 후 템플릿 적용

### 4. 미리보기 텍스트 생성
```kotlin
fun generatePreview(items: List<TemplateSectionItem>): String {
    return items
        .sortedBy { it.order }
        .joinToString(" - ") {
            it.customSectionName ?: it.sectionType
        }
}
```

---

## ✅ 체크리스트

### 데이터 레이어
- [ ] SectionTemplate 엔티티 생성
- [ ] TemplateSectionItem 엔티티 생성
- [ ] Dao 메서드 구현 (CRUD + 순서 변경)
- [ ] Repository 구현
- [ ] ViewModel 구현

### UI 레이어
- [ ] 세트 목록 화면
- [ ] 세트 생성/편집 화면
- [ ] 드래그 앤 드롭 구현
- [ ] 빠른 추가 버튼 UI
- [ ] 세트 적용 바텀 시트
- [ ] 삭제 확인 다이얼로그
- [ ] 덮어쓰기 확인 다이얼로그

### 통합
- [ ] 설정 화면에 메뉴 추가
- [ ] 곡 생성 화면에 적용 버튼 추가
- [ ] 곡 편집 화면에 적용 버튼 추가
- [ ] 콘티 편집 화면에 적용 버튼 추가

---

## 📱 참고 스크린샷 위치

iOS 앱에서 확인할 수 있는 화면:
1. 설정 → 섹션 세트 (목록 화면)
2. + 버튼 → 새 세트 만들기 (생성 화면)
3. 새 곡 만들기 → 구조 섹션 → 📚 버튼 (적용 화면)

---

## 🔗 관련 파일 (iOS 참고용)

- Models:
  - `SectionTemplate.swift`
  - `TemplateSectionItem.swift`

- Views:
  - `SectionTemplateListView.swift`
  - `AddEditSectionTemplateView.swift`
  - `ApplyTemplateSheet.swift`
  - `ApplyTemplateToCreateView.swift`
  - `ApplyTemplateToSetlistItemView.swift`

---

## 💡 추가 개선 아이디어

1. **공유 기능**: 팀 멤버와 세트 공유
2. **즐겨찾기**: 자주 쓰는 세트 상단 고정
3. **카테고리**: 세트를 카테고리별로 분류
4. **프리셋**: 앱에서 기본 제공하는 인기 패턴
5. **통계**: 각 세트의 사용 빈도 표시
