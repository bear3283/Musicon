# Musicon - Android 개발 가이드: 기능 명세

## 📚 곡 관리 (Song Management)

### 1. 곡 목록 화면

#### 기능 요구사항
- ✅ 모든 곡 목록 표시 (최신순)
- ✅ 검색 기능 (곡 제목 기준)
- ✅ 곡 추가 버튼
- ✅ 스와이프 삭제 기능
- ✅ 빈 상태 UI (ContentUnavailableView)

#### iOS 구현 참고
```swift
@Query(sort: \\Song.createdAt, order: .reverse) private var songs: [Song]
@State private var searchText = ""

var filteredSongs: [Song] {
    if searchText.isEmpty {
        return songs
    } else {
        return songs.filter { $0.title.localizedStandardContains(searchText) }
    }
}
```

#### Android 구현
```kotlin
@Composable
fun SongListScreen(
    viewModel: SongViewModel = hiltViewModel(),
    navController: NavController
) {
    val songs by viewModel.songs.collectAsState()
    val searchQuery by viewModel.searchQuery.collectAsState()

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("곡 목록") },
                actions = {
                    IconButton(onClick = { navController.navigate("song/create") }) {
                        Icon(Icons.Default.Add, contentDescription = "곡 추가")
                    }
                }
            )
        }
    ) { paddingValues ->
        Column(modifier = Modifier.padding(paddingValues)) {
            // 검색 바
            SearchBar(
                query = searchQuery,
                onQueryChange = { viewModel.updateSearchQuery(it) },
                placeholder = "곡 검색"
            )

            // 곡 목록
            if (songs.isEmpty()) {
                EmptyState(
                    icon = Icons.Default.MusicNote,
                    title = "등록된 곡이 없습니다",
                    description = "새 곡을 추가하여 시작하세요"
                )
            } else {
                LazyColumn {
                    items(
                        items = songs,
                        key = { it.id }
                    ) { song ->
                        SongListItem(
                            song = song,
                            onClick = { navController.navigate("song/${song.id}") },
                            onDelete = { viewModel.deleteSong(song) }
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun SongListItem(
    song: Song,
    onClick: () -> Unit,
    onDelete: () -> Unit
) {
    val dismissState = rememberDismissState(
        confirmValueChange = {
            if (it == DismissValue.DismissedToStart) {
                onDelete()
                true
            } else false
        }
    )

    SwipeToDismiss(
        state = dismissState,
        directions = setOf(DismissDirection.EndToStart),
        background = {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color.Red)
                    .padding(horizontal = Spacing.lg),
                contentAlignment = Alignment.CenterEnd
            ) {
                Icon(
                    imageVector = Icons.Default.Delete,
                    contentDescription = "삭제",
                    tint = Color.White
                )
            }
        }
    ) {
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = Spacing.lg, vertical = Spacing.sm)
                .clickable(onClick = onClick)
        ) {
            Column(modifier = Modifier.padding(Spacing.lg)) {
                Text(
                    text = song.title,
                    style = MaterialTheme.typography.titleMedium
                )

                Row(
                    modifier = Modifier.padding(top = Spacing.sm),
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    song.key?.let {
                        Badge(text = it, style = BadgeStyle.Code)
                    }
                    song.tempo?.let {
                        Badge(text = "$it BPM", style = BadgeStyle.Tempo)
                    }
                    song.timeSignature?.let {
                        Badge(text = it, style = BadgeStyle.Signature)
                    }
                }
            }
        }
    }
}
```

---

### 2. 곡 상세 화면

#### 기능 요구사항
- ✅ 곡 제목 (편집 모드)
- ✅ 키, 템포, 박자 표시 및 수정
- ✅ 메모 영역
- ✅ 곡 구조 (Sections) 표시
  - Drag & Drop으로 순서 변경
  - 추가/삭제 기능
  - FlowLayout으로 표현
- ✅ 악보 이미지 (최대 10장)
  - 갤러리에서 선택
  - 카메라로 촬영
  - 이미지 슬라이더 표시
- ✅ 편집/완료 모드 전환

#### iOS 구현 참고
```swift
@State private var isEditing = false
@State private var showingAddSection = false
@State private var showingImagePicker = false

ScrollView {
    VStack(alignment: .leading, spacing: 24) {
        // 곡 정보 섹션
        SongInfoSection(song: song, isEditing: $isEditing)

        Divider()

        // 곡 구조 섹션
        SongStructureSection(song: song, isEditing: $isEditing)

        Divider()

        // 악보 이미지 섹션
        SheetMusicSection(song: song, isEditing: $isEditing)
    }
}
.toolbar {
    ToolbarItem(placement: .topBarTrailing) {
        Button(isEditing ? "완료" : "편집") {
            isEditing.toggle()
        }
    }
}
```

#### Android 구현
```kotlin
@Composable
fun SongDetailScreen(
    songId: String,
    viewModel: SongViewModel = hiltViewModel(),
    navController: NavController
) {
    var isEditing by remember { mutableStateOf(false) }
    val song by viewModel.getSong(songId).collectAsState(initial = null)

    song?.let { currentSong ->
        Scaffold(
            topBar = {
                TopAppBar(
                    title = {
                        if (isEditing) {
                            TextField(
                                value = currentSong.title,
                                onValueChange = { viewModel.updateTitle(it) },
                                textStyle = MaterialTheme.typography.titleLarge
                            )
                        } else {
                            Text(currentSong.title)
                        }
                    },
                    navigationIcon = {
                        IconButton(onClick = { navController.navigateUp() }) {
                            Icon(Icons.Default.ArrowBack, contentDescription = "뒤로")
                        }
                    },
                    actions = {
                        TextButton(onClick = { isEditing = !isEditing }) {
                            Text(if (isEditing) "완료" else "편집")
                        }
                    }
                )
            }
        ) { paddingValues ->
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
                    .padding(Spacing.lg),
                verticalArrangement = Arrangement.spacedBy(Spacing.xl)
            ) {
                // 곡 정보
                item {
                    SongInfoSection(
                        song = currentSong,
                        isEditing = isEditing,
                        onUpdate = { viewModel.updateSong(it) }
                    )
                }

                item { Divider() }

                // 곡 구조
                item {
                    SongStructureSection(
                        sections = currentSong.sections,
                        isEditing = isEditing,
                        onSectionsReordered = { viewModel.updateSections(it) },
                        onAddSection = { /* 섹션 추가 다이얼로그 */ },
                        onDeleteSection = { viewModel.deleteSection(it) }
                    )
                }

                item { Divider() }

                // 악보 이미지
                item {
                    SheetMusicSection(
                        images = currentSong.sheetMusicImages,
                        isEditing = isEditing,
                        onAddImage = { viewModel.addSheetMusicImage(it) },
                        onDeleteImage = { viewModel.deleteSheetMusicImage(it) }
                    )
                }
            }
        }
    }
}

@Composable
fun SongInfoSection(
    song: Song,
    isEditing: Boolean,
    onUpdate: (Song) -> Unit
) {
    Column(verticalArrangement = Arrangement.spacedBy(Spacing.md)) {
        Text(
            text = "곡 정보",
            style = MaterialTheme.typography.titleMedium
        )

        // 키
        if (isEditing) {
            OutlinedTextField(
                value = song.key ?: "",
                onValueChange = { onUpdate(song.copy(key = it)) },
                label = { Text("키") },
                modifier = Modifier.fillMaxWidth()
            )
        } else {
            song.key?.let {
                Badge(text = it, style = BadgeStyle.Code, icon = Icons.Default.MusicNote)
            }
        }

        // 템포
        if (isEditing) {
            OutlinedTextField(
                value = song.tempo?.toString() ?: "",
                onValueChange = {
                    val tempo = it.toIntOrNull()
                    onUpdate(song.copy(tempo = tempo))
                },
                label = { Text("템포 (BPM)") },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                modifier = Modifier.fillMaxWidth()
            )
        } else {
            song.tempo?.let {
                Badge(text = "$it BPM", style = BadgeStyle.Tempo)
            }
        }

        // 박자
        if (isEditing) {
            OutlinedTextField(
                value = song.timeSignature ?: "",
                onValueChange = { onUpdate(song.copy(timeSignature = it)) },
                label = { Text("박자") },
                modifier = Modifier.fillMaxWidth()
            )
        } else {
            song.timeSignature?.let {
                Badge(text = it, style = BadgeStyle.Signature)
            }
        }

        // 메모
        if (isEditing || !song.notes.isNullOrBlank()) {
            OutlinedTextField(
                value = song.notes ?: "",
                onValueChange = { onUpdate(song.copy(notes = it)) },
                label = { Text("메모") },
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(min = 100.dp),
                enabled = isEditing,
                maxLines = 10
            )
        }
    }
}
```

---

### 3. 곡 구조 편집 (Drag & Drop)

#### iOS 구현 (FlowLayout)
```swift
FlowLayout(spacing: Spacing.sm) {
    ForEach(sections) { section in
        SectionChip(section: section)
            .draggable(section)
            .dropDestination(for: SongSection.self) { items, location in
                // 재정렬 로직
            }
    }

    if isEditing {
        Button(action: { showingAddSection = true }) {
            Image(systemName: "plus.circle.fill")
        }
    }
}
```

#### Android 구현 (LazyRow + DragAndDrop)
```kotlin
@Composable
fun SongStructureSection(
    sections: List<SongSection>,
    isEditing: Boolean,
    onSectionsReordered: (List<SongSection>) -> Unit,
    onAddSection: () -> Unit,
    onDeleteSection: (SongSection) -> Unit
) {
    Column {
        Text(
            text = "곡 구조",
            style = MaterialTheme.typography.titleMedium
        )

        if (isEditing) {
            // 편집 모드: Drag & Drop 지원
            val dragDropState = rememberReorderableLazyListState(
                onMove = { from, to ->
                    val newList = sections.toMutableList().apply {
                        add(to.index, removeAt(from.index))
                    }
                    onSectionsReordered(newList)
                }
            )

            LazyRow(
                state = dragDropState.listState,
                modifier = Modifier.reorderable(dragDropState),
                horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
            ) {
                items(sections, key = { it.id }) { section ->
                    ReorderableItem(dragDropState, key = section.id) { isDragging ->
                        SectionChip(
                            section = section,
                            isDragging = isDragging,
                            onDelete = { onDeleteSection(section) }
                        )
                    }
                }

                item {
                    IconButton(onClick = onAddSection) {
                        Icon(
                            imageVector = Icons.Default.AddCircle,
                            contentDescription = "섹션 추가",
                            tint = AccentGold
                        )
                    }
                }
            }
        } else {
            // 읽기 모드
            FlowRow(
                horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                verticalArrangement = Arrangement.spacedBy(Spacing.sm)
            ) {
                sections.forEach { section ->
                    SectionChip(section = section)
                }
            }
        }
    }
}

@Composable
fun SectionChip(
    section: SongSection,
    isDragging: Boolean = false,
    onDelete: (() -> Unit)? = null
) {
    Surface(
        shape = RoundedCornerShape(6.dp),
        color = section.type.getColor().copy(alpha = if (isDragging) 0.5f else 1f),
        modifier = Modifier
            .animateItemPlacement()
            .then(if (isDragging) Modifier.shadow(4.dp) else Modifier)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
            horizontalArrangement = Arrangement.spacedBy(4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = section.displayLabel,
                style = MaterialTheme.typography.labelMedium,
                color = Color.White
            )

            onDelete?.let {
                Icon(
                    imageVector = Icons.Default.Close,
                    contentDescription = "삭제",
                    tint = Color.White,
                    modifier = Modifier
                        .size(16.dp)
                        .clickable(onClick = it)
                )
            }
        }
    }
}
```

---

## 🎼 콘티 관리 (Setlist Management)

### 1. 콘티 목록 화면

#### 기능 요구사항
- ✅ 모든 콘티 목록 표시 (최신순)
- ✅ 검색 기능 (콘티 제목 기준)
- ✅ 콘티 추가 버튼
- ✅ 스와이프 삭제 기능
- ✅ 공연일자 표시

#### Android 구현
```kotlin
@Composable
fun SetlistListScreen(
    viewModel: SetlistViewModel = hiltViewModel(),
    navController: NavController
) {
    val setlists by viewModel.setlists.collectAsState()
    val searchQuery by viewModel.searchQuery.collectAsState()

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("콘티") },
                actions = {
                    IconButton(onClick = { navController.navigate("setlist/create") }) {
                        Icon(Icons.Default.Add, contentDescription = "콘티 추가")
                    }
                }
            )
        }
    ) { paddingValues ->
        Column(modifier = Modifier.padding(paddingValues)) {
            SearchBar(
                query = searchQuery,
                onQueryChange = { viewModel.updateSearchQuery(it) },
                placeholder = "콘티 검색"
            )

            if (setlists.isEmpty()) {
                EmptyState(
                    icon = Icons.Default.LibraryMusic,
                    title = "등록된 콘티가 없습니다",
                    description = "새 콘티를 추가하여 공연을 준비하세요"
                )
            } else {
                LazyColumn {
                    items(
                        items = setlists,
                        key = { it.id }
                    ) { setlist ->
                        SetlistListItem(
                            setlist = setlist,
                            onClick = { navController.navigate("setlist/${setlist.id}") },
                            onDelete = { viewModel.deleteSetlist(setlist) }
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun SetlistListItem(
    setlist: Setlist,
    onClick: () -> Unit,
    onDelete: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = Spacing.lg, vertical = Spacing.sm)
            .clickable(onClick = onClick)
    ) {
        Column(modifier = Modifier.padding(Spacing.lg)) {
            Text(
                text = setlist.title,
                style = MaterialTheme.typography.titleMedium
            )

            setlist.performanceDate?.let { date ->
                Text(
                    text = SimpleDateFormat("yyyy년 MM월 dd일", Locale.KOREAN)
                        .format(Date(date)),
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = Spacing.xs)
                )
            }

            Text(
                text = "곡 ${setlist.items.size}개",
                style = MaterialTheme.typography.labelMedium,
                color = AccentGold,
                modifier = Modifier.padding(top = Spacing.sm)
            )
        }
    }
}
```

---

### 2. 콘티 상세 화면

#### 기능 요구사항
- ✅ 콘티 제목 (편집 가능)
- ✅ 공연일자 선택
- ✅ 메모 (URL 자동 감지 및 링크 변환)
- ✅ 곡 목록 (Drag & Drop으로 순서 변경)
- ✅ 곡 추가 (다이얼로그에서 선택)
- ✅ PDF 공유 기능 (악보 포함)

#### iOS 구현 참고
```swift
ScrollView {
    VStack(alignment: .leading, spacing: 24) {
        SetlistInfoSection(setlist: setlist, isEditing: $isEditing)

        Divider()

        Text("곡 목록")
            .font(.titleMedium)

        ForEach(sortedItems) { item in
            SetlistSongDetailCard(
                item: item,
                isEditing: isEditing,
                onTap: { selectedItem = item }
            )
            .draggable(item)
            .dropDestination(for: SetlistItem.self) { ... }
        }

        if isEditing {
            Button("곡 추가") {
                showingAddSong = true
            }
        }
    }
}
.sheet(isPresented: $showingAddSong) {
    AddSongToSetlistView(setlist: setlist)
}
```

#### Android 구현
```kotlin
@Composable
fun SetlistDetailScreen(
    setlistId: String,
    viewModel: SetlistViewModel = hiltViewModel(),
    navController: NavController
) {
    var isEditing by remember { mutableStateOf(false) }
    val setlist by viewModel.getSetlist(setlistId).collectAsState(initial = null)
    var showAddSongDialog by remember { mutableStateOf(false) }
    var showPdfShareSheet by remember { mutableStateOf(false) }

    setlist?.let { currentSetlist ->
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text(currentSetlist.title) },
                    navigationIcon = {
                        IconButton(onClick = { navController.navigateUp() }) {
                            Icon(Icons.Default.ArrowBack, contentDescription = "뒤로")
                        }
                    },
                    actions = {
                        IconButton(onClick = { showPdfShareSheet = true }) {
                            Icon(Icons.Default.Share, contentDescription = "PDF 공유")
                        }
                        TextButton(onClick = { isEditing = !isEditing }) {
                            Text(if (isEditing) "완료" else "편집")
                        }
                    }
                )
            },
            floatingActionButton = {
                if (isEditing) {
                    FloatingActionButton(
                        onClick = { showAddSongDialog = true },
                        containerColor = AccentGold
                    ) {
                        Icon(Icons.Default.Add, contentDescription = "곡 추가")
                    }
                }
            }
        ) { paddingValues ->
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
                    .padding(Spacing.lg),
                verticalArrangement = Arrangement.spacedBy(Spacing.lg)
            ) {
                // 콘티 정보
                item {
                    SetlistInfoSection(
                        setlist = currentSetlist,
                        isEditing = isEditing,
                        onUpdate = { viewModel.updateSetlist(it) }
                    )
                }

                item { Divider() }

                item {
                    Text(
                        text = "곡 목록",
                        style = MaterialTheme.typography.titleMedium
                    )
                }

                // 곡 목록 (Drag & Drop)
                items(
                    items = currentSetlist.items.sortedBy { it.order },
                    key = { it.id }
                ) { item ->
                    SetlistSongCard(
                        item = item,
                        isEditing = isEditing,
                        onClick = { navController.navigate("setlistItem/${item.id}") },
                        onDelete = { viewModel.deleteSetlistItem(item) }
                    )
                }
            }
        }

        // 곡 추가 다이얼로그
        if (showAddSongDialog) {
            AddSongDialog(
                onDismiss = { showAddSongDialog = false },
                onSongSelected = { song ->
                    viewModel.addSongToSetlist(currentSetlist, song)
                    showAddSongDialog = false
                }
            )
        }

        // PDF 공유 BottomSheet
        if (showPdfShareSheet) {
            PdfShareBottomSheet(
                setlist = currentSetlist,
                onDismiss = { showPdfShareSheet = false },
                onShare = { pdfUri ->
                    // 공유 Intent
                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "application/pdf"
                        putExtra(Intent.EXTRA_STREAM, pdfUri)
                    }
                    context.startActivity(Intent.createChooser(shareIntent, "PDF 공유"))
                }
            )
        }
    }
}
```

---

### 3. URL 자동 감지 및 링크 변환

#### iOS 구현 (LinkDetectionHelper)
```swift
extension String {
    func detectLinks() -> AttributedString {
        var attributedString = AttributedString(self)
        guard let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) else {
            return attributedString
        }

        let matches = detector.matches(
            in: self,
            range: NSRange(location: 0, length: self.utf16.count)
        )

        for match in matches {
            if let range = Range(match.range, in: self) {
                if let url = match.url {
                    attributedString[range].foregroundColor = .blue
                    attributedString[range].underlineStyle = .single
                    attributedString[range].link = url
                }
            }
        }

        return attributedString
    }
}
```

#### Android 구현
```kotlin
object LinkDetector {
    fun detectLinks(text: String): AnnotatedString {
        val urlPattern = Patterns.WEB_URL
        val matcher = urlPattern.matcher(text)

        return buildAnnotatedString {
            var lastIndex = 0

            while (matcher.find()) {
                val start = matcher.start()
                val end = matcher.end()
                val url = text.substring(start, end)

                // 링크 이전 텍스트
                append(text.substring(lastIndex, start))

                // 링크 텍스트
                pushStyle(
                    SpanStyle(
                        color = Color.Blue,
                        textDecoration = TextDecoration.Underline
                    )
                )
                pushStringAnnotation(
                    tag = "URL",
                    annotation = url
                )
                append(url)
                pop()
                pop()

                lastIndex = end
            }

            // 남은 텍스트
            append(text.substring(lastIndex))
        }
    }
}

@Composable
fun ClickableText(text: String) {
    val annotatedString = remember(text) {
        LinkDetector.detectLinks(text)
    }
    val uriHandler = LocalUriHandler.current

    androidx.compose.foundation.text.ClickableText(
        text = annotatedString,
        onClick = { offset ->
            annotatedString.getStringAnnotations(
                tag = "URL",
                start = offset,
                end = offset
            ).firstOrNull()?.let { annotation ->
                uriHandler.openUri(annotation.item)
            }
        }
    )
}
```

---

## ⚙️ 설정 화면 (Settings)

### 기능 요구사항
- ✅ 앱 버전 표시
- ✅ 커스텀 섹션 타입 관리
  - 목록 표시
  - 추가/수정/삭제
  - 순서 변경 (Drag & Drop)
  - 색상 선택 (12개 추천 색상 + 커스텀)

#### Android 구현
```kotlin
@Composable
fun SettingsScreen(
    viewModel: SettingsViewModel = hiltViewModel()
) {
    val customSections by viewModel.customSections.collectAsState()
    var showAddDialog by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("설정") }
            )
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
        ) {
            // 앱 정보 섹션
            item {
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(Spacing.lg)
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(Spacing.lg),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text("앱 버전", style = MaterialTheme.typography.bodyLarge)
                        Text(
                            "1.2.0",
                            style = MaterialTheme.typography.bodyLarge,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                    }
                }
            }

            // 커스텀 섹션 타입 헤더
            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = Spacing.lg, vertical = Spacing.md),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "커스텀 섹션 타입",
                        style = MaterialTheme.typography.titleMedium
                    )
                    IconButton(onClick = { showAddDialog = true }) {
                        Icon(
                            imageVector = Icons.Default.AddCircle,
                            contentDescription = "추가",
                            tint = AccentGold
                        )
                    }
                }
            }

            // 커스텀 섹션 목록
            if (customSections.isEmpty()) {
                item {
                    EmptyState(
                        icon = Icons.Default.MusicNote,
                        title = "저장된 커스텀 섹션이 없습니다",
                        description = "커스텀 섹션을 추가하여 곡 구조 편집 시 빠르게 사용하세요"
                    )
                }
            } else {
                items(
                    items = customSections,
                    key = { it.id }
                ) { section ->
                    CustomSectionItem(
                        section = section,
                        onEdit = { viewModel.updateCustomSection(it) },
                        onDelete = { viewModel.deleteCustomSection(it) }
                    )
                }
            }
        }

        if (showAddDialog) {
            AddCustomSectionDialog(
                onDismiss = { showAddDialog = false },
                onConfirm = { name, color ->
                    viewModel.addCustomSection(name, color)
                    showAddDialog = false
                }
            )
        }
    }
}

@Composable
fun CustomSectionItem(
    section: CustomSectionType,
    onEdit: (CustomSectionType) -> Unit,
    onDelete: (CustomSectionType) -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = Spacing.lg, vertical = Spacing.sm)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(Spacing.lg),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Row(
                horizontalArrangement = Arrangement.spacedBy(Spacing.md),
                verticalAlignment = Alignment.CenterVertically
            ) {
                // 색상 인디케이터
                Box(
                    modifier = Modifier
                        .size(28.dp)
                        .background(section.color, shape = CircleShape)
                )

                // 섹션 이름
                Text(
                    text = section.name,
                    style = MaterialTheme.typography.bodyLarge
                )
            }

            // 편집/삭제 버튼
            Row {
                IconButton(onClick = { onEdit(section) }) {
                    Icon(
                        imageVector = Icons.Default.Edit,
                        contentDescription = "편집",
                        tint = AccentGold
                    )
                }
                IconButton(onClick = { onDelete(section) }) {
                    Icon(
                        imageVector = Icons.Default.Delete,
                        contentDescription = "삭제",
                        tint = Color.Red
                    )
                }
            }
        }
    }
}
```

---

**작성일**: 2025-10-31
**버전**: v1.2 기준
