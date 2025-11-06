# Musicon - Android 개발 가이드: 고급 기능

## 📄 PDF 생성 및 공유

### 기능 요구사항
- ✅ 콘티의 모든 곡 악보를 하나의 PDF로 결합
- ✅ 각 곡마다 표지 페이지 생성 (제목, 키, 템포, 박자, 구조)
- ✅ 악보 이미지를 페이지에 맞게 배치
- ✅ 공유 시트를 통한 다양한 앱으로 공유

### iOS 구현 참고

#### PDF 생성 로직
```swift
func generatePDF(setlist: Setlist) -> URL? {
    let pdfMetaData = [
        kCGPDFContextCreator: "Musicon",
        kCGPDFContextAuthor: "Musicon App",
        kCGPDFContextTitle: setlist.title
    ]

    let format = UIGraphicsPDFRendererFormat()
    format.documentInfo = pdfMetaData as [String: Any]

    let pageWidth = 8.5 * 72.0  // A4
    let pageHeight = 11 * 72.0
    let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)

    let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

    let data = renderer.pdfData { context in
        for item in sortedItems {
            // 표지 페이지
            context.beginPage()
            drawCoverPage(item: item, in: pageRect)

            // 악보 이미지 페이지
            for imageData in item.sheetMusicImages {
                context.beginPage()
                if let image = UIImage(data: imageData) {
                    drawSheetMusicImage(image, in: pageRect)
                }
            }
        }
    }

    // 임시 디렉토리에 저장
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("\\(setlist.title).pdf")
    try? data.write(to: url)
    return url
}
```

### Android 구현

#### build.gradle 의존성
```gradle
dependencies {
    // iText7 for PDF generation
    implementation 'com.itextpdf:kernel:7.2.5'
    implementation 'com.itextpdf:layout:7.2.5'
    implementation 'com.itextpdf:io:7.2.5'
}
```

#### PDF 생성 유틸리티
```kotlin
object PdfGenerator {

    fun generateSetlistPdf(
        context: Context,
        setlist: Setlist
    ): File {
        val pdfFile = File(
            context.cacheDir,
            "${setlist.title}.pdf"
        )

        val pdfWriter = PdfWriter(pdfFile)
        val pdfDocument = PdfDocument(pdfWriter)
        val document = Document(pdfDocument, PageSize.A4)

        // 메타데이터
        pdfDocument.documentInfo.apply {
            setTitle(setlist.title)
            setAuthor("Musicon App")
            setCreator("Musicon")
        }

        // 각 곡별로 처리
        setlist.items.sortedBy { it.order }.forEach { item ->
            // 표지 페이지 추가
            addCoverPage(document, item)

            // 악보 이미지 추가
            item.sheetMusicImages.forEach { imageData ->
                addSheetMusicPage(document, context, imageData)
            }
        }

        document.close()
        return pdfFile
    }

    private fun addCoverPage(
        document: Document,
        item: SetlistItem
    ) {
        document.add(AreaBreak(AreaBreakType.NEXT_PAGE))

        // 곡 제목
        val title = Paragraph(item.title)
            .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
            .setFontSize(32f)
            .setTextAlignment(TextAlignment.CENTER)
            .setMarginTop(100f)
        document.add(title)

        // 곡 정보 (키, 템포, 박자)
        val infoTable = Table(3).apply {
            setWidth(UnitValue.createPercentValue(80f))
            setHorizontalAlignment(HorizontalAlignment.CENTER)
            setMarginTop(40f)
        }

        item.key?.let {
            infoTable.addCell(createInfoCell("키", it))
        }
        item.tempo?.let {
            infoTable.addCell(createInfoCell("템포", "$it BPM"))
        }
        item.timeSignature?.let {
            infoTable.addCell(createInfoCell("박자", it))
        }

        document.add(infoTable)

        // 곡 구조
        if (item.sections.isNotEmpty()) {
            val structureTitle = Paragraph("곡 구조")
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
                .setFontSize(18f)
                .setMarginTop(40f)
            document.add(structureTitle)

            val structureText = item.sections
                .sortedBy { it.order }
                .joinToString(" → ") { it.displayLabel }

            val structure = Paragraph(structureText)
                .setFontSize(14f)
                .setMarginTop(10f)
            document.add(structure)
        }

        // 메모
        item.notes?.takeIf { it.isNotBlank() }?.let { notes ->
            val notesTitle = Paragraph("메모")
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
                .setFontSize(18f)
                .setMarginTop(40f)
            document.add(notesTitle)

            val notesText = Paragraph(notes)
                .setFontSize(12f)
                .setMarginTop(10f)
            document.add(notesText)
        }
    }

    private fun createInfoCell(label: String, value: String): Cell {
        val cell = Cell()
        cell.add(
            Paragraph(label)
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
                .setFontSize(12f)
        )
        cell.add(
            Paragraph(value)
                .setFontSize(16f)
        )
        cell.setTextAlignment(TextAlignment.CENTER)
        cell.setPadding(10f)
        return cell
    }

    private fun addSheetMusicPage(
        document: Document,
        context: Context,
        imageData: SheetMusicImage
    ) {
        document.add(AreaBreak(AreaBreakType.NEXT_PAGE))

        try {
            val uri = Uri.parse(imageData.uri)
            val inputStream = context.contentResolver.openInputStream(uri)
            val bitmap = BitmapFactory.decodeStream(inputStream)
            inputStream?.close()

            val baos = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.JPEG, 90, baos)
            val imageBytes = baos.toByteArray()

            val imageData = ImageDataFactory.create(imageBytes)
            val image = Image(imageData)

            // 페이지 크기에 맞게 조정
            val pageWidth = document.pdfDocument.defaultPageSize.width - 72
            val pageHeight = document.pdfDocument.defaultPageSize.height - 72

            image.setAutoScale(true)
            image.scaleToFit(pageWidth, pageHeight)
            image.setHorizontalAlignment(HorizontalAlignment.CENTER)

            document.add(image)
        } catch (e: Exception) {
            // 이미지 로드 실패 처리
            val errorText = Paragraph("악보 이미지를 불러올 수 없습니다")
                .setFontColor(ColorConstants.RED)
                .setTextAlignment(TextAlignment.CENTER)
            document.add(errorText)
        }
    }
}
```

#### PDF 공유 기능
```kotlin
@Composable
fun PdfShareBottomSheet(
    setlist: Setlist,
    onDismiss: () -> Unit,
    onShare: (Uri) -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var isGenerating by remember { mutableStateOf(false) }

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(Spacing.xl),
            verticalArrangement = Arrangement.spacedBy(Spacing.lg)
        ) {
            Text(
                text = "PDF 공유",
                style = MaterialTheme.typography.titleLarge
            )

            if (isGenerating) {
                CircularProgressIndicator(
                    modifier = Modifier.align(Alignment.CenterHorizontally)
                )
                Text(
                    text = "PDF 생성 중...",
                    modifier = Modifier.align(Alignment.CenterHorizontally)
                )
            } else {
                Button(
                    onClick = {
                        isGenerating = true
                        scope.launch(Dispatchers.IO) {
                            try {
                                val pdfFile = PdfGenerator.generateSetlistPdf(
                                    context,
                                    setlist
                                )

                                val pdfUri = FileProvider.getUriForFile(
                                    context,
                                    "${context.packageName}.fileprovider",
                                    pdfFile
                                )

                                withContext(Dispatchers.Main) {
                                    onShare(pdfUri)
                                    onDismiss()
                                }
                            } catch (e: Exception) {
                                withContext(Dispatchers.Main) {
                                    Toast.makeText(
                                        context,
                                        "PDF 생성 실패: ${e.message}",
                                        Toast.LENGTH_SHORT
                                    ).show()
                                    isGenerating = false
                                }
                            }
                        }
                    },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Icon(
                        imageVector = Icons.Default.Share,
                        contentDescription = null,
                        modifier = Modifier.size(20.dp)
                    )
                    Spacer(modifier = Modifier.width(Spacing.sm))
                    Text("PDF 생성 및 공유")
                }
            }
        }
    }
}

// 공유 Intent
fun sharePdf(context: Context, pdfUri: Uri) {
    val shareIntent = Intent(Intent.ACTION_SEND).apply {
        type = "application/pdf"
        putExtra(Intent.EXTRA_STREAM, pdfUri)
        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }

    context.startActivity(
        Intent.createChooser(shareIntent, "PDF 공유")
    )
}
```

#### AndroidManifest.xml (FileProvider 설정)
```xml
<application>
    <provider
        android:name="androidx.core.content.FileProvider"
        android:authorities="${applicationId}.fileprovider"
        android:exported="false"
        android:grantUriPermissions="true">
        <meta-data
            android:name="android.support.FILE_PROVIDER_PATHS"
            android:resource="@xml/file_paths" />
    </provider>
</application>
```

#### res/xml/file_paths.xml
```xml
<?xml version="1.0" encoding="utf-8"?>
<paths>
    <cache-path name="pdf_cache" path="." />
</paths>
```

---

## 🌍 다국어 지원 (Localization)

### 기능 요구사항
- ✅ 한국어 / 영어 지원
- ✅ 타입 세이프한 지역화 시스템
- ✅ 시스템 언어 자동 감지

### iOS 구현 참고

#### LocalizedString.swift
```swift
enum LocalizedString: String {
    case tabSongs = "tab.songs"
    case tabSetlists = "tab.setlists"
    case tabSettings = "tab.settings"

    case songsTitle = "songs.title"
    case songsEmpty = "songs.empty"
    case songsSearch = "songs.search"

    case sectionVerse = "section.verse"
    case sectionChorus = "section.chorus"
    // ...

    var localized: String {
        NSLocalizedString(self.rawValue, comment: "")
    }
}
```

#### Localizable.strings (en)
```
"tab.songs" = "Songs";
"tab.setlists" = "Setlists";
"tab.settings" = "Settings";

"songs.title" = "Songs";
"songs.empty" = "No songs";
"songs.search" = "Search songs";

"section.verse" = "Verse";
"section.chorus" = "Chorus";
```

#### Localizable.strings (ko)
```
"tab.songs" = "곡 목록";
"tab.setlists" = "콘티";
"tab.settings" = "설정";

"songs.title" = "곡 목록";
"songs.empty" = "등록된 곡이 없습니다";
"songs.search" = "곡 검색";

"section.verse" = "절";
"section.chorus" = "후렴";
```

### Android 구현

#### strings.xml 구조
```
res/
  values/
    strings.xml (기본 영어)
  values-ko/
    strings.xml (한국어)
```

#### res/values/strings.xml (English)
```xml
<resources>
    <string name="app_name">Musicon</string>

    <!-- Tabs -->
    <string name="tab_songs">Songs</string>
    <string name="tab_setlists">Setlists</string>
    <string name="tab_settings">Settings</string>

    <!-- Songs -->
    <string name="songs_title">Songs</string>
    <string name="songs_empty">No songs</string>
    <string name="songs_empty_description">Add a new song to get started</string>
    <string name="songs_search">Search songs</string>

    <!-- Setlists -->
    <string name="setlists_title">Setlists</string>
    <string name="setlists_empty">No setlists</string>
    <string name="setlists_empty_description">Create a new setlist for your performance</string>
    <string name="setlists_search">Search setlists</string>

    <!-- Section Types -->
    <string name="section_verse">Verse</string>
    <string name="section_chorus">Chorus</string>
    <string name="section_pre_chorus">Pre-Chorus</string>
    <string name="section_bridge">Bridge</string>
    <string name="section_intro">Intro</string>
    <string name="section_outro">Outro</string>
    <string name="section_instrumental">Instrumental</string>
    <string name="section_custom">Custom</string>

    <!-- Actions -->
    <string name="action_add">Add</string>
    <string name="action_edit">Edit</string>
    <string name="action_delete">Delete</string>
    <string name="action_save">Save</string>
    <string name="action_cancel">Cancel</string>
    <string name="action_done">Done</string>
    <string name="action_share">Share</string>

    <!-- Song Info -->
    <string name="song_key">Key</string>
    <string name="song_tempo">Tempo (BPM)</string>
    <string name="song_time_signature">Time Signature</string>
    <string name="song_notes">Notes</string>
    <string name="song_structure">Song Structure</string>
    <string name="song_sheet_music">Sheet Music</string>

    <!-- Validation -->
    <string name="validation_empty_title">Please enter a title</string>
    <string name="validation_invalid_tempo">Tempo must be between 1 and 300</string>
    <string name="validation_image_limit">Maximum 10 images allowed</string>
</resources>
```

#### res/values-ko/strings.xml (Korean)
```xml
<resources>
    <string name="app_name">Musicon</string>

    <!-- Tabs -->
    <string name="tab_songs">곡 목록</string>
    <string name="tab_setlists">콘티</string>
    <string name="tab_settings">설정</string>

    <!-- Songs -->
    <string name="songs_title">곡 목록</string>
    <string name="songs_empty">등록된 곡이 없습니다</string>
    <string name="songs_empty_description">새 곡을 추가하여 시작하세요</string>
    <string name="songs_search">곡 검색</string>

    <!-- Setlists -->
    <string name="setlists_title">콘티</string>
    <string name="setlists_empty">등록된 콘티가 없습니다</string>
    <string name="setlists_empty_description">새 콘티를 추가하여 공연을 준비하세요</string>
    <string name="setlists_search">콘티 검색</string>

    <!-- Section Types -->
    <string name="section_verse">절</string>
    <string name="section_chorus">후렴</string>
    <string name="section_pre_chorus">프리 코러스</string>
    <string name="section_bridge">브릿지</string>
    <string name="section_intro">인트로</string>
    <string name="section_outro">아웃트로</string>
    <string name="section_instrumental">간주</string>
    <string name="section_custom">커스텀</string>

    <!-- Actions -->
    <string name="action_add">추가</string>
    <string name="action_edit">편집</string>
    <string name="action_delete">삭제</string>
    <string name="action_save">저장</string>
    <string name="action_cancel">취소</string>
    <string name="action_done">완료</string>
    <string name="action_share">공유</string>

    <!-- Song Info -->
    <string name="song_key">키</string>
    <string name="song_tempo">템포 (BPM)</string>
    <string name="song_time_signature">박자</string>
    <string name="song_notes">메모</string>
    <string name="song_structure">곡 구조</string>
    <string name="song_sheet_music">악보</string>

    <!-- Validation -->
    <string name="validation_empty_title">곡 제목을 입력해주세요</string>
    <string name="validation_invalid_tempo">템포는 1-300 사이여야 합니다</string>
    <string name="validation_image_limit">악보 이미지는 최대 10장까지 추가할 수 있습니다</string>
</resources>
```

#### 타입 세이프한 접근 (Kotlin)
```kotlin
// String Extension으로 타입 세이프하게 사용
object Strings {
    // Tabs
    val tabSongs: Int = R.string.tab_songs
    val tabSetlists: Int = R.string.tab_setlists
    val tabSettings: Int = R.string.tab_settings

    // Songs
    val songsTitle: Int = R.string.songs_title
    val songsEmpty: Int = R.string.songs_empty
    val songsSearch: Int = R.string.songs_search

    // Section Types
    val sectionVerse: Int = R.string.section_verse
    val sectionChorus: Int = R.string.section_chorus
    // ...
}

// Compose에서 사용
@Composable
fun SongListScreen() {
    Text(text = stringResource(Strings.songsTitle))
}

// 일반 코드에서 사용
fun showToast(context: Context) {
    Toast.makeText(
        context,
        context.getString(Strings.songsEmpty),
        Toast.LENGTH_SHORT
    ).show()
}
```

#### SectionType 지역화
```kotlin
enum class SectionType(val rawValue: String) {
    VERSE("V"),
    CHORUS("C"),
    PRE_CHORUS("P"),
    BRIDGE("B"),
    INTRO("I"),
    OUTRO("O"),
    INSTRUMENTAL("Inst"),
    CUSTOM("Custom");

    @StringRes
    fun getLocalizedNameRes(): Int {
        return when (this) {
            VERSE -> R.string.section_verse
            CHORUS -> R.string.section_chorus
            PRE_CHORUS -> R.string.section_pre_chorus
            BRIDGE -> R.string.section_bridge
            INTRO -> R.string.section_intro
            OUTRO -> R.string.section_outro
            INSTRUMENTAL -> R.string.section_instrumental
            CUSTOM -> R.string.section_custom
        }
    }

    fun getLocalizedName(context: Context): String {
        return context.getString(getLocalizedNameRes())
    }
}

// Compose에서 사용
@Composable
fun SectionChip(section: SongSection) {
    val localizedName = stringResource(section.type.getLocalizedNameRes())

    Text(text = localizedName)
}
```

---

## 📷 이미지 처리

### 기능 요구사항
- ✅ 갤러리에서 이미지 선택
- ✅ 카메라로 이미지 촬영
- ✅ 이미지 압축 (JPEG 80% 품질)
- ✅ 최대 10장 제한

### iOS 구현 참고
```swift
func addSheetMusicImage(_ image: UIImage) throws {
    guard let data = image.jpegData(compressionQuality: 0.8) else {
        throw ValidationError.imageCompressionFailed
    }

    guard sheetMusicImages.count < 10 else {
        throw ValidationError.imageLimitExceeded
    }

    sheetMusicImages.append(data)
    updatedAt = Date()
}
```

### Android 구현

#### AndroidManifest.xml
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
```

#### 이미지 피커
```kotlin
@Composable
fun ImagePickerSheet(
    onImageSelected: (Uri) -> Unit,
    onDismiss: () -> Unit
) {
    val context = LocalContext.current

    // 갤러리 런처
    val galleryLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.GetContent()
    ) { uri: Uri? ->
        uri?.let { onImageSelected(it) }
        onDismiss()
    }

    // 카메라 런처
    var photoUri by remember { mutableStateOf<Uri?>(null) }
    val cameraLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.TakePicture()
    ) { success ->
        if (success) {
            photoUri?.let { onImageSelected(it) }
        }
        onDismiss()
    }

    // 권한 요청
    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { isGranted ->
        if (isGranted) {
            // 카메라 실행
            photoUri = createImageFile(context)
            cameraLauncher.launch(photoUri)
        } else {
            Toast.makeText(context, "카메라 권한이 필요합니다", Toast.LENGTH_SHORT).show()
        }
    }

    ModalBottomSheet(onDismissRequest = onDismiss) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(Spacing.xl),
            verticalArrangement = Arrangement.spacedBy(Spacing.md)
        ) {
            Text(
                text = "악보 이미지 추가",
                style = MaterialTheme.typography.titleLarge
            )

            // 갤러리 버튼
            Button(
                onClick = { galleryLauncher.launch("image/*") },
                modifier = Modifier.fillMaxWidth()
            ) {
                Icon(Icons.Default.Photo, contentDescription = null)
                Spacer(modifier = Modifier.width(Spacing.sm))
                Text("갤러리에서 선택")
            }

            // 카메라 버튼
            Button(
                onClick = {
                    when (PackageManager.PERMISSION_GRANTED) {
                        ContextCompat.checkSelfPermission(
                            context,
                            Manifest.permission.CAMERA
                        ) -> {
                            photoUri = createImageFile(context)
                            cameraLauncher.launch(photoUri)
                        }
                        else -> {
                            permissionLauncher.launch(Manifest.permission.CAMERA)
                        }
                    }
                },
                modifier = Modifier.fillMaxWidth()
            ) {
                Icon(Icons.Default.CameraAlt, contentDescription = null)
                Spacer(modifier = Modifier.width(Spacing.sm))
                Text("카메라로 촬영")
            }
        }
    }
}

// 임시 이미지 파일 생성
private fun createImageFile(context: Context): Uri {
    val timeStamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
    val imageFileName = "SHEET_MUSIC_$timeStamp.jpg"
    val storageDir = context.getExternalFilesDir(Environment.DIRECTORY_PICTURES)
    val imageFile = File(storageDir, imageFileName)

    return FileProvider.getUriForFile(
        context,
        "${context.packageName}.fileprovider",
        imageFile
    )
}
```

#### 이미지 압축 및 저장
```kotlin
object ImageProcessor {

    fun compressAndSaveImage(
        context: Context,
        sourceUri: Uri,
        maxSizeMB: Float = 1.0f,
        quality: Int = 80
    ): Uri? {
        try {
            val inputStream = context.contentResolver.openInputStream(sourceUri)
            val originalBitmap = BitmapFactory.decodeStream(inputStream)
            inputStream?.close()

            // 크기 조정 (최대 2048px)
            val resizedBitmap = resizeBitmap(originalBitmap, 2048)

            // JPEG 압축
            val baos = ByteArrayOutputStream()
            var currentQuality = quality

            do {
                baos.reset()
                resizedBitmap.compress(Bitmap.CompressFormat.JPEG, currentQuality, baos)
                currentQuality -= 5
            } while (baos.size() > maxSizeMB * 1024 * 1024 && currentQuality > 20)

            // 파일 저장
            val timeStamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = "sheet_music_$timeStamp.jpg"
            val file = File(context.filesDir, fileName)

            FileOutputStream(file).use { fos ->
                fos.write(baos.toByteArray())
            }

            return Uri.fromFile(file)
        } catch (e: Exception) {
            e.printStackTrace()
            return null
        }
    }

    private fun resizeBitmap(bitmap: Bitmap, maxSize: Int): Bitmap {
        val width = bitmap.width
        val height = bitmap.height

        if (width <= maxSize && height <= maxSize) {
            return bitmap
        }

        val ratio = min(maxSize.toFloat() / width, maxSize.toFloat() / height)
        val newWidth = (width * ratio).toInt()
        val newHeight = (height * ratio).toInt()

        return Bitmap.createScaledBitmap(bitmap, newWidth, newHeight, true)
    }
}
```

---

**작성일**: 2025-10-31
**버전**: v1.2 기준
