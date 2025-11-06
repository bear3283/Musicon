# Musicon Android 완전 구현 가이드 - Part 2
**고급 기능 및 유틸리티**

---

## 6.3 설정 화면 (Settings)

### 6.3.1 SettingsScreen.kt

```kotlin
// ui/screens/settings/SettingsScreen.kt
@Composable
fun SettingsScreen(
    viewModel: SettingsViewModel = hiltViewModel()
) {
    val customSectionTypes by viewModel.customSectionTypes.collectAsState()
    val syncStatus by viewModel.syncStatus.collectAsState()

    var showAddSectionDialog by remember { mutableStateOf(false) }
    var editingSectionType by remember { mutableStateOf<CustomSectionType?>(null) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("설정") }
            )
        }
    ) { padding ->
        LazyColumn(
            modifier = Modifier.padding(padding),
            contentPadding = PaddingValues(Spacing.lg)
        ) {
            // Sync Status Section
            item {
                SyncStatusSection(
                    syncStatus = syncStatus,
                    onRefresh = { viewModel.refreshSyncStatus() }
                )
                Spacer(modifier = Modifier.height(Spacing.xl))
            }

            // App Info Section
            item {
                AppInfoSection()
                Spacer(modifier = Modifier.height(Spacing.xl))
            }

            // Contact Section (v1.2 feature)
            item {
                ContactSection()
                Spacer(modifier = Modifier.height(Spacing.xl))
            }

            // Custom Section Types
            item {
                Text(
                    text = "커스텀 섹션 타입",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )
                Spacer(modifier = Modifier.height(Spacing.sm))
                Text(
                    text = "저장된 커스텀 섹션은 곡 구조 편집 시 빠르게 선택할 수 있습니다",
                    style = MaterialTheme.typography.bodySmall,
                    color = Color.Gray
                )
            }

            if (customSectionTypes.isEmpty()) {
                item {
                    EmptyStateView(
                        icon = Icons.Default.MusicNote,
                        title = "저장된 커스텀 섹션이 없습니다",
                        description = "커스텀 섹션을 추가하여\n곡 구조 편집 시 빠르게 사용하세요"
                    )
                }
            } else {
                items(
                    items = customSectionTypes,
                    key = { it.id }
                ) { sectionType ->
                    CustomSectionTypeItem(
                        sectionType = sectionType,
                        onClick = { editingSectionType = sectionType },
                        onDelete = { viewModel.deleteCustomSectionType(it.id) }
                    )
                }
            }

            item {
                Spacer(modifier = Modifier.height(Spacing.md))
                Button(
                    onClick = { showAddSectionDialog = true },
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = AccentGold
                    )
                ) {
                    Icon(
                        imageVector = Icons.Default.Add,
                        contentDescription = null,
                        modifier = Modifier.size(20.dp)
                    )
                    Spacer(modifier = Modifier.width(Spacing.sm))
                    Text("커스텀 섹션 추가")
                }
            }
        }
    }

    if (showAddSectionDialog) {
        AddCustomSectionTypeDialog(
            onDismiss = { showAddSectionDialog = false },
            onAdd = { name, colorHex ->
                viewModel.addCustomSectionType(name, colorHex)
                showAddSectionDialog = false
            }
        )
    }

    editingSectionType?.let { sectionType ->
        EditCustomSectionTypeDialog(
            sectionType = sectionType,
            onDismiss = { editingSectionType = null },
            onUpdate = { updated ->
                viewModel.updateCustomSectionType(updated)
                editingSectionType = null
            },
            onDelete = {
                viewModel.deleteCustomSectionType(sectionType.id)
                editingSectionType = null
            }
        )
    }
}

// ui/screens/settings/components/SyncStatusSection.kt
@Composable
fun SyncStatusSection(
    syncStatus: SyncStatus,
    onRefresh: () -> Unit
) {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(CornerRadius.medium)
    ) {
        Column(modifier = Modifier.padding(Spacing.lg)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "iCloud 동기화",
                    style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold
                )

                Icon(
                    imageVector = when (syncStatus) {
                        is SyncStatus.Synced -> Icons.Default.CheckCircle
                        is SyncStatus.Syncing -> Icons.Default.Sync
                        is SyncStatus.Error -> Icons.Default.Error
                        is SyncStatus.NotAvailable -> Icons.Default.CloudOff
                    },
                    contentDescription = null,
                    tint = when (syncStatus) {
                        is SyncStatus.Synced -> Color.Green
                        is SyncStatus.Syncing -> AccentGold
                        is SyncStatus.Error -> Color.Red
                        is SyncStatus.NotAvailable -> Color.Gray
                    }
                )
            }

            Spacer(modifier = Modifier.height(Spacing.md))

            Text(
                text = when (syncStatus) {
                    is SyncStatus.Synced -> "동기화 완료"
                    is SyncStatus.Syncing -> "동기화 중..."
                    is SyncStatus.Error -> syncStatus.message
                    is SyncStatus.NotAvailable -> "동기화 사용 불가"
                },
                style = MaterialTheme.typography.bodyMedium,
                color = when (syncStatus) {
                    is SyncStatus.Error -> Color.Red
                    else -> Color.Gray
                }
            )

            Spacer(modifier = Modifier.height(Spacing.sm))

            Text(
                text = when (syncStatus) {
                    is SyncStatus.Synced -> "iCloud 동기화가 활성화되어 있습니다. 데이터가 자동으로 기기 간 동기화됩니다."
                    is SyncStatus.NotAvailable -> "Firebase에 로그인되어 있지 않습니다. 설정에서 로그인해주세요."
                    else -> "동기화 상태를 확인하려면 새로고침을 눌러주세요."
                },
                style = MaterialTheme.typography.bodySmall,
                color = Color.Gray
            )

            if (syncStatus !is SyncStatus.Syncing) {
                Spacer(modifier = Modifier.height(Spacing.md))
                TextButton(
                    onClick = onRefresh,
                    colors = ButtonDefaults.textButtonColors(
                        contentColor = AccentGold
                    )
                ) {
                    Icon(
                        imageVector = Icons.Default.Refresh,
                        contentDescription = null,
                        modifier = Modifier.size(20.dp)
                    )
                    Spacer(modifier = Modifier.width(Spacing.sm))
                    Text("상태 새로고침")
                }
            }

            if (syncStatus is SyncStatus.NotAvailable) {
                Button(
                    onClick = { /* Open Firebase Auth */ },
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = AccentGold
                    )
                ) {
                    Text("Firebase 로그인")
                }
            }
        }
    }
}

// ui/screens/settings/components/AppInfoSection.kt
@Composable
fun AppInfoSection() {
    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(CornerRadius.medium)
    ) {
        Column(modifier = Modifier.padding(Spacing.lg)) {
            Text(
                text = "앱 정보",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold
            )

            Spacer(modifier = Modifier.height(Spacing.md))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "앱 버전",
                    style = MaterialTheme.typography.bodyMedium,
                    color = Color.Gray
                )
                Text(
                    text = "1.2.0",
                    style = MaterialTheme.typography.bodyMedium
                )
            }
        }
    }
}

// ui/screens/settings/components/ContactSection.kt
@Composable
fun ContactSection() {
    val context = LocalContext.current

    Card(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(CornerRadius.medium)
    ) {
        Column(modifier = Modifier.padding(Spacing.lg)) {
            Text(
                text = "지원",
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold
            )

            Spacer(modifier = Modifier.height(Spacing.sm))

            Text(
                text = "문의사항이나 개선 제안이 있으시면 언제든지 연락주세요",
                style = MaterialTheme.typography.bodySmall,
                color = Color.Gray
            )

            Spacer(modifier = Modifier.height(Spacing.md))

            // Email Contact
            Surface(
                onClick = {
                    val intent = Intent(Intent.ACTION_SENDTO).apply {
                        data = Uri.parse("mailto:")
                        putExtra(Intent.EXTRA_EMAIL, arrayOf("bear3745@icloud.com"))
                        putExtra(Intent.EXTRA_SUBJECT, "[Musicon] 문의하기")
                        putExtra(
                            Intent.EXTRA_TEXT,
                            "\n\n---\n" +
                            "앱 버전: 1.2.0\n" +
                            "디바이스: ${Build.MODEL}\n" +
                            "Android 버전: ${Build.VERSION.RELEASE}"
                        )
                    }
                    context.startActivity(intent)
                },
                shape = RoundedCornerShape(CornerRadius.small),
                color = Color.Transparent
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(Spacing.md),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = Icons.Default.Email,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.primary
                        )
                        Spacer(modifier = Modifier.width(Spacing.md))
                        Text(
                            text = "이메일 문의",
                            style = MaterialTheme.typography.bodyLarge
                        )
                    }
                    Icon(
                        imageVector = Icons.Default.ChevronRight,
                        contentDescription = null,
                        tint = Color.Gray
                    )
                }
            }

            Divider(modifier = Modifier.padding(vertical = Spacing.xs))

            // Play Store Review
            Surface(
                onClick = {
                    val intent = Intent(
                        Intent.ACTION_VIEW,
                        Uri.parse("market://details?id=${context.packageName}")
                    )
                    try {
                        context.startActivity(intent)
                    } catch (e: ActivityNotFoundException) {
                        // Fallback to browser
                        context.startActivity(
                            Intent(
                                Intent.ACTION_VIEW,
                                Uri.parse("https://play.google.com/store/apps/details?id=${context.packageName}")
                            )
                        )
                    }
                },
                shape = RoundedCornerShape(CornerRadius.small),
                color = Color.Transparent
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(Spacing.md),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = Icons.Default.Star,
                            contentDescription = null,
                            tint = MaterialTheme.colorScheme.primary
                        )
                        Spacer(modifier = Modifier.width(Spacing.md))
                        Text(
                            text = "Play Store 리뷰 작성",
                            style = MaterialTheme.typography.bodyLarge
                        )
                    }
                    Icon(
                        imageVector = Icons.Default.ChevronRight,
                        contentDescription = null,
                        tint = Color.Gray
                    )
                }
            }
        }
    }
}

// ui/screens/settings/components/CustomSectionTypeItem.kt
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CustomSectionTypeItem(
    sectionType: CustomSectionType,
    onClick: () -> Unit,
    onDelete: (CustomSectionType) -> Unit
) {
    val dismissState = rememberSwipeToDismissBoxState(
        confirmValueChange = { value ->
            if (value == SwipeToDismissBoxValue.EndToStart) {
                onDelete(sectionType)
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
        Surface(
            onClick = onClick,
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(CornerRadius.small),
            color = MaterialTheme.colorScheme.surface
        ) {
            Row(
                modifier = Modifier.padding(Spacing.lg),
                verticalAlignment = Alignment.CenterVertically
            ) {
                // Color Circle
                Box(
                    modifier = Modifier
                        .size(28.dp)
                        .background(
                            color = Color(android.graphics.Color.parseColor(sectionType.colorHex)),
                            shape = CircleShape
                        )
                )

                Spacer(modifier = Modifier.width(Spacing.md))

                Text(
                    text = sectionType.name,
                    style = MaterialTheme.typography.bodyLarge,
                    modifier = Modifier.weight(1f)
                )

                Icon(
                    imageVector = Icons.Default.ChevronRight,
                    contentDescription = null,
                    tint = Color.Gray
                )
            }
        }
    }

    Spacer(modifier = Modifier.height(Spacing.sm))
}
```

### 6.3.2 Custom Section Type Dialogs

```kotlin
// ui/screens/settings/dialogs/AddCustomSectionTypeDialog.kt
@Composable
fun AddCustomSectionTypeDialog(
    onDismiss: () -> Unit,
    onAdd: (name: String, colorHex: String) -> Unit
) {
    var name by remember { mutableStateOf("") }
    var selectedColor by remember { mutableStateOf(Color(0xFF9933CC)) }

    val predefinedColors = listOf(
        Color(0xFF3399CC), Color(0xFFE6B833), Color(0xFFE64D80),
        Color(0xFFE68033), Color(0xFF3366E6), Color(0xFF33B366),
        Color(0xFF9933CC), Color(0xFFE63366), Color(0xFF33CCE6),
        Color(0xFFCCE633), Color(0xFF66E633), Color(0xFFE666CC)
    )

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Text("커스텀 섹션 추가")
        },
        text = {
            Column {
                OutlinedTextField(
                    value = name,
                    onValueChange = { name = it },
                    label = { Text("섹션 이름") },
                    placeholder = { Text("예: Drop, Tag, Vamp...") },
                    modifier = Modifier.fillMaxWidth(),
                    singleLine = true
                )

                Spacer(modifier = Modifier.height(Spacing.lg))

                Text(
                    text = "색상 선택",
                    style = MaterialTheme.typography.labelLarge
                )

                Spacer(modifier = Modifier.height(Spacing.sm))

                // Color Picker Grid
                LazyVerticalGrid(
                    columns = GridCells.Fixed(6),
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                    verticalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    items(predefinedColors) { color ->
                        Box(
                            modifier = Modifier
                                .size(40.dp)
                                .background(color, shape = CircleShape)
                                .border(
                                    width = if (color == selectedColor) 3.dp else 0.dp,
                                    color = if (color == selectedColor) Color.White else Color.Transparent,
                                    shape = CircleShape
                                )
                                .clickable { selectedColor = color },
                            contentAlignment = Alignment.Center
                        ) {
                            if (color == selectedColor) {
                                Icon(
                                    imageVector = Icons.Default.Check,
                                    contentDescription = null,
                                    tint = Color.White,
                                    modifier = Modifier.size(20.dp)
                                )
                            }
                        }
                    }
                }
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    if (name.isNotBlank()) {
                        val colorHex = String.format("#%06X", 0xFFFFFF and selectedColor.toArgb())
                        onAdd(name, colorHex)
                    }
                },
                enabled = name.isNotBlank()
            ) {
                Text("추가")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("취소")
            }
        }
    )
}

// ui/screens/settings/dialogs/EditCustomSectionTypeDialog.kt
@Composable
fun EditCustomSectionTypeDialog(
    sectionType: CustomSectionType,
    onDismiss: () -> Unit,
    onUpdate: (CustomSectionType) -> Unit,
    onDelete: () -> Unit
) {
    var name by remember { mutableStateOf(sectionType.name) }
    var selectedColor by remember {
        mutableStateOf(Color(android.graphics.Color.parseColor(sectionType.colorHex)))
    }
    var showDeleteConfirm by remember { mutableStateOf(false) }

    val predefinedColors = listOf(
        Color(0xFF3399CC), Color(0xFFE6B833), Color(0xFFE64D80),
        Color(0xFFE68033), Color(0xFF3366E6), Color(0xFF33B366),
        Color(0xFF9933CC), Color(0xFFE63366), Color(0xFF33CCE6),
        Color(0xFFCCE633), Color(0xFF66E633), Color(0xFFE666CC)
    )

    AlertDialog(
        onDismissRequest = onDismiss,
        title = {
            Text("섹션 수정")
        },
        text = {
            Column {
                OutlinedTextField(
                    value = name,
                    onValueChange = { name = it },
                    label = { Text("섹션 이름") },
                    modifier = Modifier.fillMaxWidth(),
                    singleLine = true
                )

                Spacer(modifier = Modifier.height(Spacing.lg))

                Text(
                    text = "색상 선택",
                    style = MaterialTheme.typography.labelLarge
                )

                Spacer(modifier = Modifier.height(Spacing.sm))

                LazyVerticalGrid(
                    columns = GridCells.Fixed(6),
                    horizontalArrangement = Arrangement.spacedBy(Spacing.sm),
                    verticalArrangement = Arrangement.spacedBy(Spacing.sm)
                ) {
                    items(predefinedColors) { color ->
                        Box(
                            modifier = Modifier
                                .size(40.dp)
                                .background(color, shape = CircleShape)
                                .border(
                                    width = if (color == selectedColor) 3.dp else 0.dp,
                                    color = if (color == selectedColor) Color.White else Color.Transparent,
                                    shape = CircleShape
                                )
                                .clickable { selectedColor = color },
                            contentAlignment = Alignment.Center
                        ) {
                            if (color == selectedColor) {
                                Icon(
                                    imageVector = Icons.Default.Check,
                                    contentDescription = null,
                                    tint = Color.White,
                                    modifier = Modifier.size(20.dp)
                                )
                            }
                        }
                    }
                }

                Spacer(modifier = Modifier.height(Spacing.lg))

                Button(
                    onClick = { showDeleteConfirm = true },
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color.Red
                    )
                ) {
                    Icon(
                        imageVector = Icons.Default.Delete,
                        contentDescription = null
                    )
                    Spacer(modifier = Modifier.width(Spacing.sm))
                    Text("섹션 삭제")
                }
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    if (name.isNotBlank()) {
                        val colorHex = String.format("#%06X", 0xFFFFFF and selectedColor.toArgb())
                        onUpdate(
                            sectionType.copy(
                                name = name,
                                colorHex = colorHex
                            )
                        )
                    }
                },
                enabled = name.isNotBlank()
            ) {
                Text("완료")
            }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("취소")
            }
        }
    )

    if (showDeleteConfirm) {
        AlertDialog(
            onDismissRequest = { showDeleteConfirm = false },
            title = { Text("섹션 삭제") },
            text = { Text("이 섹션을 삭제하시겠습니까?") },
            confirmButton = {
                TextButton(
                    onClick = {
                        onDelete()
                        showDeleteConfirm = false
                    }
                ) {
                    Text("삭제", color = Color.Red)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDeleteConfirm = false }) {
                    Text("취소")
                }
            }
        )
    }
}
```

---

## 7. 고급 기능

### 7.1 PDF 생성 및 공유

```kotlin
// util/PdfExporter.kt
class PdfExporter @Inject constructor(
    private val context: Context
) {
    suspend fun exportSetlistToPdf(setlist: Setlist): Result<Uri> = withContext(Dispatchers.IO) {
        try {
            val pdfFile = createPdfFile(setlist.title)
            val pdfWriter = PdfWriter(pdfFile)
            val pdfDocument = PdfDocument(pdfWriter)
            val document = Document(pdfDocument, PageSize.A4)

            // Add cover page
            addCoverPage(document, setlist)

            // Add songs with sheet music
            setlist.items.sortedBy { it.order }.forEach { item ->
                addSetlistItem(document, pdfDocument, item)
            }

            document.close()

            Result.success(FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                pdfFile
            ))
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private fun createPdfFile(title: String): File {
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val fileName = "${title}_$timestamp.pdf"
        val pdfDir = File(context.getExternalFilesDir(null), "pdfs")
        if (!pdfDir.exists()) pdfDir.mkdirs()
        return File(pdfDir, fileName)
    }

    private fun addCoverPage(document: Document, setlist: Setlist) {
        // Title
        val titleParagraph = Paragraph(setlist.title)
            .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
            .setFontSize(32f)
            .setTextAlignment(TextAlignment.CENTER)
            .setMarginTop(200f)
        document.add(titleParagraph)

        // Performance Date
        setlist.performanceDate?.let { date ->
            val dateText = SimpleDateFormat("yyyy년 MM월 dd일", Locale.KOREAN).format(Date(date))
            val dateParagraph = Paragraph(dateText)
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA))
                .setFontSize(18f)
                .setTextAlignment(TextAlignment.CENTER)
                .setMarginTop(20f)
            document.add(dateParagraph)
        }

        // Notes
        setlist.notes?.let { notes ->
            val notesParagraph = Paragraph(notes)
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA))
                .setFontSize(14f)
                .setTextAlignment(TextAlignment.CENTER)
                .setMarginTop(40f)
                .setWidth(400f)
            document.add(notesParagraph)
        }

        // Song List
        document.add(Paragraph("\n\n"))
        val table = Table(UnitValue.createPercentArray(floatArrayOf(1f, 6f)))
            .setWidth(UnitValue.createPercentValue(80f))
            .setHorizontalAlignment(HorizontalAlignment.CENTER)
            .setMarginTop(60f)

        setlist.items.sortedBy { it.order }.forEach { item ->
            table.addCell(
                Cell().add(Paragraph("${item.order + 1}."))
                    .setBorder(Border.NO_BORDER)
                    .setPadding(5f)
            )

            val songInfo = buildString {
                append(item.title)
                item.key?.let { append(" (Key: $it)") }
                item.tempo?.let { append(" [$it BPM]") }
            }

            table.addCell(
                Cell().add(Paragraph(songInfo))
                    .setBorder(Border.NO_BORDER)
                    .setPadding(5f)
            )
        }

        document.add(table)
        document.add(AreaBreak(AreaBreakType.NEXT_PAGE))
    }

    private fun addSetlistItem(
        document: Document,
        pdfDocument: PdfDocument,
        item: SetlistItem
    ) {
        // Song Header
        val headerTable = Table(UnitValue.createPercentArray(floatArrayOf(1f, 4f)))
            .setWidth(UnitValue.createPercentValue(100f))

        // Order Number
        headerTable.addCell(
            Cell().add(
                Paragraph("${item.order + 1}")
                    .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
                    .setFontSize(24f)
            )
            .setBackgroundColor(ColorConstants.LIGHT_GRAY)
            .setTextAlignment(TextAlignment.CENTER)
            .setVerticalAlignment(VerticalAlignment.MIDDLE)
        )

        // Song Info
        val infoCell = Cell()
        infoCell.add(
            Paragraph(item.title)
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA_BOLD))
                .setFontSize(18f)
        )

        val infoLine = buildString {
            item.key?.let { append("Key: $it  ") }
            item.tempo?.let { append("Tempo: $it BPM  ") }
            item.timeSignature?.let { append("박자: $it") }
        }

        if (infoLine.isNotEmpty()) {
            infoCell.add(
                Paragraph(infoLine)
                    .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA))
                    .setFontSize(12f)
                    .setMarginTop(5f)
            )
        }

        headerTable.addCell(
            infoCell
                .setBackgroundColor(ColorConstants.LIGHT_GRAY)
                .setVerticalAlignment(VerticalAlignment.MIDDLE)
        )

        document.add(headerTable)
        document.add(Paragraph("\n"))

        // Song Structure
        if (item.sections.isNotEmpty()) {
            val structureParagraph = Paragraph("구조: ")
                .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA))
                .setFontSize(12f)

            item.sections.sortedBy { it.order }.forEachIndexed { index, section ->
                structureParagraph.add(Text(section.displayLabel).setBold())
                if (index < item.sections.size - 1) {
                    structureParagraph.add(" → ")
                }
            }

            document.add(structureParagraph)
            document.add(Paragraph("\n"))
        }

        // Notes
        item.notes?.let { notes ->
            document.add(
                Paragraph("메모: $notes")
                    .setFont(PdfFontFactory.createFont(StandardFonts.HELVETICA))
                    .setFontSize(11f)
                    .setItalic()
                    .setMarginBottom(10f)
            )
        }

        // Sheet Music Images
        item.sheetMusicImages.forEach { imageData ->
            try {
                val imageDataObject = ImageDataFactory.create(imageData)
                val image = Image(imageDataObject)

                // Scale image to fit page
                val pageWidth = pdfDocument.defaultPageSize.width - 80
                val pageHeight = pdfDocument.defaultPageSize.height - 120

                image.setAutoScale(true)
                if (image.imageWidth > pageWidth || image.imageHeight > pageHeight) {
                    val scale = minOf(
                        pageWidth / image.imageWidth,
                        pageHeight / image.imageHeight
                    )
                    image.scale(scale, scale)
                }

                document.add(image)
                document.add(Paragraph("\n"))
            } catch (e: Exception) {
                Log.e("PdfExporter", "Failed to add image: ${e.message}")
            }
        }

        document.add(AreaBreak(AreaBreakType.NEXT_PAGE))
    }
}

// ui/components/common/SharePdfButton.kt
@Composable
fun SharePdfButton(
    setlist: Setlist,
    modifier: Modifier = Modifier
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var isExporting by remember { mutableStateOf(false) }
    val pdfExporter = remember { PdfExporter(context) }

    Button(
        onClick = {
            scope.launch {
                isExporting = true
                val result = pdfExporter.exportSetlistToPdf(setlist)
                isExporting = false

                result.onSuccess { uri ->
                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "application/pdf"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    context.startActivity(Intent.createChooser(shareIntent, "PDF 공유"))
                }.onFailure { error ->
                    Toast.makeText(
                        context,
                        "PDF 생성 실패: ${error.message}",
                        Toast.LENGTH_SHORT
                    ).show()
                }
            }
        },
        modifier = modifier,
        enabled = !isExporting,
        colors = ButtonDefaults.buttonColors(
            containerColor = AccentGold
        )
    ) {
        if (isExporting) {
            CircularProgressIndicator(
                modifier = Modifier.size(20.dp),
                color = Color.White,
                strokeWidth = 2.dp
            )
        } else {
            Icon(
                imageVector = Icons.Default.Share,
                contentDescription = null
            )
        }
        Spacer(modifier = Modifier.width(Spacing.sm))
        Text(if (isExporting) "생성 중..." else "PDF 공유")
    }
}
```

### 7.2 이미지 처리

```kotlin
// util/ImageUtil.kt
object ImageUtil {

    /**
     * 이미지 압축 (JPEG, 80% 품질)
     */
    fun compressImage(bitmap: Bitmap): ByteArray {
        val outputStream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 80, outputStream)
        return outputStream.toByteArray()
    }

    /**
     * ByteArray → Bitmap
     */
    fun byteArrayToBitmap(byteArray: ByteArray): Bitmap? {
        return try {
            BitmapFactory.decodeByteArray(byteArray, 0, byteArray.size)
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Uri → Bitmap (with size limit)
     */
    fun uriToBitmap(context: Context, uri: Uri, maxSize: Int = 2048): Bitmap? {
        return try {
            val inputStream = context.contentResolver.openInputStream(uri)
            val options = BitmapFactory.Options().apply {
                inJustDecodeBounds = true
            }
            BitmapFactory.decodeStream(inputStream, null, options)
            inputStream?.close()

            // Calculate scale
            var scale = 1
            while (options.outWidth / scale > maxSize || options.outHeight / scale > maxSize) {
                scale *= 2
            }

            // Decode with scale
            val scaledOptions = BitmapFactory.Options().apply {
                inSampleSize = scale
            }
            val scaledInputStream = context.contentResolver.openInputStream(uri)
            val bitmap = BitmapFactory.decodeStream(scaledInputStream, null, scaledOptions)
            scaledInputStream?.close()

            bitmap
        } catch (e: Exception) {
            Log.e("ImageUtil", "Failed to load image: ${e.message}")
            null
        }
    }

    /**
     * Bitmap 회전 (EXIF 정보 기반)
     */
    fun rotateBitmapIfNeeded(context: Context, uri: Uri, bitmap: Bitmap): Bitmap {
        return try {
            val inputStream = context.contentResolver.openInputStream(uri)
            val exif = ExifInterface(inputStream!!)
            val orientation = exif.getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL
            )
            inputStream.close()

            val matrix = Matrix()
            when (orientation) {
                ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
                ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
                ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
                else -> return bitmap
            }

            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        } catch (e: Exception) {
            bitmap
        }
    }
}

// ui/components/common/ImagePickerLauncher.kt
@Composable
fun rememberImagePickerLauncher(
    onImageSelected: (ByteArray) -> Unit
): ManagedActivityResultLauncher<String, Uri?> {
    val context = LocalContext.current

    return rememberLauncherForActivityResult(
        contract = ActivityResultContracts.GetContent()
    ) { uri ->
        uri?.let {
            var bitmap = ImageUtil.uriToBitmap(context, it)
            bitmap = bitmap?.let { bmp ->
                ImageUtil.rotateBitmapIfNeeded(context, it, bmp)
            }
            bitmap?.let { bmp ->
                val compressed = ImageUtil.compressImage(bmp)
                onImageSelected(compressed)
                bmp.recycle()
            }
        }
    }
}

@Composable
fun rememberCameraLauncher(
    onImageCaptured: (ByteArray) -> Unit
): ManagedActivityResultLauncher<Uri, Boolean> {
    val context = LocalContext.current
    var tempUri: Uri? by remember { mutableStateOf(null) }

    return rememberLauncherForActivityResult(
        contract = ActivityResultContracts.TakePicture()
    ) { success ->
        if (success) {
            tempUri?.let { uri ->
                var bitmap = ImageUtil.uriToBitmap(context, uri)
                bitmap = bitmap?.let { bmp ->
                    ImageUtil.rotateBitmapIfNeeded(context, uri, bmp)
                }
                bitmap?.let { bmp ->
                    val compressed = ImageUtil.compressImage(bmp)
                    onImageCaptured(compressed)
                    bmp.recycle()
                }
            }
        }
    }
}

// Create temp URI for camera
fun Context.createTempImageUri(): Uri {
    val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
    val imageFile = File(cacheDir, "temp_image_$timestamp.jpg")
    return FileProvider.getUriForFile(
        this,
        "$packageName.fileprovider",
        imageFile
    )
}
```

### 7.3 악보 뷰어 (Sheet Music Viewer)

```kotlin
// ui/components/sheetmusic/SheetMusicViewer.kt
@Composable
fun SheetMusicViewer(
    images: List<ByteArray>,
    initialIndex: Int = 0,
    onDismiss: () -> Unit
) {
    var currentIndex by remember { mutableStateOf(initialIndex) }
    val pagerState = rememberPagerState(
        initialPage = initialIndex,
        pageCount = { images.size }
    )

    LaunchedEffect(pagerState.currentPage) {
        currentIndex = pagerState.currentPage
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
    ) {
        // Horizontal Pager
        HorizontalPager(
            state = pagerState,
            modifier = Modifier.fillMaxSize()
        ) { page ->
            val bitmap = remember(page) {
                ImageUtil.byteArrayToBitmap(images[page])
            }

            bitmap?.let {
                ZoomableImage(
                    bitmap = it,
                    contentDescription = "Sheet Music ${page + 1}"
                )
            }
        }

        // Top Bar
        Surface(
            modifier = Modifier
                .fillMaxWidth()
                .align(Alignment.TopCenter),
            color = Color.Black.copy(alpha = 0.5f)
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(Spacing.md),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = onDismiss) {
                    Icon(
                        imageVector = Icons.Default.Close,
                        contentDescription = "Close",
                        tint = Color.White
                    )
                }

                Text(
                    text = "${currentIndex + 1} / ${images.size}",
                    style = MaterialTheme.typography.titleMedium,
                    color = Color.White
                )

                // Placeholder for balance
                Spacer(modifier = Modifier.size(48.dp))
            }
        }

        // Page Indicators
        Row(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .padding(bottom = Spacing.xl),
            horizontalArrangement = Arrangement.spacedBy(Spacing.sm)
        ) {
            repeat(images.size) { index ->
                Box(
                    modifier = Modifier
                        .size(if (index == currentIndex) 10.dp else 6.dp)
                        .background(
                            color = if (index == currentIndex) Color.White else Color.Gray,
                            shape = CircleShape
                        )
                )
            }
        }
    }
}

// ui/components/sheetmusic/ZoomableImage.kt
@Composable
fun ZoomableImage(
    bitmap: Bitmap,
    contentDescription: String?,
    modifier: Modifier = Modifier
) {
    var scale by remember { mutableStateOf(1f) }
    var offset by remember { mutableStateOf(Offset.Zero) }

    val state = rememberTransformableState { zoomChange, offsetChange, _ ->
        scale = (scale * zoomChange).coerceIn(1f, 5f)

        val maxX = (bitmap.width * (scale - 1) / 2)
        val maxY = (bitmap.height * (scale - 1) / 2)

        offset = Offset(
            x = (offset.x + offsetChange.x).coerceIn(-maxX, maxX),
            y = (offset.y + offsetChange.y).coerceIn(-maxY, maxY)
        )
    }

    Image(
        bitmap = bitmap.asImageBitmap(),
        contentDescription = contentDescription,
        modifier = modifier
            .fillMaxSize()
            .graphicsLayer(
                scaleX = scale,
                scaleY = scale,
                translationX = offset.x,
                translationY = offset.y
            )
            .transformable(state = state)
            .pointerInput(Unit) {
                detectTapGestures(
                    onDoubleTap = {
                        scale = if (scale > 1f) 1f else 2f
                        offset = Offset.Zero
                    }
                )
            },
        contentScale = ContentScale.Fit
    )
}
```

---

**Part 2 완료**

다음 Part 3에서 다룰 내용:
- Firebase 동기화 구현
- WorkManager 백그라운드 동기화
- 테스팅 전략 (Unit, Integration, UI Tests)
- 배포 및 CI/CD

계속 진행하시겠습니까?
