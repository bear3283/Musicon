# 🤖 콘티곰 Android 마이그레이션 계획

> iOS(SwiftUI) → Android(Kotlin/Jetpack Compose) 전환 로드맵

---

## 📊 현재 프로젝트 분석

### iOS 프로젝트 현황
- **플랫폼**: iOS 17.0+
- **언어**: Swift 5.9
- **UI 프레임워크**: SwiftUI
- **데이터**: SwiftData
- **파일 수**: 24개 Swift 파일
- **코드 라인**: 약 6,667줄
- **개발 기간**: 6일
- **완성도**: 100% (Phase 1-7 완료)

### 핵심 기능
1. 곡 라이브러리 관리
2. 악보 이미지 저장 (최대 10장)
3. 곡 구조 정의 시스템
4. 콘티(세트리스트) 관리
5. 콘티별 독립 편집
6. 공연 모드 (연속 악보 보기)
7. PDF 내보내기

---

## 🎯 Android 전환 목표

### 1차 목표: 기능 동등성 (Feature Parity)
iOS 버전의 모든 핵심 기능을 Android에서 동일하게 구현

### 2차 목표: Android 최적화
Material Design 3 적용 및 Android 고유 기능 활용

### 3차 목표: Google Play 배포
Google Play Store 출시 및 지속적 업데이트

---

## 🛠️ 기술 스택 매핑

### UI Layer

| iOS | Android | 설명 |
|-----|---------|------|
| SwiftUI | Jetpack Compose | 선언적 UI 프레임워크 |
| NavigationStack | Navigation Compose | 화면 네비게이션 |
| TabView | BottomNavigationBar | 탭 네비게이션 |
| List | LazyColumn | 리스트 뷰 |
| Form | Column + OutlinedTextField | 폼 입력 |
| .sheet | ModalBottomSheet | 모달 |
| Alert | AlertDialog | 알림 대화상자 |

### Data Layer

| iOS | Android | 설명 |
|-----|---------|------|
| SwiftData | Room | 로컬 데이터베이스 |
| @Model | @Entity | 데이터 모델 |
| ModelContext | Database, DAO | 데이터 접근 |
| @Query | Flow<List<T>> | 실시간 쿼리 |
| Codable | Serializable / Parcelize | 직렬화 |

### Architecture

| iOS | Android | 설명 |
|-----|---------|------|
| MVVM | MVVM + Repository | 아키텍처 패턴 |
| @State | MutableState | 상태 관리 |
| @Environment | DI (Hilt/Koin) | 의존성 주입 |
| Combine | Kotlin Flow | 리액티브 프로그래밍 |

### Image & File

| iOS | Android | 설명 |
|-----|---------|------|
| PhotosPicker | Photo Picker / MediaStore | 이미지 선택 |
| UIImage | Bitmap | 이미지 처리 |
| Data | ByteArray | 이미지 데이터 |
| FileManager | Context.filesDir | 파일 저장 |
| PDF Renderer | iText / PdfDocument | PDF 생성 |

### Utilities

| iOS | Android | 설명 |
|-----|---------|------|
| Date | LocalDate / Instant | 날짜/시간 |
| DateFormatter | DateTimeFormatter | 날짜 포맷 |
| UUID | UUID | 고유 식별자 |
| UserDefaults | DataStore / SharedPreferences | 설정 저장 |

---

## 📁 프로젝트 구조 비교

### iOS 구조 (현재)
```
Musicon/
├── MusiconApp.swift
├── Models/
│   ├── Song.swift
│   ├── SongSection.swift
│   ├── Setlist.swift
│   ├── SetlistItem.swift
│   └── SetlistItemSection.swift
├── Views/
│   ├── RootView.swift
│   ├── Songs/
│   └── Setlists/
├── Components/
└── Utilities/
```

### Android 구조 (제안)
```
app/src/main/java/com/musicon/
├── MusiconApplication.kt
├── data/
│   ├── local/
│   │   ├── database/
│   │   │   ├── MusiconDatabase.kt
│   │   │   └── dao/
│   │   └── entity/
│   │       ├── SongEntity.kt
│   │       ├── SongSectionEntity.kt
│   │       ├── SetlistEntity.kt
│   │       ├── SetlistItemEntity.kt
│   │       └── SetlistItemSectionEntity.kt
│   └── repository/
│       ├── SongRepository.kt
│       └── SetlistRepository.kt
├── domain/
│   ├── model/
│   │   ├── Song.kt
│   │   ├── Setlist.kt
│   │   └── SectionType.kt
│   └── usecase/
├── ui/
│   ├── MainActivity.kt
│   ├── theme/
│   ├── navigation/
│   ├── screens/
│   │   ├── songs/
│   │   │   ├── SongListScreen.kt
│   │   │   ├── SongDetailScreen.kt
│   │   │   └── SongViewModel.kt
│   │   └── setlists/
│   │       ├── SetlistListScreen.kt
│   │       ├── SetlistDetailScreen.kt
│   │       └── SetlistViewModel.kt
│   └── components/
└── util/
```

---

## 🗺️ 마이그레이션 로드맵

### Phase 1: 프로젝트 설정 (1-2일)

**목표**: Android 프로젝트 초기화 및 기본 구조 설정

#### 작업 항목
- [ ] Android Studio 프로젝트 생성
- [ ] Gradle 설정 (Kotlin, Compose, Room, Hilt)
- [ ] 패키지 구조 생성
- [ ] Material Design 3 테마 설정
- [ ] 기본 네비게이션 구조 구현

#### 기술 스택
```gradle
dependencies {
    // Jetpack Compose
    implementation("androidx.compose.ui:ui:1.5.4")
    implementation("androidx.compose.material3:material3:1.1.2")

    // Room Database
    implementation("androidx.room:room-runtime:2.6.0")
    implementation("androidx.room:room-ktx:2.6.0")
    kapt("androidx.room:room-compiler:2.6.0")

    // Dependency Injection
    implementation("com.google.dagger:hilt-android:2.48")
    kapt("com.google.dagger:hilt-compiler:2.48")

    // Navigation
    implementation("androidx.navigation:navigation-compose:2.7.5")

    // Image Handling
    implementation("io.coil-kt:coil-compose:2.5.0")

    // PDF Generation
    implementation("com.itextpdf:itext7-core:7.2.5")
}
```

---

### Phase 2: 데이터 모델 구현 (2-3일)

**목표**: Room 데이터베이스 및 엔티티 구현

#### Song Entity 예시

```kotlin
@Entity(tableName = "songs")
data class SongEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val title: String,
    val tempo: Int? = null,
    val key: String? = null,
    val timeSignature: String? = null,
    val notes: String? = null,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis()
)

@Entity(
    tableName = "song_sections",
    foreignKeys = [
        ForeignKey(
            entity = SongEntity::class,
            parentColumns = ["id"],
            childColumns = ["songId"],
            onDelete = ForeignKey.CASCADE
        )
    ]
)
data class SongSectionEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val songId: String,
    val type: String,  // SectionType enum을 String으로 저장
    val order: Int,
    val customLabel: String? = null,
    val customName: String? = null
)

// 악보 이미지는 별도 테이블로 분리
@Entity(
    tableName = "sheet_music_images",
    foreignKeys = [
        ForeignKey(
            entity = SongEntity::class,
            parentColumns = ["id"],
            childColumns = ["songId"],
            onDelete = ForeignKey.CASCADE
        )
    ]
)
data class SheetMusicImageEntity(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val songId: String,
    val imageData: ByteArray,
    val order: Int
)
```

#### DAO 예시

```kotlin
@Dao
interface SongDao {
    @Query("SELECT * FROM songs ORDER BY createdAt DESC")
    fun getAllSongsFlow(): Flow<List<SongEntity>>

    @Query("SELECT * FROM songs WHERE id = :id")
    suspend fun getSongById(id: String): SongEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertSong(song: SongEntity)

    @Update
    suspend fun updateSong(song: SongEntity)

    @Delete
    suspend fun deleteSong(song: SongEntity)

    @Query("SELECT * FROM songs WHERE title LIKE '%' || :query || '%'")
    fun searchSongs(query: String): Flow<List<SongEntity>>
}
```

---

### Phase 3: Repository 및 UseCase (1-2일)

**목표**: 비즈니스 로직 계층 구현

#### Repository 예시

```kotlin
class SongRepository @Inject constructor(
    private val songDao: SongDao,
    private val sectionDao: SongSectionDao,
    private val imageDao: SheetMusicImageDao
) {
    fun getAllSongs(): Flow<List<Song>> = songDao.getAllSongsFlow()
        .map { entities ->
            entities.map { it.toDomainModel() }
        }

    suspend fun getSongWithDetails(id: String): Song? {
        val entity = songDao.getSongById(id) ?: return null
        val sections = sectionDao.getSectionsForSong(id)
        val images = imageDao.getImagesForSong(id)

        return entity.toDomainModel(
            sections = sections.map { it.toDomainModel() },
            images = images.map { it.imageData }
        )
    }

    suspend fun createSong(song: Song): Result<Unit> = try {
        songDao.insertSong(song.toEntity())
        song.sections.forEach { section ->
            sectionDao.insertSection(section.toEntity(song.id))
        }
        Result.success(Unit)
    } catch (e: Exception) {
        Result.failure(e)
    }
}
```

---

### Phase 4: UI - 곡 관리 화면 (3-4일)

**목표**: 곡 목록 및 상세 화면 구현

#### SongListScreen 예시

```kotlin
@Composable
fun SongListScreen(
    viewModel: SongViewModel = hiltViewModel(),
    onSongClick: (String) -> Unit
) {
    val songs by viewModel.songs.collectAsState()
    val searchQuery by viewModel.searchQuery.collectAsState()

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("곡 목록") },
                actions = {
                    // 필터 버튼
                    IconButton(onClick = { /* TODO */ }) {
                        Icon(
                            Icons.Default.FilterList,
                            contentDescription = "필터",
                            tint = MaterialTheme.colorScheme.primary
                        )
                    }
                    // 추가 버튼
                    IconButton(onClick = { /* TODO */ }) {
                        Icon(
                            Icons.Default.Add,
                            contentDescription = "새 곡 추가",
                            tint = MaterialTheme.colorScheme.primary
                        )
                    }
                }
            )
        }
    ) { paddingValues ->
        Column(modifier = Modifier.padding(paddingValues)) {
            // 검색창
            SearchBar(
                query = searchQuery,
                onQueryChange = { viewModel.updateSearchQuery(it) },
                placeholder = { Text("곡 검색") }
            )

            // 곡 목록
            if (songs.isEmpty()) {
                EmptyState(
                    icon = Icons.Default.MusicNote,
                    title = "곡이 없습니다",
                    description = "+ 버튼을 눌러 첫 곡을 추가해보세요"
                )
            } else {
                LazyColumn {
                    items(songs, key = { it.id }) { song ->
                        SongListItem(
                            song = song,
                            onClick = { onSongClick(song.id) }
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
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 16.dp, vertical = 8.dp)
            .clickable(onClick = onClick),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceVariant
        )
    ) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(
                text = song.title,
                style = MaterialTheme.typography.titleMedium
            )

            Row(
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                song.key?.let { key ->
                    Badge(text = key, style = BadgeStyle.Code)
                }
                song.tempo?.let { tempo ->
                    Badge(text = "$tempo BPM", style = BadgeStyle.Tempo)
                }
                song.timeSignature?.let { sig ->
                    Badge(text = sig, style = BadgeStyle.Signature)
                }
            }
        }
    }
}
```

---

### Phase 5: UI - 콘티 관리 화면 (3-4일)

**목표**: 콘티 목록, 상세, 편집 화면 구현

#### SetlistDetailScreen 예시

```kotlin
@Composable
fun SetlistDetailScreen(
    setlistId: String,
    viewModel: SetlistViewModel = hiltViewModel(),
    onNavigateToSheetMusic: () -> Unit
) {
    val setlist by viewModel.setlist.collectAsState()
    val items by viewModel.items.collectAsState()
    var isEditing by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(setlist?.title ?: "") },
                actions = {
                    // 공유 버튼
                    IconButton(onClick = { viewModel.exportToPDF() }) {
                        Icon(Icons.Default.Share, "공유")
                    }
                    // 악보 보기
                    if (viewModel.hasSheetMusic()) {
                        IconButton(onClick = onNavigateToSheetMusic) {
                            Icon(Icons.Default.MenuBook, "악보 보기")
                        }
                    }
                    // 편집 버튼
                    TextButton(onClick = { isEditing = !isEditing }) {
                        Text(if (isEditing) "완료" else "편집")
                    }
                }
            )
        },
        floatingActionButton = {
            if (!isEditing) {
                FloatingActionButton(
                    onClick = { /* 곡 추가 */ }
                ) {
                    Icon(Icons.Default.Add, "곡 추가")
                }
            }
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier.padding(paddingValues)
        ) {
            // 콘티 정보
            item {
                SetlistInfoCard(setlist = setlist)
            }

            // 곡 목록
            items(
                items = items,
                key = { it.id }
            ) { item ->
                SetlistItemCard(
                    item = item,
                    isEditing = isEditing,
                    onDelete = { viewModel.deleteItem(item.id) },
                    modifier = Modifier.animateItemPlacement()
                )
            }
        }
    }
}
```

---

### Phase 6: 이미지 처리 및 PDF 생성 (2-3일)

**목표**: 악보 이미지 관리 및 PDF 내보내기

#### Photo Picker 구현

```kotlin
@Composable
fun SheetMusicSection(
    images: List<ByteArray>,
    onAddImages: (List<Uri>) -> Unit,
    onDeleteImage: (Int) -> Unit
) {
    val launcher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickMultipleVisualMedia(maxItems = 10)
    ) { uris ->
        onAddImages(uris)
    }

    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text("악보", style = MaterialTheme.typography.titleMedium)

        // 이미지 그리드
        if (images.isNotEmpty()) {
            LazyVerticalGrid(
                columns = GridCells.Fixed(2),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                items(images.size) { index ->
                    SheetMusicImageCard(
                        imageData = images[index],
                        onDelete = { onDeleteImage(index) }
                    )
                }
            }
        }

        // 추가 버튼
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            OutlinedButton(
                onClick = { launcher.launch(
                    PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
                ) },
                modifier = Modifier.weight(1f)
            ) {
                Icon(Icons.Default.Photo, null)
                Spacer(Modifier.width(8.dp))
                Text("사진")
            }

            OutlinedButton(
                onClick = { /* 파일 선택 */ },
                modifier = Modifier.weight(1f)
            ) {
                Icon(Icons.Default.Folder, null)
                Spacer(Modifier.width(8.dp))
                Text("파일")
            }
        }
    }
}
```

#### PDF 생성 (iText 사용)

```kotlin
class SetlistPDFGenerator(
    private val context: Context
) {
    suspend fun generatePDF(setlist: Setlist): File? = withContext(Dispatchers.IO) {
        try {
            val file = File(context.cacheDir, "${setlist.title}.pdf")
            val document = PdfDocument(PdfWriter(file))

            // PDF 생성 로직
            // ... (iOS 버전과 유사한 로직)

            document.close()
            file
        } catch (e: Exception) {
            Log.e("PDF", "Failed to generate PDF", e)
            null
        }
    }
}
```

---

### Phase 7: Android 특화 기능 (2-3일)

**목표**: Material Design 3 및 Android 고유 기능

#### Material You 다이나믹 컬러

```kotlin
@Composable
fun MusiconTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    dynamicColor: Boolean = true,
    content: @Composable () -> Unit
) {
    val colorScheme = when {
        dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
            val context = LocalContext.current
            if (darkTheme) dynamicDarkColorScheme(context)
            else dynamicLightColorScheme(context)
        }
        darkTheme -> darkColorScheme(
            primary = Color(0xFFD4A574),  // AccentGold
            // ...
        )
        else -> lightColorScheme(
            primary = Color(0xFFD4A574),
            // ...
        )
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography,
        content = content
    )
}
```

#### 위젯 지원

```kotlin
class SetlistWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent {
            SetlistWidgetContent()
        }
    }
}

@Composable
fun SetlistWidgetContent() {
    // 다음 공연 정보 표시
}
```

---

### Phase 8: 테스트 및 최적화 (2-3일)

**목표**: 품질 보증 및 성능 최적화

#### 단위 테스트

```kotlin
class SongRepositoryTest {
    @Test
    fun `create song should insert into database`() = runTest {
        // Given
        val song = Song(title = "Test Song", key = "C", tempo = 120)

        // When
        repository.createSong(song)

        // Then
        val result = repository.getSongById(song.id)
        assertNotNull(result)
        assertEquals("Test Song", result?.title)
    }
}
```

#### UI 테스트

```kotlin
@Test
fun songListScreen_displaysEmptyState_whenNoSongs() {
    composeTestRule.setContent {
        SongListScreen(
            songs = emptyList(),
            onSongClick = {}
        )
    }

    composeTestRule
        .onNodeWithText("곡이 없습니다")
        .assertIsDisplayed()
}
```

---

### Phase 9: Google Play Store 준비 (1-2일)

**목표**: 배포 준비 완료

#### 체크리스트

- [ ] 앱 아이콘 (512x512 PNG)
- [ ] 스크린샷 (Phone, Tablet, 7-inch, 10-inch)
- [ ] 기능 그래픽 (1024x500)
- [ ] 앱 설명 (한국어)
- [ ] 개인정보 처리방침 URL
- [ ] ProGuard 설정
- [ ] 서명 키 생성
- [ ] AAB (Android App Bundle) 빌드
- [ ] 내부 테스트 → 공개 테스트 → 프로덕션

#### build.gradle (app)

```gradle
android {
    defaultConfig {
        applicationId "com.musicon.android"
        minSdk 26
        targetSdk 34
        versionCode 1
        versionName "1.0.0"
    }

    buildTypes {
        release {
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
            signingConfig signingConfigs.release
        }
    }
}
```

---

## 📊 예상 일정 및 리소스

### 총 예상 개발 기간
**18-28일** (약 3-4주)

### 인력
- **Android 개발자** 1명 (Full-time)
- **디자이너** 0.5명 (Part-time, Material Design 3 적용)
- **QA 엔지니어** 0.5명 (Part-time, 테스트)

### 비용 (선택사항)
- Google Play Console 등록: $25 (1회)
- iText PDF 라이선스: 무료 (오픈소스 버전) 또는 상용 라이선스
- 디자인 리소스: Material Design 무료 사용

---

## 🚀 실행 전략

### Option 1: 전체 포팅 (권장)
iOS 앱의 모든 기능을 Android에 그대로 구현

**장점**:
- 기능 동등성 보장
- 사용자 경험 일관성

**단점**:
- 개발 시간 소요 (3-4주)
- 초기 비용

### Option 2: MVP 접근
핵심 기능만 먼저 구현하고 점진적으로 확장

**1단계 (1-2주)**:
- 곡 관리 (CRUD)
- 콘티 관리 (CRUD)
- 기본 악보 보기

**2단계 (1주)**:
- 콘티별 독립 편집
- 공연 모드

**3단계 (1주)**:
- PDF 내보내기
- 고급 기능

### Option 3: Kotlin Multiplatform Mobile (KMM)
비즈니스 로직을 공유하고 UI만 플랫폼별로 구현

**장점**:
- 코드 재사용 (~40-60%)
- 유지보수 용이

**단점**:
- 학습 곡선
- 초기 설정 복잡

---

## 💡 권장 사항

### 1. 단계적 접근
전체를 한 번에 포팅하기보다는 MVP → 기능 추가 방식 권장

### 2. 디자인 시스템 활용
Material Design 3를 최대한 활용하여 개발 속도 향상

### 3. 자동화 도구 사용
- SwiftUI → Compose 변환: 수동 작업 필요
- 데이터 모델: 자동 변환 가능한 부분 활용

### 4. 테스트 우선
iOS 앱의 버그 없는 품질을 유지하기 위해 테스트 중요

### 5. 지속적 통합
GitHub Actions 등으로 CI/CD 파이프라인 구축

---

## 🎯 다음 단계

### 즉시 시작 가능한 작업

1. **Android Studio 설정**
   - 최신 버전 설치 (Hedgehog | 2023.1.1 이상)
   - Kotlin 플러그인 활성화

2. **프로젝트 생성**
   - Empty Compose Activity 템플릿 선택
   - Package name: `com.musicon.android`

3. **의존성 추가**
   - Gradle 파일에 필요한 라이브러리 추가
   - Room, Hilt, Compose Navigation 등

4. **데이터 모델부터 시작**
   - Entity 클래스 작성
   - DAO 인터페이스 정의
   - Database 클래스 구현

---

## 📚 참고 자료

### 공식 문서
- [Jetpack Compose](https://developer.android.com/jetpack/compose)
- [Room Database](https://developer.android.com/training/data-storage/room)
- [Material Design 3](https://m3.material.io/)
- [Android Architecture Guide](https://developer.android.com/topic/architecture)

### 샘플 앱
- [Now in Android](https://github.com/android/nowinandroid) - Google 공식 샘플
- [Compose Samples](https://github.com/android/compose-samples)

### 도구
- [Android Studio](https://developer.android.com/studio)
- [Firebase](https://firebase.google.com/) - 백엔드 서비스
- [Crashlytics](https://firebase.google.com/products/crashlytics) - 크래시 리포팅

---

## ⚠️ 중요 고려사항

### iOS와 Android의 차이점

1. **백 버튼 처리**
   - Android는 시스템 백 버튼 존재
   - 네비게이션 스택 관리 필수

2. **권한 시스템**
   - Android 13+: 세분화된 미디어 권한
   - 런타임 권한 요청 처리

3. **이미지 처리**
   - Coil 라이브러리로 이미지 로딩 최적화
   - Bitmap 메모리 관리 주의

4. **PDF 생성**
   - iText 라이브러리 사용 (오픈소스)
   - 메모리 효율적인 스트리밍 방식

5. **다양한 화면 크기**
   - Phone, Tablet, Foldable 지원
   - Adaptive Layout 구현

---

## 📝 결론

**iOS → Android 포팅은 충분히 가능하지만 신중한 계획이 필요합니다.**

### 성공을 위한 핵심
1. 단계적 접근 (MVP → 전체 기능)
2. Android 플랫폼 특성 이해
3. Material Design 3 활용
4. 충분한 테스트
5. 지속적인 개선

### 시작하기 전 확인사항
- [ ] Android 개발 환경 준비
- [ ] 개발 일정 및 리소스 확보
- [ ] Google Play Console 계정 생성
- [ ] 디자인 가이드라인 검토
- [ ] 초기 기술 스택 결정

---

**문서 버전:** 1.0
**최종 업데이트:** 2025-10-20
**작성자:** Claude (Analyzer Persona)
