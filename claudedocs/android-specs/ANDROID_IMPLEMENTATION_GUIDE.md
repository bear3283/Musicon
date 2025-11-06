# Musicon Android 완전 구현 가이드
**iOS v1.2 → Android Kotlin/Compose 전환**

## 📋 목차

1. [프로젝트 개요](#1-프로젝트-개요)
2. [아키텍처 설계](#2-아키텍처-설계)
3. [데이터 레이어](#3-데이터-레이어)
4. [UI 레이어](#4-ui-레이어)
5. [네비게이션](#5-네비게이션)
6. [주요 기능 구현](#6-주요-기능-구현)
7. [고급 기능](#7-고급-기능)
8. [테스팅](#8-테스팅)
9. [배포](#9-배포)

---

## 1. 프로젝트 개요

### 1.1 앱 소개
**Musicon**은 음악가를 위한 곡 관리 및 콘티(Setlist) 제작 도구입니다.

**핵심 기능:**
- 곡 라이브러리 관리 (제목, 키, 템포, 박자)
- 곡 구조 시각화 (Verse, Chorus, Bridge 등)
- 악보 이미지 첨부 (최대 10장)
- 공연 콘티(Setlist) 작성 및 관리
- PDF 악보 생성 및 공유
- 클라우드 동기화
- 다국어 지원 (한국어/영어)

### 1.2 기술 스택

```gradle
// build.gradle (Project)
buildscript {
    ext {
        compose_version = '2024.01.00'
        kotlin_version = '1.9.22'
        hilt_version = '2.50'
        room_version = '2.6.1'
    }
}

plugins {
    id 'com.android.application' version '8.2.0'
    id 'org.jetbrains.kotlin.android' version "$kotlin_version"
    id 'com.google.devtools.ksp' version '1.9.22-1.0.17'
    id 'com.google.dagger.hilt.android' version "$hilt_version"
    id 'com.google.gms.google-services' version '4.4.0'
}

// build.gradle (Module: app)
android {
    namespace 'com.yourcompany.musicon'
    compileSdk 34

    defaultConfig {
        applicationId "com.yourcompany.musicon"
        minSdk 26  // Android 8.0
        targetSdk 34
        versionCode 1
        versionName "1.0.0"
    }

    buildFeatures {
        compose true
    }

    composeOptions {
        kotlinCompilerExtensionVersion '1.5.10'
    }
}

dependencies {
    // Compose BOM
    implementation platform('androidx.compose:compose-bom:2024.01.00')
    implementation 'androidx.compose.ui:ui'
    implementation 'androidx.compose.material3:material3'
    implementation 'androidx.compose.ui:ui-tooling-preview'
    implementation 'androidx.compose.material:material-icons-extended'

    // Compose Navigation
    implementation 'androidx.navigation:navigation-compose:2.7.6'

    // Lifecycle & ViewModel
    implementation 'androidx.lifecycle:lifecycle-runtime-compose:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-viewmodel-compose:2.7.0'

    // Room Database
    implementation "androidx.room:room-runtime:$room_version"
    implementation "androidx.room:room-ktx:$room_version"
    ksp "androidx.room:room-compiler:$room_version"

    // Hilt Dependency Injection
    implementation "com.google.dagger:hilt-android:$hilt_version"
    ksp "com.google.dagger:hilt-compiler:$hilt_version"
    implementation 'androidx.hilt:hilt-navigation-compose:1.1.0'

    // Coroutines
    implementation 'org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3'
    implementation 'org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.7.3'

    // Firebase
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
    implementation 'com.google.firebase:firebase-firestore-ktx'
    implementation 'com.google.firebase:firebase-storage-ktx'
    implementation 'com.google.firebase:firebase-auth-ktx'

    // Image Loading
    implementation 'io.coil-kt:coil-compose:2.5.0'

    // PDF Generation
    implementation 'com.itextpdf:kernel:7.2.5'
    implementation 'com.itextpdf:layout:7.2.5'

    // WorkManager (Background Sync)
    implementation 'androidx.work:work-runtime-ktx:2.9.0'

    // Testing
    testImplementation 'junit:junit:4.13.2'
    testImplementation 'org.jetbrains.kotlinx:kotlinx-coroutines-test:1.7.3'
    androidTestImplementation 'androidx.test.ext:junit:1.1.5'
    androidTestImplementation 'androidx.compose.ui:ui-test-junit4'
    debugImplementation 'androidx.compose.ui:ui-tooling'
}
```

### 1.3 프로젝트 구조

```
com.yourcompany.musicon/
├── app/
│   └── src/
│       └── main/
│           ├── java/com/yourcompany/musicon/
│           │   ├── MusiconApplication.kt
│           │   │
│           │   ├── data/
│           │   │   ├── local/
│           │   │   │   ├── entity/
│           │   │   │   │   ├── SongEntity.kt
│           │   │   │   │   ├── SongSectionEntity.kt
│           │   │   │   │   ├── SetlistEntity.kt
│           │   │   │   │   ├── SetlistItemEntity.kt
│           │   │   │   │   ├── SetlistItemSectionEntity.kt
│           │   │   │   │   └── CustomSectionTypeEntity.kt
│           │   │   │   ├── dao/
│           │   │   │   │   ├── SongDao.kt
│           │   │   │   │   ├── SetlistDao.kt
│           │   │   │   │   └── CustomSectionTypeDao.kt
│           │   │   │   ├── database/
│           │   │   │   │   ├── MusiconDatabase.kt
│           │   │   │   │   └── Converters.kt
│           │   │   │   └── relations/
│           │   │   │       ├── SongWithSections.kt
│           │   │   │       └── SetlistWithItems.kt
│           │   │   │
│           │   │   ├── remote/
│           │   │   │   ├── FirebaseService.kt
│           │   │   │   └── dto/
│           │   │   │
│           │   │   └── repository/
│           │   │       ├── SongRepository.kt
│           │   │       ├── SetlistRepository.kt
│           │   │       ├── CustomSectionTypeRepository.kt
│           │   │       └── SyncRepository.kt
│           │   │
│           │   ├── domain/
│           │   │   ├── model/
│           │   │   │   ├── Song.kt
│           │   │   │   ├── SongSection.kt
│           │   │   │   ├── Setlist.kt
│           │   │   │   ├── SetlistItem.kt
│           │   │   │   ├── SectionType.kt
│           │   │   │   ├── ValidationError.kt
│           │   │   │   └── CustomSectionType.kt
│           │   │   │
│           │   │   └── usecase/
│           │   │       ├── song/
│           │   │       │   ├── GetSongsUseCase.kt
│           │   │       │   ├── CreateSongUseCase.kt
│           │   │       │   ├── UpdateSongUseCase.kt
│           │   │       │   └── DeleteSongUseCase.kt
│           │   │       ├── setlist/
│           │   │       │   ├── GetSetlistsUseCase.kt
│           │   │       │   ├── CreateSetlistUseCase.kt
│           │   │       │   └── ExportSetlistPdfUseCase.kt
│           │   │       └── sync/
│           │   │           ├── SyncDataUseCase.kt
│           │   │           └── CheckSyncStatusUseCase.kt
│           │   │
│           │   ├── ui/
│           │   │   ├── MusiconApp.kt  // Main Compose App
│           │   │   │
│           │   │   ├── theme/
│           │   │   │   ├── Color.kt
│           │   │   │   ├── Type.kt
│           │   │   │   ├── Theme.kt
│           │   │   │   └── Dimension.kt
│           │   │   │
│           │   │   ├── navigation/
│           │   │   │   ├── MusiconNavGraph.kt
│           │   │   │   ├── NavigationItem.kt
│           │   │   │   └── Screen.kt
│           │   │   │
│           │   │   ├── components/
│           │   │   │   ├── common/
│           │   │   │   │   ├── MusiconTopBar.kt
│           │   │   │   │   ├── MusiconBottomNavigation.kt
│           │   │   │   │   ├── EmptyStateView.kt
│           │   │   │   │   └── LoadingView.kt
│           │   │   │   ├── badge/
│           │   │   │   │   ├── Badge.kt
│           │   │   │   │   └── SectionChip.kt
│           │   │   │   ├── card/
│           │   │   │   │   ├── SongCard.kt
│           │   │   │   │   └── SetlistCard.kt
│           │   │   │   └── dialog/
│           │   │   │       ├── ConfirmDialog.kt
│           │   │   │       └── InputDialog.kt
│           │   │   │
│           │   │   └── screens/
│           │   │       ├── songs/
│           │   │       │   ├── SongListScreen.kt
│           │   │       │   ├── SongListViewModel.kt
│           │   │       │   ├── SongDetailScreen.kt
│           │   │       │   ├── SongDetailViewModel.kt
│           │   │       │   ├── components/
│           │   │       │   │   ├── SongInfoSection.kt
│           │   │       │   │   ├── SongStructureSection.kt
│           │   │       │   │   └── SheetMusicSection.kt
│           │   │       │   └── dialogs/
│           │   │       │       ├── AddSectionDialog.kt
│           │   │       │       └── EditSectionDialog.kt
│           │   │       │
│           │   │       ├── setlists/
│           │   │       │   ├── SetlistListScreen.kt
│           │   │       │   ├── SetlistListViewModel.kt
│           │   │       │   ├── SetlistDetailScreen.kt
│           │   │       │   ├── SetlistDetailViewModel.kt
│           │   │       │   ├── SetlistItemDetailScreen.kt
│           │   │       │   └── components/
│           │   │       │       ├── SetlistInfoSection.kt
│           │   │       │       ├── SetlistSongsSection.kt
│           │   │       │       └── SetlistPdfExportButton.kt
│           │   │       │
│           │   │       └── settings/
│           │   │           ├── SettingsScreen.kt
│           │   │           ├── SettingsViewModel.kt
│           │   │           └── components/
│           │   │               ├── CustomSectionTypeList.kt
│           │   │               ├── SyncStatusSection.kt
│           │   │               └── ContactSection.kt
│           │   │
│           │   ├── util/
│           │   │   ├── ImageUtil.kt
│           │   │   ├── PdfExporter.kt
│           │   │   ├── LinkDetector.kt
│           │   │   ├── DateFormatter.kt
│           │   │   └── ValidationUtil.kt
│           │   │
│           │   └── di/
│           │       ├── AppModule.kt
│           │       ├── DatabaseModule.kt
│           │       ├── RepositoryModule.kt
│           │       └── FirebaseModule.kt
│           │
│           ├── res/
│           │   ├── values/
│           │   │   ├── strings.xml
│           │   │   ├── colors.xml
│           │   │   └── dimens.xml
│           │   ├── values-ko/
│           │   │   └── strings.xml
│           │   └── drawable/
│           │
│           └── AndroidManifest.xml
│
└── build.gradle
```

---

## 2. 아키텍처 설계

### 2.1 Clean Architecture + MVVM

```
┌─────────────────────────────────────────┐
│          UI Layer (Compose)             │
│  ┌─────────────────────────────────┐   │
│  │  Screen + ViewModel             │   │
│  │  - State Management (StateFlow) │   │
│  │  - UI Events                    │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
              ↓ Dependencies
┌─────────────────────────────────────────┐
│         Domain Layer (Pure Kotlin)      │
│  ┌─────────────────────────────────┐   │
│  │  UseCases                       │   │
│  │  - Business Logic               │   │
│  │  - Data Transformation          │   │
│  └─────────────────────────────────┘   │
│  ┌─────────────────────────────────┐   │
│  │  Models (Domain)                │   │
│  │  - Song, Setlist, etc.          │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
              ↓ Dependencies
┌─────────────────────────────────────────┐
│         Data Layer                      │
│  ┌─────────────────────────────────┐   │
│  │  Repository (Interface)         │   │
│  └─────────────────────────────────┘   │
│            ↓          ↓                 │
│  ┌──────────────┐  ┌──────────────┐   │
│  │ Local (Room) │  │ Remote (FB)  │   │
│  │  - DAO       │  │  - Firestore │   │
│  │  - Entity    │  │  - Storage   │   │
│  └──────────────┘  └──────────────┘   │
└─────────────────────────────────────────┘
```

### 2.2 상태 관리 패턴

**iOS → Android 매핑:**

| iOS | Android |
|-----|---------|
| `@State` | `remember { mutableStateOf() }` |
| `@Published` | `StateFlow` / `MutableStateFlow` |
| `@ObservedObject` | `collectAsState()` |
| `@Environment` | `CompositionLocal` / Hilt DI |

**예제: ViewModel 상태 관리**

```kotlin
// SongListViewModel.kt
@HiltViewModel
class SongListViewModel @Inject constructor(
    private val getSongsUseCase: GetSongsUseCase,
    private val deleteSongUseCase: DeleteSongUseCase
) : ViewModel() {

    // UI State
    private val _uiState = MutableStateFlow<SongListUiState>(SongListUiState.Loading)
    val uiState: StateFlow<SongListUiState> = _uiState.asStateFlow()

    // Search Query
    private val _searchQuery = MutableStateFlow("")
    val searchQuery: StateFlow<String> = _searchQuery.asStateFlow()

    init {
        loadSongs()
    }

    private fun loadSongs() {
        viewModelScope.launch {
            _uiState.value = SongListUiState.Loading
            try {
                getSongsUseCase()
                    .combine(searchQuery) { songs, query ->
                        if (query.isEmpty()) songs
                        else songs.filter { it.title.contains(query, ignoreCase = true) }
                    }
                    .collect { filteredSongs ->
                        _uiState.value = if (filteredSongs.isEmpty()) {
                            SongListUiState.Empty
                        } else {
                            SongListUiState.Success(filteredSongs)
                        }
                    }
            } catch (e: Exception) {
                _uiState.value = SongListUiState.Error(e.message ?: "Unknown error")
            }
        }
    }

    fun onSearchQueryChange(query: String) {
        _searchQuery.value = query
    }

    fun deleteSong(songId: String) {
        viewModelScope.launch {
            deleteSongUseCase(songId)
        }
    }
}

// UI State sealed class
sealed class SongListUiState {
    object Loading : SongListUiState()
    object Empty : SongListUiState()
    data class Success(val songs: List<Song>) : SongListUiState()
    data class Error(val message: String) : SongListUiState()
}
```

---

## 3. 데이터 레이어

### 3.1 Domain Models

```kotlin
// domain/model/Song.kt
data class Song(
    val id: String = UUID.randomUUID().toString(),
    val title: String,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis(),
    val tempo: Int? = null,
    val key: String? = null,
    val timeSignature: String? = null,
    val notes: String? = null,
    val sheetMusicImages: List<ByteArray> = emptyList(),
    val sections: List<SongSection> = emptyList()
) {
    fun validate(): ValidationResult {
        return when {
            title.isBlank() -> ValidationResult.Error(ValidationError.EMPTY_TITLE)
            tempo != null && (tempo <= 0 || tempo > 300) ->
                ValidationResult.Error(ValidationError.INVALID_TEMPO)
            sheetMusicImages.size > 10 ->
                ValidationResult.Error(ValidationError.IMAGE_LIMIT_EXCEEDED)
            else -> ValidationResult.Success
        }
    }
}

// domain/model/SongSection.kt
data class SongSection(
    val id: String = UUID.randomUUID().toString(),
    val type: SectionType,
    val order: Int,
    val customLabel: String? = null,
    val customName: String? = null
) {
    val displayLabel: String
        get() {
            val baseName = if (type == SectionType.CUSTOM && !customName.isNullOrEmpty()) {
                customName
            } else {
                type.rawValue
            }
            return if (!customLabel.isNullOrEmpty()) {
                "$baseName$customLabel"
            } else {
                baseName
            }
        }
}

// domain/model/SectionType.kt
enum class SectionType(val rawValue: String, val colorHex: String) {
    VERSE("V", "#3399CC"),
    CHORUS("C", "#E6B833"),
    PRE_CHORUS("P", "#E64D80"),
    BRIDGE("B", "#E68033"),
    INTRO("I", "#3366E6"),
    OUTRO("O", "#33B366"),
    INSTRUMENTAL("Inst", "#9933CC"),
    CUSTOM("Custom", "#808080");

    companion object {
        fun fromRawValue(value: String): SectionType? {
            return values().find { it.rawValue == value }
        }
    }
}

// domain/model/Setlist.kt
data class Setlist(
    val id: String = UUID.randomUUID().toString(),
    val title: String,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis(),
    val performanceDate: Long? = null,
    val notes: String? = null,
    val items: List<SetlistItem> = emptyList()
) {
    fun validate(): ValidationResult {
        return when {
            title.isBlank() -> ValidationResult.Error(ValidationError.EMPTY_TITLE)
            items.map { it.order }.distinct().size != items.size ->
                ValidationResult.Error(ValidationError.DUPLICATE_ORDER)
            else -> ValidationResult.Success
        }
    }
}

// domain/model/SetlistItem.kt
data class SetlistItem(
    val id: String = UUID.randomUUID().toString(),
    val order: Int,
    val originalSongId: String?,
    val title: String,
    val key: String? = null,
    val tempo: Int? = null,
    val timeSignature: String? = null,
    val notes: String? = null,
    val sheetMusicImages: List<ByteArray> = emptyList(),
    val sections: List<SetlistItemSection> = emptyList()
) {
    companion object {
        fun fromSong(song: Song, order: Int): SetlistItem {
            return SetlistItem(
                order = order,
                originalSongId = song.id,
                title = song.title,
                key = song.key,
                tempo = song.tempo,
                timeSignature = song.timeSignature,
                notes = null,
                sheetMusicImages = song.sheetMusicImages,
                sections = song.sections.map { SetlistItemSection.fromSongSection(it) }
            )
        }
    }
}

// domain/model/CustomSectionType.kt
data class CustomSectionType(
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val colorHex: String,
    val order: Int = 0,
    val createdAt: Long = System.currentTimeMillis()
)

// domain/model/ValidationError.kt
enum class ValidationError {
    EMPTY_TITLE,
    INVALID_TEMPO,
    DUPLICATE_ORDER,
    IMAGE_COMPRESSION_FAILED,
    IMAGE_LIMIT_EXCEEDED
}

sealed class ValidationResult {
    object Success : ValidationResult()
    data class Error(val error: ValidationError) : ValidationResult()
}
```

### 3.2 Room Database Entities

```kotlin
// data/local/entity/SongEntity.kt
@Entity(tableName = "songs")
data class SongEntity(
    @PrimaryKey val id: String,
    val title: String,
    val createdAt: Long,
    val updatedAt: Long,
    val tempo: Int?,
    val key: String?,
    val timeSignature: String?,
    val notes: String?
) {
    fun toDomainModel(
        images: List<SheetMusicImageEntity>,
        sections: List<SongSectionEntity>
    ): Song {
        return Song(
            id = id,
            title = title,
            createdAt = createdAt,
            updatedAt = updatedAt,
            tempo = tempo,
            key = key,
            timeSignature = timeSignature,
            notes = notes,
            sheetMusicImages = images.map { it.imageData },
            sections = sections.map { it.toDomainModel() }
        )
    }
}

// data/local/entity/SheetMusicImageEntity.kt
@Entity(
    tableName = "sheet_music_images",
    foreignKeys = [
        ForeignKey(
            entity = SongEntity::class,
            parentColumns = ["id"],
            childColumns = ["songId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("songId")]
)
data class SheetMusicImageEntity(
    @PrimaryKey val id: String,
    val songId: String,
    @ColumnInfo(typeAffinity = ColumnInfo.BLOB)
    val imageData: ByteArray,
    val order: Int
)

// data/local/entity/SongSectionEntity.kt
@Entity(
    tableName = "song_sections",
    foreignKeys = [
        ForeignKey(
            entity = SongEntity::class,
            parentColumns = ["id"],
            childColumns = ["songId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("songId")]
)
data class SongSectionEntity(
    @PrimaryKey val id: String,
    val songId: String,
    val type: String,  // SectionType.rawValue
    val order: Int,
    val customLabel: String?,
    val customName: String?
) {
    fun toDomainModel(): SongSection {
        return SongSection(
            id = id,
            type = SectionType.fromRawValue(type) ?: SectionType.VERSE,
            order = order,
            customLabel = customLabel,
            customName = customName
        )
    }
}

// data/local/entity/SetlistEntity.kt
@Entity(tableName = "setlists")
data class SetlistEntity(
    @PrimaryKey val id: String,
    val title: String,
    val createdAt: Long,
    val updatedAt: Long,
    val performanceDate: Long?,
    val notes: String?
)

// data/local/entity/SetlistItemEntity.kt
@Entity(
    tableName = "setlist_items",
    foreignKeys = [
        ForeignKey(
            entity = SetlistEntity::class,
            parentColumns = ["id"],
            childColumns = ["setlistId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("setlistId")]
)
data class SetlistItemEntity(
    @PrimaryKey val id: String,
    val setlistId: String,
    val order: Int,
    val originalSongId: String?,
    val title: String,
    val key: String?,
    val tempo: Int?,
    val timeSignature: String?,
    val notes: String?
)

// data/local/entity/CustomSectionTypeEntity.kt
@Entity(tableName = "custom_section_types")
data class CustomSectionTypeEntity(
    @PrimaryKey val id: String,
    val name: String,
    val colorHex: String,
    val order: Int,
    val createdAt: Long
) {
    fun toDomainModel(): CustomSectionType {
        return CustomSectionType(
            id = id,
            name = name,
            colorHex = colorHex,
            order = order,
            createdAt = createdAt
        )
    }
}
```

### 3.3 Room Database Configuration

```kotlin
// data/local/database/MusiconDatabase.kt
@Database(
    entities = [
        SongEntity::class,
        SheetMusicImageEntity::class,
        SongSectionEntity::class,
        SetlistEntity::class,
        SetlistItemEntity::class,
        SetlistItemSectionEntity::class,
        SetlistItemImageEntity::class,
        CustomSectionTypeEntity::class
    ],
    version = 1,
    exportSchema = true
)
@TypeConverters(Converters::class)
abstract class MusiconDatabase : RoomDatabase() {
    abstract fun songDao(): SongDao
    abstract fun setlistDao(): SetlistDao
    abstract fun customSectionTypeDao(): CustomSectionTypeDao

    companion object {
        const val DATABASE_NAME = "musicon_database"
    }
}

// data/local/database/Converters.kt
class Converters {
    @TypeConverter
    fun fromStringList(value: List<String>?): String? {
        return value?.joinToString(",")
    }

    @TypeConverter
    fun toStringList(value: String?): List<String>? {
        return value?.split(",")?.filter { it.isNotEmpty() }
    }
}

// di/DatabaseModule.kt
@Module
@InstallIn(SingletonComponent::class)
object DatabaseModule {

    @Provides
    @Singleton
    fun provideDatabase(@ApplicationContext context: Context): MusiconDatabase {
        return Room.databaseBuilder(
            context,
            MusiconDatabase::class.java,
            MusiconDatabase.DATABASE_NAME
        )
        .fallbackToDestructiveMigration()
        .build()
    }

    @Provides
    fun provideSongDao(database: MusiconDatabase): SongDao = database.songDao()

    @Provides
    fun provideSetlistDao(database: MusiconDatabase): SetlistDao = database.setlistDao()

    @Provides
    fun provideCustomSectionTypeDao(database: MusiconDatabase): CustomSectionTypeDao =
        database.customSectionTypeDao()
}
```

### 3.4 DAO (Data Access Objects)

```kotlin
// data/local/dao/SongDao.kt
@Dao
interface SongDao {
    @Transaction
    @Query("SELECT * FROM songs ORDER BY createdAt DESC")
    fun getAllSongsFlow(): Flow<List<SongWithSections>>

    @Transaction
    @Query("SELECT * FROM songs WHERE id = :songId")
    suspend fun getSongById(songId: String): SongWithSections?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertSong(song: SongEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertImages(images: List<SheetMusicImageEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertSections(sections: List<SongSectionEntity>)

    @Delete
    suspend fun deleteSong(song: SongEntity)

    @Query("DELETE FROM song_sections WHERE songId = :songId")
    suspend fun deleteSectionsBySongId(songId: String)

    @Query("DELETE FROM sheet_music_images WHERE songId = :songId")
    suspend fun deleteImagesBySongId(songId: String)

    @Transaction
    suspend fun insertSongWithRelations(
        song: SongEntity,
        images: List<SheetMusicImageEntity>,
        sections: List<SongSectionEntity>
    ) {
        insertSong(song)
        insertImages(images)
        insertSections(sections)
    }

    @Transaction
    suspend fun deleteSongWithRelations(songId: String) {
        deleteSectionsBySongId(songId)
        deleteImagesBySongId(songId)
        deleteSong(SongEntity(songId, "", 0, 0, null, null, null, null))
    }
}

// data/local/relations/SongWithSections.kt
data class SongWithSections(
    @Embedded val song: SongEntity,
    @Relation(
        parentColumn = "id",
        entityColumn = "songId"
    )
    val sections: List<SongSectionEntity>,
    @Relation(
        parentColumn = "id",
        entityColumn = "songId"
    )
    val images: List<SheetMusicImageEntity>
) {
    fun toDomainModel(): Song {
        return song.toDomainModel(images, sections)
    }
}
```

### 3.5 Repository Implementation

```kotlin
// data/repository/SongRepositoryImpl.kt
class SongRepositoryImpl @Inject constructor(
    private val songDao: SongDao,
    private val firebaseService: FirebaseService
) : SongRepository {

    override fun getAllSongs(): Flow<List<Song>> {
        return songDao.getAllSongsFlow().map { songList ->
            songList.map { it.toDomainModel() }
        }
    }

    override suspend fun getSongById(songId: String): Song? {
        return songDao.getSongById(songId)?.toDomainModel()
    }

    override suspend fun createSong(song: Song): Result<Unit> {
        return try {
            // Convert domain model to entity
            val songEntity = song.toEntity()
            val imageEntities = song.toImageEntities()
            val sectionEntities = song.toSectionEntities()

            // Insert to local database
            songDao.insertSongWithRelations(songEntity, imageEntities, sectionEntities)

            // Sync to cloud (background)
            firebaseService.syncSong(song)

            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    override suspend fun updateSong(song: Song): Result<Unit> {
        return try {
            val updatedSong = song.copy(updatedAt = System.currentTimeMillis())

            // Delete existing relations
            songDao.deleteSectionsBySongId(song.id)
            songDao.deleteImagesBySongId(song.id)

            // Insert updated data
            val songEntity = updatedSong.toEntity()
            val imageEntities = updatedSong.toImageEntities()
            val sectionEntities = updatedSong.toSectionEntities()

            songDao.insertSongWithRelations(songEntity, imageEntities, sectionEntities)

            // Sync to cloud
            firebaseService.syncSong(updatedSong)

            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    override suspend fun deleteSong(songId: String): Result<Unit> {
        return try {
            songDao.deleteSongWithRelations(songId)
            firebaseService.deleteSong(songId)
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }
}

// Extension functions for conversion
private fun Song.toEntity(): SongEntity {
    return SongEntity(
        id = id,
        title = title,
        createdAt = createdAt,
        updatedAt = updatedAt,
        tempo = tempo,
        key = key,
        timeSignature = timeSignature,
        notes = notes
    )
}

private fun Song.toImageEntities(): List<SheetMusicImageEntity> {
    return sheetMusicImages.mapIndexed { index, imageData ->
        SheetMusicImageEntity(
            id = UUID.randomUUID().toString(),
            songId = id,
            imageData = imageData,
            order = index
        )
    }
}

private fun Song.toSectionEntities(): List<SongSectionEntity> {
    return sections.map { section ->
        SongSectionEntity(
            id = section.id,
            songId = id,
            type = section.type.rawValue,
            order = section.order,
            customLabel = section.customLabel,
            customName = section.customName
        )
    }
}
```

---

## 4. UI 레이어

### 4.1 디자인 시스템

```kotlin
// ui/theme/Color.kt
val AccentGold = Color(0xFFD9A521)
val PrimaryBlack = Color(0xFF212121)

// Section Type Colors
val SectionVerse = Color(0xFF3399CC)
val SectionChorus = Color(0xFFE6B833)
val SectionPreChorus = Color(0xFFE64D80)
val SectionBridge = Color(0xFFE68033)
val SectionIntro = Color(0xFF3366E6)
val SectionOutro = Color(0xFF33B366)
val SectionInstrumental = Color(0xFF9933CC)
val SectionCustom = Color(0xFF808080)

// ui/theme/Type.kt
val MusiconTypography = Typography(
    displayLarge = TextStyle(
        fontSize = 34.sp,
        fontWeight = FontWeight.Bold
    ),
    displayMedium = TextStyle(
        fontSize = 28.sp,
        fontWeight = FontWeight.Bold
    ),
    titleLarge = TextStyle(
        fontSize = 22.sp,
        fontWeight = FontWeight.SemiBold
    ),
    titleMedium = TextStyle(
        fontSize = 18.sp,
        fontWeight = FontWeight.SemiBold
    ),
    bodyLarge = TextStyle(
        fontSize = 17.sp,
        fontWeight = FontWeight.Normal
    ),
    bodyMedium = TextStyle(
        fontSize = 15.sp,
        fontWeight = FontWeight.Normal
    ),
    labelLarge = TextStyle(
        fontSize = 14.sp,
        fontWeight = FontWeight.Medium
    ),
    labelMedium = TextStyle(
        fontSize = 12.sp,
        fontWeight = FontWeight.Medium
    )
)

// ui/theme/Dimension.kt
object Spacing {
    val xs = 4.dp
    val sm = 8.dp
    val md = 12.dp
    val lg = 16.dp
    val xl = 24.dp
    val xxl = 32.dp
}

object CornerRadius {
    val small = 8.dp
    val medium = 12.dp
    val large = 16.dp
    val extraLarge = 20.dp
}

// ui/theme/Theme.kt
@Composable
fun MusiconTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val colorScheme = if (darkTheme) {
        darkColorScheme(
            primary = AccentGold,
            secondary = PrimaryBlack,
            background = Color(0xFF121212),
            surface = Color(0xFF1E1E1E),
            onPrimary = Color.White,
            onSecondary = Color.White,
            onBackground = Color.White,
            onSurface = Color.White
        )
    } else {
        lightColorScheme(
            primary = AccentGold,
            secondary = PrimaryBlack,
            background = Color.White,
            surface = Color(0xFFF5F5F5),
            onPrimary = Color.White,
            onSecondary = Color.White,
            onBackground = Color.Black,
            onSurface = Color.Black
        )
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = MusiconTypography,
        content = content
    )
}
```

### 4.2 공통 컴포넌트

```kotlin
// ui/components/badge/Badge.kt
@Composable
fun MusiconBadge(
    text: String,
    style: BadgeStyle = BadgeStyle.Primary,
    icon: ImageVector? = null,
    modifier: Modifier = Modifier
) {
    Surface(
        modifier = modifier,
        shape = CircleShape,
        color = style.backgroundColor
    ) {
        Row(
            modifier = Modifier.padding(horizontal = Spacing.sm, vertical = 4.dp),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically
        ) {
            icon?.let {
                Icon(
                    imageVector = it,
                    contentDescription = null,
                    modifier = Modifier.size(12.dp),
                    tint = style.textColor
                )
                Spacer(modifier = Modifier.width(4.dp))
            }
            Text(
                text = text,
                style = MaterialTheme.typography.labelMedium,
                color = style.textColor
            )
        }
    }
}

sealed class BadgeStyle(
    val backgroundColor: Color,
    val textColor: Color
) {
    object Primary : BadgeStyle(
        backgroundColor = Color.Black.copy(alpha = 0.08f),
        textColor = Color.Black
    )
    object Gold : BadgeStyle(
        backgroundColor = AccentGold.copy(alpha = 0.15f),
        textColor = AccentGold
    )
    data class Custom(
        val bgColor: Color,
        val txtColor: Color
    ) : BadgeStyle(bgColor, txtColor)
}

// ui/components/badge/SectionChip.kt
@Composable
fun SectionChip(
    section: SongSection,
    onClick: (() -> Unit)? = null,
    onDelete: (() -> Unit)? = null,
    modifier: Modifier = Modifier
) {
    val sectionColor = remember(section.type) {
        when (section.type) {
            SectionType.VERSE -> SectionVerse
            SectionType.CHORUS -> SectionChorus
            SectionType.PRE_CHORUS -> SectionPreChorus
            SectionType.BRIDGE -> SectionBridge
            SectionType.INTRO -> SectionIntro
            SectionType.OUTRO -> SectionOutro
            SectionType.INSTRUMENTAL -> SectionInstrumental
            SectionType.CUSTOM -> SectionCustom
        }
    }

    Surface(
        modifier = modifier.then(
            if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier
        ),
        shape = RoundedCornerShape(CornerRadius.small),
        color = sectionColor.copy(alpha = 0.15f)
    ) {
        Row(
            modifier = Modifier.padding(horizontal = Spacing.md, vertical = Spacing.sm),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = section.displayLabel,
                style = MaterialTheme.typography.labelLarge,
                color = sectionColor,
                fontWeight = FontWeight.SemiBold
            )

            onDelete?.let {
                Spacer(modifier = Modifier.width(Spacing.sm))
                IconButton(
                    onClick = it,
                    modifier = Modifier.size(20.dp)
                ) {
                    Icon(
                        imageVector = Icons.Default.Close,
                        contentDescription = "Delete",
                        tint = sectionColor,
                        modifier = Modifier.size(16.dp)
                    )
                }
            }
        }
    }
}
```

---

## 5. 네비게이션

### 5.1 Navigation Graph

```kotlin
// ui/navigation/Screen.kt
sealed class Screen(val route: String) {
    object SongList : Screen("song_list")
    object SongDetail : Screen("song_detail/{songId}") {
        fun createRoute(songId: String) = "song_detail/$songId"
    }
    object SetlistList : Screen("setlist_list")
    object SetlistDetail : Screen("setlist_detail/{setlistId}") {
        fun createRoute(setlistId: String) = "setlist_detail/$setlistId"
    }
    object SetlistItemDetail : Screen("setlist_item_detail/{itemId}") {
        fun createRoute(itemId: String) = "setlist_item_detail/$itemId"
    }
    object Settings : Screen("settings")
}

// ui/navigation/NavigationItem.kt
sealed class NavigationItem(
    val route: String,
    val title: String,
    val icon: ImageVector
) {
    object Songs : NavigationItem(
        route = Screen.SongList.route,
        title = "곡",
        icon = Icons.Default.MusicNote
    )
    object Setlists : NavigationItem(
        route = Screen.SetlistList.route,
        title = "콘티",
        icon = Icons.Default.QueueMusic
    )
    object Settings : NavigationItem(
        route = Screen.Settings.route,
        title = "설정",
        icon = Icons.Default.Settings
    )
}

// ui/MusiconApp.kt
@Composable
fun MusiconApp() {
    val navController = rememberNavController()
    val navBackStackEntry by navController.currentBackStackEntryAsState()
    val currentRoute = navBackStackEntry?.destination?.route

    val navigationItems = listOf(
        NavigationItem.Songs,
        NavigationItem.Setlists,
        NavigationItem.Settings
    )

    Scaffold(
        bottomBar = {
            if (currentRoute in navigationItems.map { it.route }) {
                MusiconBottomNavigation(
                    items = navigationItems,
                    currentRoute = currentRoute,
                    onItemClick = { item ->
                        navController.navigate(item.route) {
                            popUpTo(navController.graph.findStartDestination().id) {
                                saveState = true
                            }
                            launchSingleTop = true
                            restoreState = true
                        }
                    }
                )
            }
        }
    ) { paddingValues ->
        NavHost(
            navController = navController,
            startDestination = Screen.SongList.route,
            modifier = Modifier.padding(paddingValues)
        ) {
            // Songs
            composable(Screen.SongList.route) {
                SongListScreen(
                    onSongClick = { songId ->
                        navController.navigate(Screen.SongDetail.createRoute(songId))
                    }
                )
            }

            composable(
                route = Screen.SongDetail.route,
                arguments = listOf(navArgument("songId") { type = NavType.StringType })
            ) { backStackEntry ->
                val songId = backStackEntry.arguments?.getString("songId") ?: return@composable
                SongDetailScreen(
                    songId = songId,
                    onNavigateBack = { navController.navigateUp() }
                )
            }

            // Setlists
            composable(Screen.SetlistList.route) {
                SetlistListScreen(
                    onSetlistClick = { setlistId ->
                        navController.navigate(Screen.SetlistDetail.createRoute(setlistId))
                    }
                )
            }

            composable(
                route = Screen.SetlistDetail.route,
                arguments = listOf(navArgument("setlistId") { type = NavType.StringType })
            ) { backStackEntry ->
                val setlistId = backStackEntry.arguments?.getString("setlistId") ?: return@composable
                SetlistDetailScreen(
                    setlistId = setlistId,
                    onNavigateBack = { navController.navigateUp() },
                    onItemClick = { itemId ->
                        navController.navigate(Screen.SetlistItemDetail.createRoute(itemId))
                    }
                )
            }

            // Settings
            composable(Screen.Settings.route) {
                SettingsScreen()
            }
        }
    }
}

// ui/components/common/MusiconBottomNavigation.kt
@Composable
fun MusiconBottomNavigation(
    items: List<NavigationItem>,
    currentRoute: String?,
    onItemClick: (NavigationItem) -> Unit
) {
    NavigationBar(
        containerColor = MaterialTheme.colorScheme.surface,
        tonalElevation = 8.dp
    ) {
        items.forEach { item ->
            NavigationBarItem(
                icon = {
                    Icon(
                        imageVector = item.icon,
                        contentDescription = item.title
                    )
                },
                label = { Text(text = item.title) },
                selected = currentRoute == item.route,
                onClick = { onItemClick(item) },
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = AccentGold,
                    selectedTextColor = AccentGold,
                    indicatorColor = AccentGold.copy(alpha = 0.2f),
                    unselectedIconColor = Color.Gray,
                    unselectedTextColor = Color.Gray
                )
            )
        }
    }
}
```

---

## 6. 주요 기능 구현

### 6.1 곡 목록 화면 (SongListScreen)

```kotlin
// ui/screens/songs/SongListScreen.kt
@Composable
fun SongListScreen(
    viewModel: SongListViewModel = hiltViewModel(),
    onSongClick: (String) -> Unit
) {
    val uiState by viewModel.uiState.collectAsState()
    val searchQuery by viewModel.searchQuery.collectAsState()

    var showCreateDialog by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("곡") },
                actions = {
                    IconButton(onClick = { showCreateDialog = true }) {
                        Icon(
                            imageVector = Icons.Default.Add,
                            contentDescription = "Add Song",
                            tint = AccentGold
                        )
                    }
                }
            )
        }
    ) { padding ->
        Column(modifier = Modifier.padding(padding)) {
            // Search Bar
            SearchBar(
                query = searchQuery,
                onQueryChange = viewModel::onSearchQueryChange,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = Spacing.lg, vertical = Spacing.md)
            )

            // Content
            when (val state = uiState) {
                is SongListUiState.Loading -> {
                    LoadingView()
                }
                is SongListUiState.Empty -> {
                    EmptyStateView(
                        icon = Icons.Default.MusicNote,
                        title = "곡이 없습니다",
                        description = "새 곡을 추가하여 시작하세요"
                    )
                }
                is SongListUiState.Success -> {
                    LazyColumn(
                        contentPadding = PaddingValues(Spacing.lg)
                    ) {
                        items(
                            items = state.songs,
                            key = { it.id }
                        ) { song ->
                            SongCard(
                                song = song,
                                onClick = { onSongClick(song.id) },
                                onDelete = { viewModel.deleteSong(song.id) }
                            )
                            Spacer(modifier = Modifier.height(Spacing.md))
                        }
                    }
                }
                is SongListUiState.Error -> {
                    ErrorView(message = state.message)
                }
            }
        }
    }

    if (showCreateDialog) {
        CreateSongDialog(
            onDismiss = { showCreateDialog = false },
            onCreate = { title ->
                viewModel.createSong(title)
                showCreateDialog = false
            }
        )
    }
}

// ui/components/card/SongCard.kt
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SongCard(
    song: Song,
    onClick: () -> Unit,
    onDelete: () -> Unit,
    modifier: Modifier = Modifier
) {
    val dismissState = rememberSwipeToDismissBoxState(
        confirmValueChange = { value ->
            if (value == SwipeToDismissBoxValue.EndToStart) {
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
                    .background(Color.Red)
                    .padding(horizontal = Spacing.lg),
                contentAlignment = Alignment.CenterEnd
            ) {
                Icon(
                    imageVector = Icons.Default.Delete,
                    contentDescription = "Delete",
                    tint = Color.White
                )
            }
        }
    ) {
        Card(
            onClick = onClick,
            modifier = modifier.fillMaxWidth(),
            shape = RoundedCornerShape(CornerRadius.medium),
            elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
        ) {
            Column(
                modifier = Modifier.padding(Spacing.lg)
            ) {
                // Title
                Text(
                    text = song.title,
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )

                Spacer(modifier = Modifier.height(Spacing.sm))

                // Music Info Badges
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                    verticalArrangement = Arrangement.spacedBy(Spacing.xs)
                ) {
                    song.key?.let {
                        MusiconBadge(
                            text = "Key: $it",
                            style = BadgeStyle.Custom(
                                SectionIntro.copy(alpha = 0.15f),
                                SectionIntro
                            ),
                            icon = Icons.Default.Key
                        )
                    }
                    song.tempo?.let {
                        MusiconBadge(
                            text = "$it BPM",
                            style = BadgeStyle.Custom(
                                SectionOutro.copy(alpha = 0.15f),
                                SectionOutro
                            ),
                            icon = Icons.Default.Speed
                        )
                    }
                    song.timeSignature?.let {
                        MusiconBadge(
                            text = it,
                            style = BadgeStyle.Custom(
                                SectionBridge.copy(alpha = 0.15f),
                                SectionBridge
                            )
                        )
                    }
                }

                // Song Structure
                if (song.sections.isNotEmpty()) {
                    Spacer(modifier = Modifier.height(Spacing.md))
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                        verticalArrangement = Arrangement.spacedBy(Spacing.xs)
                    ) {
                        song.sections.take(5).forEach { section ->
                            SectionChip(section = section)
                        }
                        if (song.sections.size > 5) {
                            Text(
                                text = "+${song.sections.size - 5}",
                                style = MaterialTheme.typography.labelMedium,
                                color = Color.Gray
                            )
                        }
                    }
                }

                // Sheet Music Count
                if (song.sheetMusicImages.isNotEmpty()) {
                    Spacer(modifier = Modifier.height(Spacing.sm))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = Icons.Default.Image,
                            contentDescription = null,
                            tint = Color.Gray,
                            modifier = Modifier.size(16.dp)
                        )
                        Spacer(modifier = Modifier.width(4.dp))
                        Text(
                            text = "${song.sheetMusicImages.size}장",
                            style = MaterialTheme.typography.labelMedium,
                            color = Color.Gray
                        )
                    }
                }
            }
        }
    }
}
```

### 6.2 곡 상세 화면 (SongDetailScreen)

```kotlin
// ui/screens/songs/SongDetailScreen.kt
@Composable
fun SongDetailScreen(
    songId: String,
    viewModel: SongDetailViewModel = hiltViewModel(),
    onNavigateBack: () -> Unit
) {
    val uiState by viewModel.uiState.collectAsState()
    var isEditing by remember { mutableStateOf(false) }

    LaunchedEffect(songId) {
        viewModel.loadSong(songId)
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(if (isEditing) "곡 편집" else "곡 상세") },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.Default.ArrowBack, "Back")
                    }
                },
                actions = {
                    IconButton(onClick = { isEditing = !isEditing }) {
                        Icon(
                            imageVector = if (isEditing) Icons.Default.Check else Icons.Default.Edit,
                            contentDescription = if (isEditing) "Done" else "Edit",
                            tint = AccentGold
                        )
                    }
                }
            )
        }
    ) { padding ->
        when (val state = uiState) {
            is SongDetailUiState.Loading -> LoadingView()
            is SongDetailUiState.Error -> ErrorView(state.message)
            is SongDetailUiState.Success -> {
                LazyColumn(
                    modifier = Modifier.padding(padding),
                    contentPadding = PaddingValues(Spacing.lg)
                ) {
                    // Song Info Section
                    item {
                        SongInfoSection(
                            song = state.song,
                            isEditing = isEditing,
                            onUpdate = viewModel::updateSong
                        )
                        Spacer(modifier = Modifier.height(Spacing.xl))
                    }

                    // Song Structure Section
                    item {
                        SongStructureSection(
                            sections = state.song.sections,
                            isEditing = isEditing,
                            onAddSection = viewModel::addSection,
                            onDeleteSection = viewModel::deleteSection,
                            onReorderSections = viewModel::reorderSections
                        )
                        Spacer(modifier = Modifier.height(Spacing.xl))
                    }

                    // Sheet Music Section
                    item {
                        SheetMusicSection(
                            images = state.song.sheetMusicImages,
                            isEditing = isEditing,
                            onAddImage = viewModel::addSheetMusicImage,
                            onDeleteImage = viewModel::deleteSheetMusicImage
                        )
                    }
                }
            }
        }
    }
}

// ui/screens/songs/components/SongInfoSection.kt
@Composable
fun SongInfoSection(
    song: Song,
    isEditing: Boolean,
    onUpdate: (Song) -> Unit
) {
    var title by remember(song) { mutableStateOf(song.title) }
    var key by remember(song) { mutableStateOf(song.key ?: "") }
    var tempo by remember(song) { mutableStateOf(song.tempo?.toString() ?: "") }
    var timeSignature by remember(song) { mutableStateOf(song.timeSignature ?: "") }
    var notes by remember(song) { mutableStateOf(song.notes ?: "") }

    LaunchedEffect(key1 = title, key2 = key, key3 = tempo, key4 = timeSignature, key5 = notes) {
        if (isEditing) {
            val updatedSong = song.copy(
                title = title,
                key = key.takeIf { it.isNotBlank() },
                tempo = tempo.toIntOrNull(),
                timeSignature = timeSignature.takeIf { it.isNotBlank() },
                notes = notes.takeIf { it.isNotBlank() }
            )
            onUpdate(updatedSong)
        }
    }

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(CornerRadius.medium)
    ) {
        Column(modifier = Modifier.padding(Spacing.lg)) {
            Text(
                text = "곡 정보",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold
            )

            Spacer(modifier = Modifier.height(Spacing.md))

            // Title
            if (isEditing) {
                OutlinedTextField(
                    value = title,
                    onValueChange = { title = it },
                    label = { Text("제목") },
                    modifier = Modifier.fillMaxWidth()
                )
            } else {
                Text(
                    text = song.title,
                    style = MaterialTheme.typography.headlineMedium,
                    fontWeight = FontWeight.Bold
                )
            }

            Spacer(modifier = Modifier.height(Spacing.lg))

            // Music Properties Row
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(Spacing.md)
            ) {
                // Key
                if (isEditing) {
                    OutlinedTextField(
                        value = key,
                        onValueChange = { key = it },
                        label = { Text("Key") },
                        modifier = Modifier.weight(1f)
                    )
                } else {
                    song.key?.let {
                        MusiconBadge(
                            text = "Key: $it",
                            style = BadgeStyle.Custom(
                                SectionIntro.copy(alpha = 0.15f),
                                SectionIntro
                            ),
                            icon = Icons.Default.Key
                        )
                    }
                }

                // Tempo
                if (isEditing) {
                    OutlinedTextField(
                        value = tempo,
                        onValueChange = { tempo = it.filter { char -> char.isDigit() } },
                        label = { Text("Tempo (BPM)") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        modifier = Modifier.weight(1f)
                    )
                } else {
                    song.tempo?.let {
                        MusiconBadge(
                            text = "$it BPM",
                            style = BadgeStyle.Custom(
                                SectionOutro.copy(alpha = 0.15f),
                                SectionOutro
                            ),
                            icon = Icons.Default.Speed
                        )
                    }
                }

                // Time Signature
                if (isEditing) {
                    OutlinedTextField(
                        value = timeSignature,
                        onValueChange = { timeSignature = it },
                        label = { Text("박자") },
                        modifier = Modifier.weight(1f)
                    )
                } else {
                    song.timeSignature?.let {
                        MusiconBadge(
                            text = it,
                            style = BadgeStyle.Custom(
                                SectionBridge.copy(alpha = 0.15f),
                                SectionBridge
                            )
                        )
                    }
                }
            }

            // Notes
            if (isEditing || !song.notes.isNullOrBlank()) {
                Spacer(modifier = Modifier.height(Spacing.lg))

                if (isEditing) {
                    OutlinedTextField(
                        value = notes,
                        onValueChange = { notes = it },
                        label = { Text("메모") },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(120.dp),
                        maxLines = 5
                    )
                } else {
                    Text(
                        text = song.notes ?: "",
                        style = MaterialTheme.typography.bodyMedium,
                        color = Color.Gray
                    )
                }
            }
        }
    }
}

// ui/screens/songs/components/SongStructureSection.kt
@Composable
fun SongStructureSection(
    sections: List<SongSection>,
    isEditing: Boolean,
    onAddSection: (SectionType) -> Unit,
    onDeleteSection: (String) -> Unit,
    onReorderSections: (List<SongSection>) -> Unit
) {
    var showAddDialog by remember { mutableStateOf(false) }
    val dragDropState = rememberReorderableLazyListState(
        onMove = { from, to ->
            val reordered = sections.toMutableList().apply {
                add(to.index, removeAt(from.index))
            }.mapIndexed { index, section ->
                section.copy(order = index)
            }
            onReorderSections(reordered)
        }
    )

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(CornerRadius.medium)
    ) {
        Column(modifier = Modifier.padding(Spacing.lg)) {
            // Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "구조",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )

                if (isEditing) {
                    // Quick Add Buttons
                    Row(horizontalArrangement = Arrangement.spacedBy(Spacing.sm)) {
                        SectionType.values().take(4).forEach { type ->
                            FilledTonalButton(
                                onClick = { onAddSection(type) },
                                modifier = Modifier.height(32.dp),
                                contentPadding = PaddingValues(horizontal = Spacing.sm)
                            ) {
                                Text(
                                    text = type.rawValue,
                                    style = MaterialTheme.typography.labelMedium
                                )
                            }
                        }
                        IconButton(
                            onClick = { showAddDialog = true },
                            modifier = Modifier.size(32.dp)
                        ) {
                            Icon(
                                imageVector = Icons.Default.MoreHoriz,
                                contentDescription = "More"
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(Spacing.md))

            // Sections List
            if (sections.isEmpty()) {
                EmptyStateView(
                    icon = Icons.Default.QueueMusic,
                    title = "곡 구조가 없습니다",
                    description = "섹션을 추가하여 곡의 구조를 만들어보세요"
                )
            } else {
                if (isEditing) {
                    // Drag & Drop List
                    LazyColumn(
                        state = dragDropState.listState,
                        modifier = Modifier
                            .fillMaxWidth()
                            .reorderable(dragDropState)
                    ) {
                        itemsIndexed(
                            items = sections,
                            key = { _, section -> section.id }
                        ) { index, section ->
                            ReorderableItem(dragDropState, key = section.id) { isDragging ->
                                val elevation = animateDpAsState(
                                    if (isDragging) 8.dp else 0.dp,
                                    label = "elevation"
                                )

                                Surface(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(vertical = Spacing.xs),
                                    shadowElevation = elevation.value,
                                    shape = RoundedCornerShape(CornerRadius.small)
                                ) {
                                    Row(
                                        modifier = Modifier
                                            .padding(Spacing.sm),
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Icon(
                                            imageVector = Icons.Default.DragHandle,
                                            contentDescription = "Drag",
                                            modifier = Modifier
                                                .detectReorderAfterLongPress(dragDropState)
                                                .padding(end = Spacing.sm)
                                        )

                                        SectionChip(
                                            section = section,
                                            onDelete = { onDeleteSection(section.id) },
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                            }
                        }
                    }
                } else {
                    // Static Flow Layout
                    FlowRow(
                        horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                        verticalArrangement = Arrangement.spacedBy(Spacing.sm)
                    ) {
                        sections.forEachIndexed { index, section ->
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                SectionChip(section = section)
                                if (index < sections.size - 1) {
                                    Icon(
                                        imageVector = Icons.Default.ArrowForward,
                                        contentDescription = null,
                                        tint = Color.Gray,
                                        modifier = Modifier
                                            .size(16.dp)
                                            .padding(horizontal = 4.dp)
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showAddDialog) {
        AddSectionDialog(
            onDismiss = { showAddDialog = false },
            onAdd = { type, label, customName ->
                onAddSection(type)
                showAddDialog = false
            }
        )
    }
}
```

---

이 문서는 **Part 1**입니다.
계속해서 다음 내용을 작성하시겠습니까?

- **Part 2**: 설정 화면, PDF 생성, 이미지 처리
- **Part 3**: Firebase 동기화, 테스팅, 배포
