# Musicon Android 완전 구현 가이드 - Part 3
**Firebase 동기화, 테스팅, 배포**

---

## 8. Firebase 동기화

### 8.1 Firebase 설정

```kotlin
// google-services.json 추가 필요
// app/build.gradle
plugins {
    id 'com.google.gms.google-services'
}

dependencies {
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
    implementation 'com.google.firebase:firebase-firestore-ktx'
    implementation 'com.google.firebase:firebase-storage-ktx'
    implementation 'com.google.firebase:firebase-auth-ktx'
}
```

### 8.2 Firebase Service 구현

```kotlin
// data/remote/FirebaseService.kt
@Singleton
class FirebaseService @Inject constructor() {

    private val firestore = FirebaseFirestore.getInstance()
    private val storage = FirebaseStorage.getInstance()
    private val auth = FirebaseAuth.getInstance()

    companion object {
        private const val SONGS_COLLECTION = "songs"
        private const val SETLISTS_COLLECTION = "setlists"
        private const val CUSTOM_SECTIONS_COLLECTION = "custom_section_types"
        private const val IMAGES_STORAGE_PATH = "sheet_music_images"
    }

    /**
     * 현재 사용자 ID (Firebase Auth)
     */
    private val currentUserId: String?
        get() = auth.currentUser?.uid

    /**
     * 사용자별 컬렉션 경로
     */
    private fun userCollection(collection: String): CollectionReference {
        val userId = currentUserId ?: throw IllegalStateException("User not authenticated")
        return firestore.collection("users").document(userId).collection(collection)
    }

    // MARK: - Song Sync

    suspend fun syncSong(song: Song): Result<Unit> = withContext(Dispatchers.IO) {
        try {
            // 1. Upload sheet music images to Storage
            val imageUrls = song.sheetMusicImages.mapIndexed { index, imageData ->
                uploadImage(song.id, index, imageData).getOrThrow()
            }

            // 2. Create Firestore document
            val songData = hashMapOf(
                "id" to song.id,
                "title" to song.title,
                "createdAt" to song.createdAt,
                "updatedAt" to song.updatedAt,
                "tempo" to song.tempo,
                "key" to song.key,
                "timeSignature" to song.timeSignature,
                "notes" to song.notes,
                "imageUrls" to imageUrls,
                "sections" to song.sections.map { section ->
                    hashMapOf(
                        "id" to section.id,
                        "type" to section.type.rawValue,
                        "order" to section.order,
                        "customLabel" to section.customLabel,
                        "customName" to section.customName
                    )
                }
            )

            userCollection(SONGS_COLLECTION)
                .document(song.id)
                .set(songData)
                .await()

            Result.success(Unit)
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to sync song: ${e.message}")
            Result.failure(e)
        }
    }

    suspend fun fetchSongs(): Result<List<Song>> = withContext(Dispatchers.IO) {
        try {
            val snapshot = userCollection(SONGS_COLLECTION)
                .orderBy("createdAt", Query.Direction.DESCENDING)
                .get()
                .await()

            val songs = snapshot.documents.mapNotNull { doc ->
                parseSongDocument(doc)
            }

            Result.success(songs)
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to fetch songs: ${e.message}")
            Result.failure(e)
        }
    }

    suspend fun deleteSong(songId: String): Result<Unit> = withContext(Dispatchers.IO) {
        try {
            // 1. Delete images from Storage
            deleteImagesForSong(songId)

            // 2. Delete Firestore document
            userCollection(SONGS_COLLECTION)
                .document(songId)
                .delete()
                .await()

            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    // MARK: - Setlist Sync

    suspend fun syncSetlist(setlist: Setlist): Result<Unit> = withContext(Dispatchers.IO) {
        try {
            // Upload setlist item images
            val itemsData = setlist.items.map { item ->
                val imageUrls = item.sheetMusicImages.mapIndexed { index, imageData ->
                    uploadImage("${setlist.id}_${item.id}", index, imageData).getOrThrow()
                }

                hashMapOf(
                    "id" to item.id,
                    "order" to item.order,
                    "originalSongId" to item.originalSongId,
                    "title" to item.title,
                    "key" to item.key,
                    "tempo" to item.tempo,
                    "timeSignature" to item.timeSignature,
                    "notes" to item.notes,
                    "imageUrls" to imageUrls,
                    "sections" to item.sections.map { section ->
                        hashMapOf(
                            "id" to section.id,
                            "type" to section.type.rawValue,
                            "order" to section.order,
                            "customLabel" to section.customLabel,
                            "customName" to section.customName
                        )
                    }
                )
            }

            val setlistData = hashMapOf(
                "id" to setlist.id,
                "title" to setlist.title,
                "createdAt" to setlist.createdAt,
                "updatedAt" to setlist.updatedAt,
                "performanceDate" to setlist.performanceDate,
                "notes" to setlist.notes,
                "items" to itemsData
            )

            userCollection(SETLISTS_COLLECTION)
                .document(setlist.id)
                .set(setlistData)
                .await()

            Result.success(Unit)
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to sync setlist: ${e.message}")
            Result.failure(e)
        }
    }

    suspend fun fetchSetlists(): Result<List<Setlist>> = withContext(Dispatchers.IO) {
        try {
            val snapshot = userCollection(SETLISTS_COLLECTION)
                .orderBy("createdAt", Query.Direction.DESCENDING)
                .get()
                .await()

            val setlists = snapshot.documents.mapNotNull { doc ->
                parseSetlistDocument(doc)
            }

            Result.success(setlists)
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to fetch setlists: ${e.message}")
            Result.failure(e)
        }
    }

    // MARK: - Image Upload/Download

    private suspend fun uploadImage(
        parentId: String,
        index: Int,
        imageData: ByteArray
    ): Result<String> = withContext(Dispatchers.IO) {
        try {
            val userId = currentUserId ?: throw IllegalStateException("User not authenticated")
            val imagePath = "$IMAGES_STORAGE_PATH/$userId/$parentId/$index.jpg"
            val imageRef = storage.reference.child(imagePath)

            imageRef.putBytes(imageData).await()
            val downloadUrl = imageRef.downloadUrl.await().toString()

            Result.success(downloadUrl)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private suspend fun downloadImage(imageUrl: String): ByteArray? {
        return try {
            val imageRef = storage.getReferenceFromUrl(imageUrl)
            imageRef.getBytes(10 * 1024 * 1024).await()
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to download image: ${e.message}")
            null
        }
    }

    private suspend fun deleteImagesForSong(songId: String) {
        try {
            val userId = currentUserId ?: return
            val folderRef = storage.reference.child("$IMAGES_STORAGE_PATH/$userId/$songId")

            folderRef.listAll().await().items.forEach { item ->
                item.delete().await()
            }
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to delete images: ${e.message}")
        }
    }

    // MARK: - Document Parsing

    private suspend fun parseSongDocument(doc: DocumentSnapshot): Song? {
        return try {
            val imageUrls = doc.get("imageUrls") as? List<String> ?: emptyList()
            val imageData = imageUrls.mapNotNull { url -> downloadImage(url) }

            val sectionsData = doc.get("sections") as? List<Map<String, Any>> ?: emptyList()
            val sections = sectionsData.mapNotNull { sectionMap ->
                val typeStr = sectionMap["type"] as? String ?: return@mapNotNull null
                val type = SectionType.fromRawValue(typeStr) ?: return@mapNotNull null

                SongSection(
                    id = sectionMap["id"] as? String ?: UUID.randomUUID().toString(),
                    type = type,
                    order = (sectionMap["order"] as? Long)?.toInt() ?: 0,
                    customLabel = sectionMap["customLabel"] as? String,
                    customName = sectionMap["customName"] as? String
                )
            }

            Song(
                id = doc.getString("id") ?: return null,
                title = doc.getString("title") ?: return null,
                createdAt = doc.getLong("createdAt") ?: System.currentTimeMillis(),
                updatedAt = doc.getLong("updatedAt") ?: System.currentTimeMillis(),
                tempo = doc.getLong("tempo")?.toInt(),
                key = doc.getString("key"),
                timeSignature = doc.getString("timeSignature"),
                notes = doc.getString("notes"),
                sheetMusicImages = imageData,
                sections = sections
            )
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to parse song document: ${e.message}")
            null
        }
    }

    private suspend fun parseSetlistDocument(doc: DocumentSnapshot): Setlist? {
        return try {
            val itemsData = doc.get("items") as? List<Map<String, Any>> ?: emptyList()
            val items = itemsData.mapNotNull { itemMap ->
                val imageUrls = itemMap["imageUrls"] as? List<String> ?: emptyList()
                val imageData = imageUrls.mapNotNull { url -> downloadImage(url) }

                val sectionsData = itemMap["sections"] as? List<Map<String, Any>> ?: emptyList()
                val sections = sectionsData.mapNotNull { sectionMap ->
                    val typeStr = sectionMap["type"] as? String ?: return@mapNotNull null
                    val type = SectionType.fromRawValue(typeStr) ?: return@mapNotNull null

                    SetlistItemSection(
                        id = sectionMap["id"] as? String ?: UUID.randomUUID().toString(),
                        type = type,
                        order = (sectionMap["order"] as? Long)?.toInt() ?: 0,
                        customLabel = sectionMap["customLabel"] as? String,
                        customName = sectionMap["customName"] as? String
                    )
                }

                SetlistItem(
                    id = itemMap["id"] as? String ?: return@mapNotNull null,
                    order = (itemMap["order"] as? Long)?.toInt() ?: 0,
                    originalSongId = itemMap["originalSongId"] as? String,
                    title = itemMap["title"] as? String ?: return@mapNotNull null,
                    key = itemMap["key"] as? String,
                    tempo = (itemMap["tempo"] as? Long)?.toInt(),
                    timeSignature = itemMap["timeSignature"] as? String,
                    notes = itemMap["notes"] as? String,
                    sheetMusicImages = imageData,
                    sections = sections
                )
            }

            Setlist(
                id = doc.getString("id") ?: return null,
                title = doc.getString("title") ?: return null,
                createdAt = doc.getLong("createdAt") ?: System.currentTimeMillis(),
                updatedAt = doc.getLong("updatedAt") ?: System.currentTimeMillis(),
                performanceDate = doc.getLong("performanceDate"),
                notes = doc.getString("notes"),
                items = items
            )
        } catch (e: Exception) {
            Log.e("FirebaseService", "Failed to parse setlist document: ${e.message}")
            null
        }
    }
}
```

### 8.3 동기화 Repository

```kotlin
// data/repository/SyncRepositoryImpl.kt
class SyncRepositoryImpl @Inject constructor(
    private val songDao: SongDao,
    private val setlistDao: SetlistDao,
    private val firebaseService: FirebaseService,
    private val connectivityManager: ConnectivityManager
) : SyncRepository {

    override fun observeSyncStatus(): Flow<SyncStatus> = flow {
        while (true) {
            if (!isNetworkAvailable()) {
                emit(SyncStatus.NotAvailable)
            } else {
                try {
                    val auth = FirebaseAuth.getInstance()
                    if (auth.currentUser == null) {
                        emit(SyncStatus.NotAvailable)
                    } else {
                        emit(SyncStatus.Synced)
                    }
                } catch (e: Exception) {
                    emit(SyncStatus.Error(e.message ?: "Unknown error"))
                }
            }
            delay(5000) // Check every 5 seconds
        }
    }

    override suspend fun syncAll(): Result<Unit> = withContext(Dispatchers.IO) {
        if (!isNetworkAvailable()) {
            return@withContext Result.failure(Exception("No network connection"))
        }

        try {
            // Sync songs
            syncSongsToCloud()

            // Sync setlists
            syncSetlistsToCloud()

            // Fetch from cloud
            fetchFromCloud()

            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private suspend fun syncSongsToCloud() {
        val localSongs = songDao.getAllSongsFlow().first()
        localSongs.forEach { songWithSections ->
            val song = songWithSections.toDomainModel()
            firebaseService.syncSong(song)
        }
    }

    private suspend fun syncSetlistsToCloud() {
        val localSetlists = setlistDao.getAllSetlistsFlow().first()
        localSetlists.forEach { setlistWithItems ->
            val setlist = setlistWithItems.toDomainModel()
            firebaseService.syncSetlist(setlist)
        }
    }

    private suspend fun fetchFromCloud() {
        // Fetch songs
        firebaseService.fetchSongs().onSuccess { cloudSongs ->
            cloudSongs.forEach { song ->
                val songEntity = song.toEntity()
                val imageEntities = song.toImageEntities()
                val sectionEntities = song.toSectionEntities()

                songDao.insertSongWithRelations(songEntity, imageEntities, sectionEntities)
            }
        }

        // Fetch setlists
        firebaseService.fetchSetlists().onSuccess { cloudSetlists ->
            cloudSetlists.forEach { setlist ->
                val setlistEntity = setlist.toEntity()
                val itemEntities = setlist.toItemEntities()

                setlistDao.insertSetlistWithItems(setlistEntity, itemEntities)
            }
        }
    }

    private fun isNetworkAvailable(): Boolean {
        val network = connectivityManager.activeNetwork ?: return false
        val capabilities = connectivityManager.getNetworkCapabilities(network) ?: return false
        return capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }
}

sealed class SyncStatus {
    object Synced : SyncStatus()
    object Syncing : SyncStatus()
    data class Error(val message: String) : SyncStatus()
    object NotAvailable : SyncStatus()
}
```

### 8.4 WorkManager 백그라운드 동기화

```kotlin
// data/sync/SyncWorker.kt
@HiltWorker
class SyncWorker @AssistedInject constructor(
    @Assisted context: Context,
    @Assisted params: WorkerParameters,
    private val syncRepository: SyncRepository
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        return try {
            syncRepository.syncAll().fold(
                onSuccess = { Result.success() },
                onFailure = {
                    Log.e("SyncWorker", "Sync failed: ${it.message}")
                    Result.retry()
                }
            )
        } catch (e: Exception) {
            Log.e("SyncWorker", "Worker failed: ${e.message}")
            Result.failure()
        }
    }

    companion object {
        const val WORK_NAME = "musicon_sync_work"

        fun schedule(context: Context) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()

            val syncRequest = PeriodicWorkRequestBuilder<SyncWorker>(
                repeatInterval = 15,
                repeatIntervalTimeUnit = TimeUnit.MINUTES
            )
                .setConstraints(constraints)
                .setBackoffCriteria(
                    BackoffPolicy.EXPONENTIAL,
                    10,
                    TimeUnit.SECONDS
                )
                .build()

            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.KEEP,
                syncRequest
            )
        }
    }
}

// MusiconApplication.kt
@HiltAndroidApp
class MusiconApplication : Application() {

    override fun onCreate() {
        super.onCreate()

        // Schedule background sync
        SyncWorker.schedule(this)
    }
}
```

---

## 9. 테스팅

### 9.1 Unit Tests

```kotlin
// domain/usecase/GetSongsUseCaseTest.kt
@ExperimentalCoroutinesTest
class GetSongsUseCaseTest {

    private lateinit var getSongsUseCase: GetSongsUseCase
    private lateinit var songRepository: SongRepository
    private val testDispatcher = UnconfinedTestDispatcher()

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        songRepository = mockk()
        getSongsUseCase = GetSongsUseCase(songRepository)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `invoke returns songs from repository`() = runTest {
        // Given
        val expectedSongs = listOf(
            Song(id = "1", title = "Test Song 1"),
            Song(id = "2", title = "Test Song 2")
        )
        every { songRepository.getAllSongs() } returns flowOf(expectedSongs)

        // When
        val result = getSongsUseCase().first()

        // Then
        assertEquals(expectedSongs, result)
        verify { songRepository.getAllSongs() }
    }

    @Test
    fun `invoke filters empty title songs`() = runTest {
        // Given
        val songs = listOf(
            Song(id = "1", title = "Valid Song"),
            Song(id = "2", title = ""),
            Song(id = "3", title = "Another Valid")
        )
        every { songRepository.getAllSongs() } returns flowOf(songs)

        // When
        val result = getSongsUseCase().first()

        // Then
        assertEquals(2, result.size)
        assertTrue(result.none { it.title.isEmpty() })
    }
}

// data/repository/SongRepositoryImplTest.kt
@ExperimentalCoroutinesTest
class SongRepositoryImplTest {

    private lateinit var repository: SongRepositoryImpl
    private lateinit var songDao: SongDao
    private lateinit var firebaseService: FirebaseService
    private val testDispatcher = UnconfinedTestDispatcher()

    @Before
    fun setup() {
        Dispatchers.setMain(testDispatcher)
        songDao = mockk(relaxed = true)
        firebaseService = mockk(relaxed = true)
        repository = SongRepositoryImpl(songDao, firebaseService)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun `createSong inserts to database and syncs to cloud`() = runTest {
        // Given
        val song = Song(id = "1", title = "Test Song")
        coEvery { songDao.insertSongWithRelations(any(), any(), any()) } just Runs
        coEvery { firebaseService.syncSong(any()) } returns Result.success(Unit)

        // When
        val result = repository.createSong(song)

        // Then
        assertTrue(result.isSuccess)
        coVerify { songDao.insertSongWithRelations(any(), any(), any()) }
        coVerify { firebaseService.syncSong(song) }
    }

    @Test
    fun `createSong handles database failure`() = runTest {
        // Given
        val song = Song(id = "1", title = "Test Song")
        coEvery { songDao.insertSongWithRelations(any(), any(), any()) } throws Exception("DB Error")

        // When
        val result = repository.createSong(song)

        // Then
        assertTrue(result.isFailure)
        assertEquals("DB Error", result.exceptionOrNull()?.message)
    }
}
```

### 9.2 UI Tests (Compose)

```kotlin
// ui/screens/songs/SongListScreenTest.kt
@ExperimentalCoroutinesTest
class SongListScreenTest {

    @get:Rule
    val composeTestRule = createComposeRule()

    private lateinit var viewModel: SongListViewModel
    private lateinit var getSongsUseCase: GetSongsUseCase
    private lateinit var deleteSongUseCase: DeleteSongUseCase

    @Before
    fun setup() {
        getSongsUseCase = mockk()
        deleteSongUseCase = mockk(relaxed = true)
        viewModel = SongListViewModel(getSongsUseCase, deleteSongUseCase)
    }

    @Test
    fun loadingState_showsLoadingIndicator() {
        // Given
        every { getSongsUseCase() } returns flow { delay(Long.MAX_VALUE) }

        // When
        composeTestRule.setContent {
            MusiconTheme {
                SongListScreen(
                    viewModel = viewModel,
                    onSongClick = {}
                )
            }
        }

        // Then
        composeTestRule.onNodeWithTag("loading_indicator").assertExists()
    }

    @Test
    fun emptyState_showsEmptyMessage() {
        // Given
        every { getSongsUseCase() } returns flowOf(emptyList())

        // When
        composeTestRule.setContent {
            MusiconTheme {
                SongListScreen(
                    viewModel = viewModel,
                    onSongClick = {}
                )
            }
        }

        // Then
        composeTestRule.onNodeWithText("곡이 없습니다").assertExists()
    }

    @Test
    fun successState_displaysSongList() {
        // Given
        val songs = listOf(
            Song(id = "1", title = "Test Song 1"),
            Song(id = "2", title = "Test Song 2")
        )
        every { getSongsUseCase() } returns flowOf(songs)

        // When
        composeTestRule.setContent {
            MusiconTheme {
                SongListScreen(
                    viewModel = viewModel,
                    onSongClick = {}
                )
            }
        }

        // Then
        composeTestRule.onNodeWithText("Test Song 1").assertExists()
        composeTestRule.onNodeWithText("Test Song 2").assertExists()
    }

    @Test
    fun searchQuery_filtersSongs() {
        // Given
        val songs = listOf(
            Song(id = "1", title = "Amazing Grace"),
            Song(id = "2", title = "How Great Thou Art")
        )
        every { getSongsUseCase() } returns flowOf(songs)

        // When
        composeTestRule.setContent {
            MusiconTheme {
                SongListScreen(
                    viewModel = viewModel,
                    onSongClick = {}
                )
            }
        }

        composeTestRule.onNodeWithTag("search_field").performTextInput("Grace")

        // Then
        composeTestRule.onNodeWithText("Amazing Grace").assertExists()
        composeTestRule.onNodeWithText("How Great Thou Art").assertDoesNotExist()
    }

    @Test
    fun songCard_click_navigatesToDetail() {
        // Given
        val songs = listOf(Song(id = "1", title = "Test Song"))
        every { getSongsUseCase() } returns flowOf(songs)

        var clickedSongId: String? = null

        // When
        composeTestRule.setContent {
            MusiconTheme {
                SongListScreen(
                    viewModel = viewModel,
                    onSongClick = { clickedSongId = it }
                )
            }
        }

        composeTestRule.onNodeWithText("Test Song").performClick()

        // Then
        assertEquals("1", clickedSongId)
    }
}
```

### 9.3 Integration Tests

```kotlin
// data/integration/SongRepositoryIntegrationTest.kt
@RunWith(AndroidJUnit4::class)
class SongRepositoryIntegrationTest {

    private lateinit var database: MusiconDatabase
    private lateinit var songDao: SongDao
    private lateinit var repository: SongRepository

    @Before
    fun setup() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(
            context,
            MusiconDatabase::class.java
        ).build()

        songDao = database.songDao()
        repository = SongRepositoryImpl(songDao, mockk(relaxed = true))
    }

    @After
    fun tearDown() {
        database.close()
    }

    @Test
    fun createAndRetrieveSong() = runBlocking {
        // Given
        val song = Song(
            id = "test-1",
            title = "Test Song",
            tempo = 120,
            key = "C",
            sections = listOf(
                SongSection(id = "s1", type = SectionType.VERSE, order = 0),
                SongSection(id = "s2", type = SectionType.CHORUS, order = 1)
            )
        )

        // When
        repository.createSong(song)
        val retrieved = repository.getSongById("test-1")

        // Then
        assertNotNull(retrieved)
        assertEquals("Test Song", retrieved?.title)
        assertEquals(120, retrieved?.tempo)
        assertEquals("C", retrieved?.key)
        assertEquals(2, retrieved?.sections?.size)
    }

    @Test
    fun updateSong() = runBlocking {
        // Given
        val song = Song(id = "test-1", title = "Original Title")
        repository.createSong(song)

        // When
        val updated = song.copy(title = "Updated Title", tempo = 140)
        repository.updateSong(updated)

        val retrieved = repository.getSongById("test-1")

        // Then
        assertEquals("Updated Title", retrieved?.title)
        assertEquals(140, retrieved?.tempo)
    }

    @Test
    fun deleteSong() = runBlocking {
        // Given
        val song = Song(id = "test-1", title = "To Be Deleted")
        repository.createSong(song)

        // When
        repository.deleteSong("test-1")
        val retrieved = repository.getSongById("test-1")

        // Then
        assertNull(retrieved)
    }

    @Test
    fun getAllSongs_returnsSortedByCreatedAt() = runBlocking {
        // Given
        val song1 = Song(id = "1", title = "First", createdAt = 1000)
        val song2 = Song(id = "2", title = "Second", createdAt = 2000)
        val song3 = Song(id = "3", title = "Third", createdAt = 3000)

        repository.createSong(song1)
        repository.createSong(song3)
        repository.createSong(song2)

        // When
        val songs = repository.getAllSongs().first()

        // Then
        assertEquals(3, songs.size)
        assertEquals("Third", songs[0].title) // Most recent first
        assertEquals("Second", songs[1].title)
        assertEquals("First", songs[2].title)
    }
}
```

---

## 10. 배포

### 10.1 빌드 설정

```gradle
// app/build.gradle
android {
    defaultConfig {
        applicationId "com.yourcompany.musicon"
        versionCode 1
        versionName "1.0.0"
    }

    buildTypes {
        debug {
            applicationIdSuffix ".debug"
            debuggable true
            minifyEnabled false
        }

        release {
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'

            // Signing config
            signingConfig signingConfigs.release
        }
    }

    signingConfigs {
        release {
            storeFile file("release-keystore.jks")
            storePassword System.getenv("KEYSTORE_PASSWORD")
            keyAlias System.getenv("KEY_ALIAS")
            keyPassword System.getenv("KEY_PASSWORD")
        }
    }
}
```

### 10.2 ProGuard 규칙

```proguard
# proguard-rules.pro

# Keep Firebase
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# Keep Room
-keep class * extends androidx.room.RoomDatabase
-keep @androidx.room.Entity class *
-dontwarn androidx.room.paging.**

# Keep Kotlin
-keep class kotlin.** { *; }
-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**

# Keep Hilt
-keep class dagger.hilt.** { *; }
-keep class javax.inject.** { *; }
-keep class * extends dagger.hilt.android.lifecycle.HiltViewModel

# Keep iText PDF
-keep class com.itextpdf.** { *; }
-dontwarn com.itextpdf.**

# Keep data classes
-keep class com.yourcompany.musicon.domain.model.** { *; }
-keep class com.yourcompany.musicon.data.local.entity.** { *; }
```

### 10.3 GitHub Actions CI/CD

```yaml
# .github/workflows/android.yml
name: Android CI/CD

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main ]

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
    - uses: actions/checkout@v3

    - name: Set up JDK 17
      uses: actions/setup-java@v3
      with:
        java-version: '17'
        distribution: 'temurin'

    - name: Grant execute permission for gradlew
      run: chmod +x gradlew

    - name: Run tests
      run: ./gradlew test

    - name: Run lint
      run: ./gradlew lint

    - name: Build Debug APK
      run: ./gradlew assembleDebug

    - name: Upload Debug APK
      uses: actions/upload-artifact@v3
      with:
        name: debug-apk
        path: app/build/outputs/apk/debug/*.apk

  release:
    needs: build
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'

    steps:
    - uses: actions/checkout@v3

    - name: Set up JDK 17
      uses: actions/setup-java@v3
      with:
        java-version: '17'
        distribution: 'temurin'

    - name: Decode Keystore
      run: |
        echo "${{ secrets.KEYSTORE_BASE64 }}" | base64 -d > release-keystore.jks

    - name: Build Release APK
      env:
        KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
        KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
        KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
      run: ./gradlew assembleRelease

    - name: Upload Release APK
      uses: actions/upload-artifact@v3
      with:
        name: release-apk
        path: app/build/outputs/apk/release/*.apk

    - name: Create Release
      uses: softprops/action-gh-release@v1
      if: startsWith(github.ref, 'refs/tags/')
      with:
        files: app/build/outputs/apk/release/*.apk
      env:
        GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

### 10.4 Play Store 배포 체크리스트

```markdown
# Play Store 배포 체크리스트

## 필수 항목
- [ ] 앱 아이콘 (512x512 PNG)
- [ ] Feature Graphic (1024x500 PNG)
- [ ] 스크린샷 (최소 2장, 권장 8장)
  - [ ] 5.5" 디스플레이 (1080x1920)
  - [ ] 7" 태블릿 (1200x1920)
  - [ ] 10" 태블릿 (1600x2560)
- [ ] 짧은 설명 (80자 이내)
- [ ] 전체 설명 (4000자 이내)
- [ ] 앱 카테고리: 음악 및 오디오
- [ ] 콘텐츠 등급
- [ ] 개인정보처리방침 URL
- [ ] 이메일 주소: bear3745@icloud.com

## 기술 요구사항
- [ ] 서명된 APK 또는 AAB (Android App Bundle 권장)
- [ ] 최소 SDK: API 26 (Android 8.0)
- [ ] 타겟 SDK: API 34 (Android 14)
- [ ] ProGuard 난독화 적용
- [ ] 64비트 지원

## 테스트
- [ ] Internal Testing (Alpha)
- [ ] Closed Testing (Beta)
- [ ] Open Testing
- [ ] Production Release

## Firebase 설정
- [ ] Firebase 프로젝트 생성
- [ ] google-services.json 추가
- [ ] Firestore 규칙 설정
- [ ] Storage 규칙 설정
- [ ] Authentication 활성화

## 권한 설명
- [ ] 카메라: 악보 촬영
- [ ] 갤러리: 악보 이미지 선택
- [ ] 저장소: PDF 저장 및 공유
- [ ] 인터넷: 클라우드 동기화
```

---

## 11. 요약 및 다음 단계

### 11.1 구현 완료 항목

✅ **데이터 레이어**
- Room Database (5개 Entity, 3개 DAO)
- Firebase 동기화 (Firestore + Storage)
- Repository Pattern 구현
- WorkManager 백그라운드 동기화

✅ **UI 레이어**
- Material Design 3 디자인 시스템
- Jetpack Compose 전체 화면 구현
- Bottom Navigation
- 공통 컴포넌트 (Badge, SectionChip, Cards)

✅ **기능**
- 곡 관리 (CRUD, 검색, 구조 편집)
- 콘티 관리 (CRUD, PDF 생성/공유)
- 설정 (커스텀 섹션, 동기화 상태, 연락처)
- 악보 뷰어 (확대/축소, 페이지 네비게이션)
- 이미지 처리 (갤러리/카메라, 압축)

✅ **테스팅**
- Unit Tests (UseCase, Repository)
- UI Tests (Compose)
- Integration Tests (Database)

✅ **배포**
- ProGuard 설정
- CI/CD (GitHub Actions)
- Play Store 배포 가이드

### 11.2 권장 개발 순서

**Phase 1: MVP (2-3주)**
1. Room Database + Basic CRUD
2. Song List/Detail Screens
3. Setlist List/Detail Screens
4. Local-only functionality

**Phase 2: Cloud Sync (1-2주)**
5. Firebase 설정
6. FirebaseService 구현
7. SyncRepository + WorkManager
8. 동기화 UI 피드백

**Phase 3: Advanced Features (1-2주)**
9. PDF 생성 및 공유
10. 이미지 처리 (갤러리/카메라)
11. 악보 뷰어
12. 커스텀 섹션 관리

**Phase 4: Polish (1주)**
13. 테스트 작성
14. ProGuard 최적화
15. 성능 튜닝
16. 배포 준비

### 11.3 참고 자료

- [Jetpack Compose 공식 문서](https://developer.android.com/jetpack/compose)
- [Room Database 가이드](https://developer.android.com/training/data-storage/room)
- [Firebase Android 가이드](https://firebase.google.com/docs/android/setup)
- [Material Design 3](https://m3.material.io/)
- [iText7 문서](https://itextpdf.com/en/resources/api-documentation)

---

## 완료! 🎉

iOS Musicon v1.2의 모든 기능을 Android로 완벽히 이식할 수 있는 완전한 구현 가이드가 완성되었습니다.

**문서 구성:**
- Part 1: 프로젝트 개요, 아키텍처, 데이터 레이어, 곡 관리 UI
- Part 2: 설정 화면, PDF 생성, 이미지 처리, 악보 뷰어
- Part 3: Firebase 동기화, 테스팅, 배포

이 가이드를 따라 구현하면 iOS 앱과 동일한 기능을 제공하는 고품질 Android 앱을 개발할 수 있습니다.
