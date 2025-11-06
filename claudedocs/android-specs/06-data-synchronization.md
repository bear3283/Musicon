# Musicon - Android 개발 가이드: 데이터 동기화

## ☁️ 클라우드 동기화 전략

### iOS 구현 (CloudKit)

#### MusiconApp.swift
```swift
let modelConfiguration = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    allowsSave: true,
    cloudKitDatabase: .automatic  // iCloud 자동 동기화
)
```

#### 특징
- ✅ SwiftData + CloudKit 네이티브 통합
- ✅ 자동 충돌 해결
- ✅ 백그라운드 동기화
- ✅ 무료 5GB 저장공간 (iCloud)

---

## Android 구현 옵션

### 옵션 1: Firebase Firestore + Cloud Storage (권장)

#### 장점
- ✅ 무료 1GB 저장공간
- ✅ 실시간 동기화
- ✅ 자동 오프라인 캐싱
- ✅ 강력한 보안 규칙
- ✅ Google 계정 통합

#### build.gradle
```gradle
dependencies {
    // Firebase
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
    implementation 'com.google.firebase:firebase-firestore-ktx'
    implementation 'com.google.firebase:firebase-storage-ktx'
    implementation 'com.google.firebase:firebase-auth-ktx'

    // Coroutines
    implementation 'org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.7.3'
}
```

#### 데이터 구조
```
Firestore:
  users/{userId}/
    songs/{songId}
      - id, title, key, tempo, etc.
      - sections (subcollection)
    setlists/{setlistId}
      - id, title, performanceDate, etc.
      - items (subcollection)
    customSectionTypes/{typeId}
      - id, name, colorHex, order

Cloud Storage:
  users/{userId}/
    sheet-music/
      songs/{songId}/{imageId}.jpg
      setlist-items/{itemId}/{imageId}.jpg
```

#### 동기화 리포지토리
```kotlin
class SyncRepository @Inject constructor(
    private val firestore: FirebaseFirestore,
    private val storage: FirebaseStorage,
    private val auth: FirebaseAuth,
    private val localDatabase: MusiconDatabase
) {
    private val userId: String?
        get() = auth.currentUser?.uid

    // 곡 동기화
    suspend fun syncSongs() = withContext(Dispatchers.IO) {
        userId?.let { uid ->
            try {
                // Firestore에서 가져오기
                val snapshot = firestore
                    .collection("users/$uid/songs")
                    .get()
                    .await()

                val remoteSongs = snapshot.documents.map { doc ->
                    doc.toObject(SongDto::class.java)!!
                }

                // 로컬 데이터 가져오기
                val localSongs = localDatabase.songDao().getAllSync()

                // 병합 로직
                mergeSongs(localSongs, remoteSongs)

            } catch (e: Exception) {
                Log.e("SyncRepository", "Song sync failed", e)
            }
        }
    }

    private suspend fun mergeSongs(
        local: List<SongEntity>,
        remote: List<SongDto>
    ) {
        val localMap = local.associateBy { it.id }
        val remoteMap = remote.associateBy { it.id }

        // 원격 → 로컬 업데이트
        remote.forEach { remoteSong ->
            val localSong = localMap[remoteSong.id]

            if (localSong == null) {
                // 새 곡 추가
                localDatabase.songDao().insert(remoteSong.toEntity())
            } else if (remoteSong.updatedAt > localSong.updatedAt) {
                // 원격이 더 최신
                localDatabase.songDao().update(remoteSong.toEntity())
            }
        }

        // 로컬 → 원격 업로드
        local.forEach { localSong ->
            val remoteSong = remoteMap[localSong.id]

            if (remoteSong == null) {
                // 원격에 없음
                uploadSong(localSong)
            } else if (localSong.updatedAt > remoteSong.updatedAt) {
                // 로컬이 더 최신
                uploadSong(localSong)
            }
        }
    }

    private suspend fun uploadSong(song: SongEntity) {
        userId?.let { uid ->
            val songDto = SongDto.fromEntity(song)
            firestore
                .collection("users/$uid/songs")
                .document(song.id)
                .set(songDto)
                .await()
        }
    }

    // 악보 이미지 업로드
    suspend fun uploadSheetMusicImage(
        songId: String,
        imageUri: Uri
    ): String? {
        return userId?.let { uid ->
            try {
                val imageId = UUID.randomUUID().toString()
                val ref = storage.reference
                    .child("users/$uid/sheet-music/songs/$songId/$imageId.jpg")

                val uploadTask = ref.putFile(imageUri).await()
                val downloadUrl = ref.downloadUrl.await()

                downloadUrl.toString()
            } catch (e: Exception) {
                Log.e("SyncRepository", "Image upload failed", e)
                null
            }
        }
    }

    // 이미지 다운로드
    suspend fun downloadSheetMusicImage(
        imageUrl: String,
        context: Context
    ): Uri? {
        return try {
            val ref = storage.getReferenceFromUrl(imageUrl)
            val localFile = File(context.cacheDir, "${UUID.randomUUID()}.jpg")

            ref.getFile(localFile).await()
            Uri.fromFile(localFile)
        } catch (e: Exception) {
            Log.e("SyncRepository", "Image download failed", e)
            null
        }
    }

    // 백그라운드 동기화 (WorkManager)
    fun schedulePeriodicSync() {
        val syncRequest = PeriodicWorkRequestBuilder<SyncWorker>(
            repeatInterval = 1,
            repeatIntervalTimeUnit = TimeUnit.HOURS
        )
            .setConstraints(
                Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build()
            )
            .build()

        WorkManager.getInstance(context)
            .enqueueUniquePeriodicWork(
                "song_sync",
                ExistingPeriodicWorkPolicy.KEEP,
                syncRequest
            )
    }
}
```

#### Firestore 데이터 모델
```kotlin
data class SongDto(
    val id: String = "",
    val title: String = "",
    val createdAt: Long = 0,
    val updatedAt: Long = 0,
    val tempo: Int? = null,
    val key: String? = null,
    val timeSignature: String? = null,
    val notes: String? = null,
    val sheetMusicUrls: List<String> = emptyList()
) {
    fun toEntity(): SongEntity {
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

    companion object {
        fun fromEntity(entity: SongEntity): SongDto {
            return SongDto(
                id = entity.id,
                title = entity.title,
                createdAt = entity.createdAt,
                updatedAt = entity.updatedAt,
                tempo = entity.tempo,
                key = entity.key,
                timeSignature = entity.timeSignature,
                notes = entity.notes
            )
        }
    }
}
```

#### SyncWorker (백그라운드 동기화)
```kotlin
class SyncWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    override suspend fun doWork(): Result {
        return try {
            val syncRepository = (applicationContext as MusiconApplication)
                .syncRepository

            // 모든 데이터 동기화
            syncRepository.syncSongs()
            syncRepository.syncSetlists()
            syncRepository.syncCustomSectionTypes()

            Result.success()
        } catch (e: Exception) {
            Log.e("SyncWorker", "Sync failed", e)
            Result.retry()
        }
    }
}
```

#### Firestore 보안 규칙
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // 사용자는 자신의 데이터만 접근 가능
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

#### Cloud Storage 보안 규칙
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{userId}/{allPaths=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

---

### 옵션 2: Google Drive API

#### 장점
- ✅ 무료 15GB 저장공간
- ✅ Google 계정 통합
- ✅ 파일 버전 관리
- ✅ 오프라인 접근

#### 단점
- ❌ 수동 동기화 로직 필요
- ❌ 실시간 동기화 불가
- ❌ 복잡한 충돌 해결

#### build.gradle
```gradle
dependencies {
    implementation 'com.google.android.gms:play-services-auth:20.7.0'
    implementation 'com.google.api-client:google-api-client-android:2.2.0'
    implementation 'com.google.apis:google-api-services-drive:v3-rev20231213-2.0.0'
}
```

#### 기본 구현
```kotlin
class GoogleDriveRepository(
    private val context: Context,
    private val localDatabase: MusiconDatabase
) {
    private lateinit var driveService: Drive

    suspend fun initialize() {
        val account = GoogleSignIn.getLastSignedInAccount(context)
            ?: throw IllegalStateException("Not signed in")

        val credential = GoogleAccountCredential.usingOAuth2(
            context,
            listOf(DriveScopes.DRIVE_APPDATA)
        ).apply {
            selectedAccount = account.account
        }

        driveService = Drive.Builder(
            NetHttpTransport(),
            GsonFactory.getDefaultInstance(),
            credential
        )
            .setApplicationName("Musicon")
            .build()
    }

    suspend fun backupDatabase() = withContext(Dispatchers.IO) {
        // SQLite 데이터베이스를 JSON으로 변환
        val songs = localDatabase.songDao().getAllSync()
        val setlists = localDatabase.setlistDao().getAllSync()

        val backup = BackupData(
            songs = songs,
            setlists = setlists,
            timestamp = System.currentTimeMillis()
        )

        val json = Gson().toJson(backup)

        // Drive에 업로드
        val fileMetadata = File().apply {
            name = "musicon_backup_${System.currentTimeMillis()}.json"
            parents = listOf("appDataFolder")
        }

        val mediaContent = ByteArrayContent(
            "application/json",
            json.toByteArray()
        )

        driveService.files()
            .create(fileMetadata, mediaContent)
            .setFields("id")
            .execute()
    }

    suspend fun restoreFromBackup(fileId: String) = withContext(Dispatchers.IO) {
        val outputStream = ByteArrayOutputStream()
        driveService.files()
            .get(fileId)
            .executeMediaAndDownloadTo(outputStream)

        val json = outputStream.toString()
        val backup = Gson().fromJson(json, BackupData::class.java)

        // 로컬 데이터베이스에 복원
        localDatabase.runInTransaction {
            backup.songs.forEach { localDatabase.songDao().insert(it) }
            backup.setlists.forEach { localDatabase.setlistDao().insert(it) }
        }
    }
}

data class BackupData(
    val songs: List<SongEntity>,
    val setlists: List<SetlistEntity>,
    val timestamp: Long
)
```

---

### 옵션 3: 자체 백엔드 (REST API)

#### 장점
- ✅ 완전한 제어
- ✅ 커스텀 비즈니스 로직
- ✅ 다양한 클라이언트 지원 (iOS, Android, Web)

#### 단점
- ❌ 서버 관리 필요
- ❌ 비용 발생
- ❌ 개발 시간 증가

#### 기술 스택 예시
- **백엔드**: Spring Boot / Node.js (Express) / Django
- **데이터베이스**: PostgreSQL / MongoDB
- **파일 저장소**: AWS S3 / Google Cloud Storage
- **인증**: JWT / OAuth2

#### API 엔드포인트 설계
```
POST   /api/auth/login
POST   /api/auth/register

GET    /api/songs
POST   /api/songs
GET    /api/songs/:id
PUT    /api/songs/:id
DELETE /api/songs/:id
POST   /api/songs/:id/sheet-music
DELETE /api/songs/:id/sheet-music/:imageId

GET    /api/setlists
POST   /api/setlists
GET    /api/setlists/:id
PUT    /api/setlists/:id
DELETE /api/setlists/:id
POST   /api/setlists/:id/items
DELETE /api/setlists/:id/items/:itemId

GET    /api/sync/changes?since={timestamp}
POST   /api/sync/upload
```

#### Retrofit 구현
```kotlin
interface MusiconApi {

    @GET("songs")
    suspend fun getSongs(): List<SongDto>

    @POST("songs")
    suspend fun createSong(@Body song: SongDto): SongDto

    @PUT("songs/{id}")
    suspend fun updateSong(
        @Path("id") id: String,
        @Body song: SongDto
    ): SongDto

    @DELETE("songs/{id}")
    suspend fun deleteSong(@Path("id") id: String)

    @Multipart
    @POST("songs/{id}/sheet-music")
    suspend fun uploadSheetMusic(
        @Path("id") songId: String,
        @Part image: MultipartBody.Part
    ): SheetMusicResponse

    @GET("sync/changes")
    suspend fun getSyncChanges(
        @Query("since") timestamp: Long
    ): SyncChangesResponse
}

data class SyncChangesResponse(
    val songs: List<SongDto>,
    val setlists: List<SetlistDto>,
    val deletedSongIds: List<String>,
    val deletedSetlistIds: List<String>
)
```

---

## 📱 동기화 UX 권장사항

### 1. 자동 동기화 (백그라운드)
```kotlin
@Composable
fun MusiconApp() {
    val syncRepository = hiltViewModel<SyncViewModel>()

    // 앱 시작 시 자동 동기화
    LaunchedEffect(Unit) {
        syncRepository.syncAll()
    }

    // 주기적 동기화 스케줄
    LaunchedEffect(Unit) {
        syncRepository.schedulePeriodicSync()
    }
}
```

### 2. 수동 동기화 (Pull to Refresh)
```kotlin
@Composable
fun SongListScreen(
    viewModel: SongViewModel = hiltViewModel()
) {
    val songs by viewModel.songs.collectAsState()
    val isRefreshing by viewModel.isRefreshing.collectAsState()

    val pullRefreshState = rememberPullRefreshState(
        refreshing = isRefreshing,
        onRefresh = { viewModel.syncSongs() }
    )

    Box(modifier = Modifier.pullRefresh(pullRefreshState)) {
        LazyColumn {
            items(songs) { song ->
                SongListItem(song = song)
            }
        }

        PullRefreshIndicator(
            refreshing = isRefreshing,
            state = pullRefreshState,
            modifier = Modifier.align(Alignment.TopCenter)
        )
    }
}
```

### 3. 동기화 상태 표시
```kotlin
@Composable
fun SyncStatusIndicator(
    viewModel: SyncViewModel = hiltViewModel()
) {
    val syncState by viewModel.syncState.collectAsState()

    when (syncState) {
        is SyncState.Syncing -> {
            Row(
                modifier = Modifier.padding(Spacing.sm),
                horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
            ) {
                CircularProgressIndicator(
                    modifier = Modifier.size(16.dp),
                    strokeWidth = 2.dp
                )
                Text(
                    text = "동기화 중...",
                    style = MaterialTheme.typography.labelSmall
                )
            }
        }
        is SyncState.Success -> {
            Row(
                modifier = Modifier.padding(Spacing.sm),
                horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
            ) {
                Icon(
                    imageVector = Icons.Default.CloudDone,
                    contentDescription = null,
                    tint = Color.Green,
                    modifier = Modifier.size(16.dp)
                )
                Text(
                    text = "동기화 완료",
                    style = MaterialTheme.typography.labelSmall
                )
            }
        }
        is SyncState.Error -> {
            Row(
                modifier = Modifier.padding(Spacing.sm),
                horizontalArrangement = Arrangement.spacedBy(Spacing.xs)
            ) {
                Icon(
                    imageVector = Icons.Default.CloudOff,
                    contentDescription = null,
                    tint = Color.Red,
                    modifier = Modifier.size(16.dp)
                )
                Text(
                    text = "동기화 실패",
                    style = MaterialTheme.typography.labelSmall,
                    color = Color.Red
                )
            }
        }
        else -> {}
    }
}

sealed class SyncState {
    object Idle : SyncState()
    object Syncing : SyncState()
    object Success : SyncState()
    data class Error(val message: String) : SyncState()
}
```

### 4. 충돌 해결 UI
```kotlin
@Composable
fun ConflictResolutionDialog(
    localSong: Song,
    remoteSong: Song,
    onResolve: (Song) -> Unit,
    onDismiss: () -> Unit
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("동기화 충돌") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(Spacing.md)) {
                Text("같은 곡이 서로 다른 기기에서 수정되었습니다. 어떤 버전을 유지하시겠습니까?")

                // 로컬 버전
                Card(onClick = { onResolve(localSong) }) {
                    Column(modifier = Modifier.padding(Spacing.md)) {
                        Text("이 기기 버전", fontWeight = FontWeight.Bold)
                        Text("수정: ${formatDate(localSong.updatedAt)}")
                    }
                }

                // 원격 버전
                Card(onClick = { onResolve(remoteSong) }) {
                    Column(modifier = Modifier.padding(Spacing.md)) {
                        Text("클라우드 버전", fontWeight = FontWeight.Bold)
                        Text("수정: ${formatDate(remoteSong.updatedAt)}")
                    }
                }
            }
        },
        confirmButton = {},
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("취소")
            }
        }
    )
}
```

---

## 🔐 인증 및 보안

### Firebase Authentication
```kotlin
class AuthRepository @Inject constructor(
    private val auth: FirebaseAuth
) {
    val currentUser: FirebaseUser?
        get() = auth.currentUser

    suspend fun signInWithGoogle(idToken: String): AuthResult {
        val credential = GoogleAuthProvider.getCredential(idToken, null)
        return auth.signInWithCredential(credential).await()
    }

    suspend fun signOut() {
        auth.signOut()
    }
}

@Composable
fun AuthScreen(
    onSignedIn: () -> Unit
) {
    val context = LocalContext.current
    val authRepository: AuthRepository = hiltViewModel()

    val launcher = rememberLauncherForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { result ->
        val task = GoogleSignIn.getSignedInAccountFromIntent(result.data)
        try {
            val account = task.getResult(ApiException::class.java)
            account.idToken?.let { token ->
                authRepository.signInWithGoogle(token)
                onSignedIn()
            }
        } catch (e: ApiException) {
            Toast.makeText(context, "로그인 실패", Toast.LENGTH_SHORT).show()
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(Spacing.xl),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Icon(
            imageVector = Icons.Default.MusicNote,
            contentDescription = null,
            modifier = Modifier.size(80.dp),
            tint = AccentGold
        )

        Spacer(modifier = Modifier.height(Spacing.xxl))

        Text(
            text = "Musicon",
            style = MaterialTheme.typography.displayLarge
        )

        Text(
            text = "음악가를 위한 곡 관리 앱",
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.padding(top = Spacing.sm)
        )

        Spacer(modifier = Modifier.height(Spacing.xxl))

        Button(
            onClick = {
                val gso = GoogleSignInOptions.Builder(GoogleSignInOptions.DEFAULT_SIGN_IN)
                    .requestIdToken(context.getString(R.string.default_web_client_id))
                    .requestEmail()
                    .build()

                val googleSignInClient = GoogleSignIn.getClient(context, gso)
                launcher.launch(googleSignInClient.signInIntent)
            },
            modifier = Modifier.fillMaxWidth()
        ) {
            Icon(
                painter = painterResource(R.drawable.ic_google),
                contentDescription = null,
                modifier = Modifier.size(20.dp)
            )
            Spacer(modifier = Modifier.width(Spacing.sm))
            Text("Google로 시작하기")
        }
    }
}
```

---

**작성일**: 2025-10-31
**버전**: v1.2 기준
