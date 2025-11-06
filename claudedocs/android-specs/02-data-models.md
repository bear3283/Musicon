# Musicon - Android 개발 가이드: 데이터 모델

## 📊 데이터베이스 스키마

### ER 다이어그램 개요
```
Song (곡)
  ├─ 1:N → SongSection (곡 구조)
  └─ 1:N → SetlistItem (역참조)

Setlist (콘티)
  └─ 1:N → SetlistItem (콘티 곡 목록)
        ├─ N:1 → Song (원곡 참조, nullable)
        └─ 1:N → SetlistItemSection (복제된 곡 구조)

CustomSectionType (사용자 정의 섹션)
```

---

## 1. Song (곡)

### iOS 모델 (Swift)
```swift
@Model
final class Song {
    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date

    // 음악 정보
    var tempo: Int?
    var key: String?
    var timeSignature: String?
    var notes: String?

    // 악보 이미지 (최대 10장)
    @Attribute(.externalStorage)
    var sheetMusicImages: [Data]

    // 관계
    @Relationship(deleteRule: .cascade)
    var sections: [SongSection]?
}
```

### Android 구현 (Kotlin)

#### Entity
```kotlin
@Entity(tableName = "songs")
data class SongEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),

    val title: String,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis(),

    // 음악 정보
    val tempo: Int? = null,
    val key: String? = null,
    val timeSignature: String? = null,
    val notes: String? = null
)

// 악보 이미지는 별도 테이블로 분리
@Entity(
    tableName = "song_sheet_music",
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
data class SongSheetMusicEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val songId: String,
    val imageUri: String,  // 로컬 파일 경로 또는 Content URI
    val order: Int
)
```

#### Domain Model
```kotlin
data class Song(
    val id: String,
    val title: String,
    val createdAt: Long,
    val updatedAt: Long,
    val tempo: Int? = null,
    val key: String? = null,
    val timeSignature: String? = null,
    val notes: String? = null,
    val sheetMusicImages: List<SheetMusicImage> = emptyList(),
    val sections: List<SongSection> = emptyList()
)

data class SheetMusicImage(
    val id: String,
    val uri: String,
    val order: Int
)
```

#### Validation
```kotlin
sealed class ValidationResult {
    object Success : ValidationResult()
    data class Error(val message: String) : ValidationResult()
}

fun Song.validate(): ValidationResult {
    if (title.isBlank()) {
        return ValidationResult.Error("곡 제목을 입력해주세요")
    }

    tempo?.let {
        if (it !in 1..300) {
            return ValidationResult.Error("템포는 1-300 사이여야 합니다")
        }
    }

    if (sheetMusicImages.size > 10) {
        return ValidationResult.Error("악보 이미지는 최대 10장까지 추가할 수 있습니다")
    }

    return ValidationResult.Success
}
```

---

## 2. SongSection (곡 구조)

### iOS 모델 (Swift)
```swift
@Model
final class SongSection {
    var id: UUID
    var type: SectionType?  // enum
    var order: Int
    var customLabel: String?
    var customName: String?

    @Relationship(inverse: \Song.sections)
    var song: Song?
}

enum SectionType: String, Codable {
    case verse = "V"
    case chorus = "C"
    case preChorus = "P"
    case bridge = "B"
    case intro = "I"
    case outro = "O"
    case instrumental = "Inst"
    case custom = "Custom"
}
```

### Android 구현 (Kotlin)

#### Entity
```kotlin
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
    indices = [Index("songId"), Index("order")]
)
data class SongSectionEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val songId: String,
    val type: String,  // SectionType의 rawValue
    val order: Int,
    val customLabel: String? = null,
    val customName: String? = null
)
```

#### Domain Model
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

    companion object {
        fun fromRawValue(value: String): SectionType? {
            return values().find { it.rawValue == value }
        }
    }
}

data class SongSection(
    val id: String,
    val type: SectionType,
    val order: Int,
    val customLabel: String? = null,
    val customName: String? = null
) {
    val displayLabel: String
        get() {
            val baseName = if (type == SectionType.CUSTOM && !customName.isNullOrBlank()) {
                customName
            } else {
                type.getLocalizedName()  // 지역화된 이름 반환
            }

            return if (!customLabel.isNullOrBlank()) {
                "$baseName$customLabel"
            } else {
                baseName
            }
        }
}
```

---

## 3. Setlist (콘티)

### iOS 모델 (Swift)
```swift
@Model
final class Setlist {
    var id: UUID
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var performanceDate: Date?
    var notes: String?

    @Relationship(deleteRule: .cascade)
    var items: [SetlistItem]?
}
```

### Android 구현 (Kotlin)

#### Entity
```kotlin
@Entity(tableName = "setlists")
data class SetlistEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val title: String,
    val createdAt: Long = System.currentTimeMillis(),
    val updatedAt: Long = System.currentTimeMillis(),
    val performanceDate: Long? = null,
    val notes: String? = null
)
```

#### Domain Model
```kotlin
data class Setlist(
    val id: String,
    val title: String,
    val createdAt: Long,
    val updatedAt: Long,
    val performanceDate: Long? = null,
    val notes: String? = null,
    val items: List<SetlistItem> = emptyList()
)

fun Setlist.validate(): ValidationResult {
    if (title.isBlank()) {
        return ValidationResult.Error("콘티 제목을 입력해주세요")
    }

    // 순서 중복 체크
    val orders = items.map { it.order }
    if (orders.size != orders.toSet().size) {
        return ValidationResult.Error("곡 순서가 중복되었습니다")
    }

    return ValidationResult.Success
}
```

---

## 4. SetlistItem (콘티 항목)

### iOS 모델 (Swift)
```swift
@Model
final class SetlistItem {
    var id: UUID
    var order: Int

    @Relationship(inverse: \Setlist.items)
    var setlist: Setlist?

    // 원곡 참조 (optional)
    @Relationship(inverse: \Song.setlistItems)
    var originalSong: Song?

    // 복제된 곡 데이터 (콘티별 독립 수정 가능)
    var title: String
    var key: String?
    var tempo: Int?
    var timeSignature: String?
    var notes: String?

    @Attribute(.externalStorage)
    var sheetMusicImages: [Data]

    @Relationship(deleteRule: .cascade)
    var sections: [SetlistItemSection]?
}
```

### Android 구현 (Kotlin)

#### Entity
```kotlin
@Entity(
    tableName = "setlist_items",
    foreignKeys = [
        ForeignKey(
            entity = SetlistEntity::class,
            parentColumns = ["id"],
            childColumns = ["setlistId"],
            onDelete = ForeignKey.CASCADE
        ),
        ForeignKey(
            entity = SongEntity::class,
            parentColumns = ["id"],
            childColumns = ["originalSongId"],
            onDelete = ForeignKey.SET_NULL
        )
    ],
    indices = [Index("setlistId"), Index("originalSongId"), Index("order")]
)
data class SetlistItemEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val setlistId: String,
    val originalSongId: String? = null,  // nullable
    val order: Int,

    // 복제된 곡 데이터
    val title: String,
    val key: String? = null,
    val tempo: Int? = null,
    val timeSignature: String? = null,
    val notes: String? = null
)

// 악보 이미지는 별도 테이블
@Entity(
    tableName = "setlist_item_sheet_music",
    foreignKeys = [
        ForeignKey(
            entity = SetlistItemEntity::class,
            parentColumns = ["id"],
            childColumns = ["setlistItemId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("setlistItemId")]
)
data class SetlistItemSheetMusicEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val setlistItemId: String,
    val imageUri: String,
    val order: Int
)
```

#### Domain Model
```kotlin
data class SetlistItem(
    val id: String,
    val order: Int,
    val originalSongId: String? = null,
    val title: String,
    val key: String? = null,
    val tempo: Int? = null,
    val timeSignature: String? = null,
    val notes: String? = null,
    val sheetMusicImages: List<SheetMusicImage> = emptyList(),
    val sections: List<SetlistItemSection> = emptyList()
) {
    companion object {
        fun fromSong(order: Int, song: Song): SetlistItem {
            return SetlistItem(
                id = UUID.randomUUID().toString(),
                order = order,
                originalSongId = song.id,
                title = song.title,
                key = song.key,
                tempo = song.tempo,
                timeSignature = song.timeSignature,
                notes = null,  // 콘티 메모는 비워둠
                sheetMusicImages = song.sheetMusicImages,
                sections = song.sections.map {
                    SetlistItemSection.fromSongSection(it)
                }
            )
        }
    }
}
```

---

## 5. SetlistItemSection (콘티 곡 구조)

### iOS 모델 (Swift)
```swift
@Model
final class SetlistItemSection {
    var id: UUID
    var type: SectionType?
    var order: Int
    var customLabel: String?
    var customName: String?

    @Relationship(inverse: \SetlistItem.sections)
    var setlistItem: SetlistItem?
}
```

### Android 구현 (Kotlin)

#### Entity
```kotlin
@Entity(
    tableName = "setlist_item_sections",
    foreignKeys = [
        ForeignKey(
            entity = SetlistItemEntity::class,
            parentColumns = ["id"],
            childColumns = ["setlistItemId"],
            onDelete = ForeignKey.CASCADE
        )
    ],
    indices = [Index("setlistItemId"), Index("order")]
)
data class SetlistItemSectionEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val setlistItemId: String,
    val type: String,
    val order: Int,
    val customLabel: String? = null,
    val customName: String? = null
)
```

#### Domain Model
```kotlin
data class SetlistItemSection(
    val id: String,
    val type: SectionType,
    val order: Int,
    val customLabel: String? = null,
    val customName: String? = null
) {
    val displayLabel: String
        get() {
            val baseName = if (type == SectionType.CUSTOM && !customName.isNullOrBlank()) {
                customName
            } else {
                type.getLocalizedName()
            }

            return if (!customLabel.isNullOrBlank()) {
                "$baseName$customLabel"
            } else {
                baseName
            }
        }

    companion object {
        fun fromSongSection(section: SongSection): SetlistItemSection {
            return SetlistItemSection(
                id = UUID.randomUUID().toString(),
                type = section.type,
                order = section.order,
                customLabel = section.customLabel,
                customName = section.customName
            )
        }
    }
}
```

---

## 6. CustomSectionType (사용자 정의 섹션)

### iOS 모델 (Swift)
```swift
@Model
class CustomSectionType {
    var id: UUID
    var name: String
    var colorHex: String
    var order: Int
    var createdAt: Date

    var color: Color {
        Color(hex: colorHex) ?? .gray
    }
}
```

### Android 구현 (Kotlin)

#### Entity
```kotlin
@Entity(tableName = "custom_section_types")
data class CustomSectionTypeEntity(
    @PrimaryKey
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val colorHex: String,
    val order: Int,
    val createdAt: Long = System.currentTimeMillis()
)
```

#### Domain Model
```kotlin
data class CustomSectionType(
    val id: String,
    val name: String,
    val colorHex: String,
    val order: Int,
    val createdAt: Long
) {
    val color: Color
        get() = Color(android.graphics.Color.parseColor(colorHex))
}
```

---

## 📝 Room Database 구성

### Database Class
```kotlin
@Database(
    entities = [
        SongEntity::class,
        SongSheetMusicEntity::class,
        SongSectionEntity::class,
        SetlistEntity::class,
        SetlistItemEntity::class,
        SetlistItemSheetMusicEntity::class,
        SetlistItemSectionEntity::class,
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
}
```

### Type Converters
```kotlin
class Converters {
    @TypeConverter
    fun fromTimestamp(value: Long?): Date? {
        return value?.let { Date(it) }
    }

    @TypeConverter
    fun dateToTimestamp(date: Date?): Long? {
        return date?.time
    }
}
```

---

**작성일**: 2025-10-31
**버전**: v1.2 기준
