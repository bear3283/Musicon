# Musicon - Android 개발 가이드: UI/UX 사양

## 🎨 디자인 시스템

### 색상 팔레트

#### iOS 구현 (Swift)
```swift
extension Color {
    // Primary Colors
    static let primaryBlack = Color(red: 0.13, green: 0.13, blue: 0.13) // #212121
    static let accentGold = Color(red: 0.85, green: 0.65, blue: 0.13) // #D9A521

    // Background Colors
    static let backgroundPrimary = Color(UIColor.systemBackground)
    static let backgroundSecondary = Color(UIColor.secondarySystemBackground)
    static let surfaceColor = Color(UIColor.tertiarySystemBackground)

    // Text Colors
    static let textPrimary = Color(UIColor.label)
    static let textSecondary = Color(UIColor.secondaryLabel)
    static let textTertiary = Color(UIColor.tertiaryLabel)
}
```

#### Android 구현 (Kotlin)

**Color.kt**
```kotlin
// res/values/colors.xml
<resources>
    <color name="primary_black">#212121</color>
    <color name="accent_gold">#D9A521</color>
    <color name="code_blue">#2196F3</color>
    <color name="tempo_green">#4CAF50</color>
    <color name="signature_orange">#FF9800</color>
</resources>

// Compose Theme Colors
val AccentGold = Color(0xFFD9A521)
val PrimaryBlack = Color(0xFF212121)
val CodeBlue = Color(0xFF2196F3)
val TempoGreen = Color(0xFF4CAF50)
val SignatureOrange = Color(0xFFFF9800)

// Dynamic Colors (Material3)
val LightColorScheme = lightColorScheme(
    primary = AccentGold,
    onPrimary = Color.White,
    primaryContainer = AccentGold.copy(alpha = 0.15f),
    secondary = PrimaryBlack,
    surface = Color.White,
    surfaceVariant = Color(0xFFF5F5F5),
    background = Color.White,
    onBackground = PrimaryBlack
)

val DarkColorScheme = darkColorScheme(
    primary = AccentGold,
    onPrimary = Color.Black,
    primaryContainer = AccentGold.copy(alpha = 0.15f),
    secondary = Color.White,
    surface = Color(0xFF1E1E1E),
    surfaceVariant = Color(0xFF2C2C2C),
    background = Color(0xFF121212),
    onBackground = Color.White
)
```

---

### 타이포그래피

#### iOS 구현 (Swift)
```swift
extension Font {
    // Display
    static let displayLarge = Font.system(size: 34, weight: .bold)
    static let displayMedium = Font.system(size: 28, weight: .bold)
    static let displaySmall = Font.system(size: 24, weight: .semibold)

    // Title
    static let titleLarge = Font.system(size: 22, weight: .semibold)
    static let titleMedium = Font.system(size: 18, weight: .semibold)
    static let titleSmall = Font.system(size: 16, weight: .semibold)

    // Body
    static let bodyLarge = Font.system(size: 17, weight: .regular)
    static let bodyMedium = Font.system(size: 15, weight: .regular)
    static let bodySmall = Font.system(size: 13, weight: .regular)

    // Label
    static let labelLarge = Font.system(size: 14, weight: .medium)
    static let labelMedium = Font.system(size: 12, weight: .medium)
    static let labelSmall = Font.system(size: 11, weight: .medium)
}
```

#### Android 구현 (Kotlin)

**Typography.kt**
```kotlin
val MusiconTypography = Typography(
    // Display
    displayLarge = TextStyle(
        fontSize = 34.sp,
        fontWeight = FontWeight.Bold,
        lineHeight = 40.sp
    ),
    displayMedium = TextStyle(
        fontSize = 28.sp,
        fontWeight = FontWeight.Bold,
        lineHeight = 36.sp
    ),
    displaySmall = TextStyle(
        fontSize = 24.sp,
        fontWeight = FontWeight.SemiBold,
        lineHeight = 32.sp
    ),

    // Title
    titleLarge = TextStyle(
        fontSize = 22.sp,
        fontWeight = FontWeight.SemiBold,
        lineHeight = 28.sp
    ),
    titleMedium = TextStyle(
        fontSize = 18.sp,
        fontWeight = FontWeight.SemiBold,
        lineHeight = 24.sp
    ),
    titleSmall = TextStyle(
        fontSize = 16.sp,
        fontWeight = FontWeight.SemiBold,
        lineHeight = 20.sp
    ),

    // Body
    bodyLarge = TextStyle(
        fontSize = 17.sp,
        fontWeight = FontWeight.Normal,
        lineHeight = 24.sp
    ),
    bodyMedium = TextStyle(
        fontSize = 15.sp,
        fontWeight = FontWeight.Normal,
        lineHeight = 20.sp
    ),
    bodySmall = TextStyle(
        fontSize = 13.sp,
        fontWeight = FontWeight.Normal,
        lineHeight = 16.sp
    ),

    // Label
    labelLarge = TextStyle(
        fontSize = 14.sp,
        fontWeight = FontWeight.Medium,
        lineHeight = 20.sp
    ),
    labelMedium = TextStyle(
        fontSize = 12.sp,
        fontWeight = FontWeight.Medium,
        lineHeight = 16.sp
    ),
    labelSmall = TextStyle(
        fontSize = 11.sp,
        fontWeight = FontWeight.Medium,
        lineHeight = 16.sp
    )
)
```

---

### 간격 (Spacing)

#### iOS 구현 (Swift)
```swift
enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}
```

#### Android 구현 (Kotlin)
```kotlin
object Spacing {
    val xs = 4.dp
    val sm = 8.dp
    val md = 12.dp
    val lg = 16.dp
    val xl = 24.dp
    val xxl = 32.dp
}
```

---

### 코너 반경 (Corner Radius)

#### iOS 구현 (Swift)
```swift
enum CornerRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let extraLarge: CGFloat = 20
}
```

#### Android 구현 (Kotlin)
```kotlin
object CornerRadius {
    val small = 8.dp
    val medium = 12.dp
    val large = 16.dp
    val extraLarge = 20.dp
}
```

---

## 🧩 공통 컴포넌트

### 1. Badge (배지)

#### iOS 구현 (Swift)
```swift
struct Badge: View {
    let text: String
    let style: BadgeStyle
    let icon: String?

    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
            }
            Text(text)
                .font(.labelMedium)
        }
        .foregroundStyle(style.textColor)
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, 4)
        .background(style.backgroundColor)
        .clipShape(Capsule())
    }
}

struct BadgeStyle {
    let backgroundColor: Color
    let textColor: Color

    static let code = BadgeStyle(
        backgroundColor: Color.codeBlue.opacity(0.15),
        textColor: Color.codeBlue
    )
}
```

#### Android 구현 (Kotlin)
```kotlin
@Composable
fun Badge(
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
            horizontalArrangement = Arrangement.spacedBy(4.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            icon?.let {
                Icon(
                    imageVector = it,
                    contentDescription = null,
                    modifier = Modifier.size(12.dp),
                    tint = style.textColor
                )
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
    object Code : BadgeStyle(
        backgroundColor = CodeBlue.copy(alpha = 0.15f),
        textColor = CodeBlue
    )
    object Tempo : BadgeStyle(
        backgroundColor = TempoGreen.copy(alpha = 0.15f),
        textColor = TempoGreen
    )
    object Signature : BadgeStyle(
        backgroundColor = SignatureOrange.copy(alpha = 0.15f),
        textColor = SignatureOrange
    )
    object Gold : BadgeStyle(
        backgroundColor = AccentGold.copy(alpha = 0.15f),
        textColor = AccentGold
    )
    object Primary : BadgeStyle(
        backgroundColor = Color.Gray.copy(alpha = 0.08f),
        textColor = Color.Gray
    )
}
```

---

### 2. SectionChip (섹션 칩)

#### iOS 구현 (Swift)
```swift
struct SectionChip: View {
    let section: SongSection

    var body: some View {
        Text(section.displayLabel)
            .font(.labelMedium)
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(section.type?.color ?? .gray)
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
```

#### Android 구현 (Kotlin)
```kotlin
@Composable
fun SectionChip(
    section: SongSection,
    modifier: Modifier = Modifier
) {
    Surface(
        modifier = modifier,
        shape = RoundedCornerShape(6.dp),
        color = section.type.getColor()
    ) {
        Text(
            text = section.displayLabel,
            style = MaterialTheme.typography.labelMedium,
            color = Color.White,
            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
        )
    }
}

// SectionType 확장
fun SectionType.getColor(): Color {
    return when (this) {
        SectionType.VERSE -> Color(0xFF3399CC)
        SectionType.CHORUS -> Color(0xFFE6B333)
        SectionType.PRE_CHORUS -> Color(0xFFE64D80)
        SectionType.BRIDGE -> Color(0xFFE68033)
        SectionType.INTRO -> Color(0xFF3366E6)
        SectionType.OUTRO -> Color(0xFF33B366)
        SectionType.INSTRUMENTAL -> Color(0xFF9933CC)
        SectionType.CUSTOM -> Color(0xFF808080)
    }
}
```

---

### 3. IconButton

#### iOS 구현 (Swift)
```swift
struct IconButtonStyle: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(color)
            .frame(width: 44, height: 44)
            .background(color.opacity(0.1))
            .clipShape(Circle())
    }
}

extension View {
    func iconButton(color: Color = .accentGold) -> some View {
        modifier(IconButtonStyle(color: color))
    }
}
```

#### Android 구현 (Kotlin)
```kotlin
@Composable
fun IconButton(
    icon: ImageVector,
    color: Color = AccentGold,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    contentDescription: String? = null
) {
    androidx.compose.material3.IconButton(
        onClick = onClick,
        modifier = modifier
            .size(44.dp)
            .background(
                color = color.copy(alpha = 0.1f),
                shape = CircleShape
            )
    ) {
        Icon(
            imageVector = icon,
            contentDescription = contentDescription,
            tint = color,
            modifier = Modifier.size(20.dp)
        )
    }
}
```

---

### 4. Card Style

#### iOS 구현 (Swift)
```swift
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.surfaceColor)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}
```

#### Android 구현 (Kotlin)
```kotlin
@Composable
fun Card(
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit
) {
    androidx.compose.material3.Card(
        modifier = modifier,
        shape = RoundedCornerShape(CornerRadius.medium),
        colors = CardDefaults.cardColors(
            containerColor = MaterialTheme.colorScheme.surfaceVariant
        ),
        elevation = CardDefaults.cardElevation(
            defaultElevation = 2.dp
        )
    ) {
        Column(
            modifier = Modifier.padding(Spacing.lg),
            content = content
        )
    }
}
```

---

## 📱 화면 구조

### iPhone 레이아웃 (TabView)

#### iOS 구현
```swift
TabView {
    SongListView()
        .tabItem {
            Label("곡 목록", systemImage: "music.note")
        }

    SetlistListView()
        .tabItem {
            Label("콘티", systemImage: "music.note.list")
        }

    SettingsView()
        .tabItem {
            Label("설정", systemImage: "gearshape")
        }
}
.tint(.accentGold)
```

#### Android 구현 (NavigationBar)
```kotlin
@Composable
fun MusiconApp() {
    val navController = rememberNavController()
    val currentRoute by navController.currentBackStackEntryAsState()

    Scaffold(
        bottomBar = {
            NavigationBar(
                containerColor = MaterialTheme.colorScheme.surface
            ) {
                NavigationBarItem(
                    selected = currentRoute?.destination?.route == "songs",
                    onClick = { navController.navigate("songs") },
                    icon = {
                        Icon(
                            imageVector = Icons.Default.MusicNote,
                            contentDescription = "곡 목록"
                        )
                    },
                    label = { Text("곡 목록") },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = AccentGold,
                        selectedTextColor = AccentGold
                    )
                )

                NavigationBarItem(
                    selected = currentRoute?.destination?.route == "setlists",
                    onClick = { navController.navigate("setlists") },
                    icon = {
                        Icon(
                            imageVector = Icons.Default.LibraryMusic,
                            contentDescription = "콘티"
                        )
                    },
                    label = { Text("콘티") }
                )

                NavigationBarItem(
                    selected = currentRoute?.destination?.route == "settings",
                    onClick = { navController.navigate("settings") },
                    icon = {
                        Icon(
                            imageVector = Icons.Default.Settings,
                            contentDescription = "설정"
                        )
                    },
                    label = { Text("설정") }
                )
            }
        }
    ) { paddingValues ->
        NavHost(
            navController = navController,
            startDestination = "songs",
            modifier = Modifier.padding(paddingValues)
        ) {
            composable("songs") { SongListScreen(navController) }
            composable("setlists") { SetlistListScreen(navController) }
            composable("settings") { SettingsScreen() }
        }
    }
}
```

---

### iPad 레이아웃 (NavigationSplitView)

#### iOS 구현
```swift
NavigationSplitView {
    SidebarView(selectedTab: $selectedTab)
} detail: {
    NavigationStack(path: $navigationPath) {
        if let selectedTab = selectedTab {
            switch selectedTab {
            case .songs:
                SongListContentView()
            case .setlists:
                SetlistListContentView()
            }
        }
    }
}
```

#### Android 구현 (PermanentNavigationDrawer)
```kotlin
@Composable
fun MusiconTabletLayout() {
    var selectedTab by remember { mutableStateOf<Tab>(Tab.Songs) }
    val navController = rememberNavController()

    PermanentNavigationDrawer(
        drawerContent = {
            PermanentDrawerSheet(
                modifier = Modifier.width(240.dp)
            ) {
                Text(
                    text = "Musicon",
                    style = MaterialTheme.typography.titleLarge,
                    modifier = Modifier.padding(Spacing.lg)
                )

                NavigationDrawerItem(
                    label = { Text("곡 목록") },
                    selected = selectedTab == Tab.Songs,
                    onClick = { selectedTab = Tab.Songs },
                    icon = {
                        Icon(
                            imageVector = Icons.Default.MusicNote,
                            contentDescription = null
                        )
                    },
                    colors = NavigationDrawerItemDefaults.colors(
                        selectedContainerColor = AccentGold.copy(alpha = 0.2f),
                        selectedIconColor = AccentGold,
                        selectedTextColor = AccentGold
                    )
                )

                NavigationDrawerItem(
                    label = { Text("콘티") },
                    selected = selectedTab == Tab.Setlists,
                    onClick = { selectedTab = Tab.Setlists },
                    icon = {
                        Icon(
                            imageVector = Icons.Default.LibraryMusic,
                            contentDescription = null
                        )
                    }
                )
            }
        }
    ) {
        when (selectedTab) {
            Tab.Songs -> SongListScreen(navController)
            Tab.Setlists -> SetlistListScreen(navController)
        }
    }
}

sealed class Tab {
    object Songs : Tab()
    object Setlists : Tab()
}
```

---

## 📐 반응형 디자인

### iOS DeviceType 유틸리티
```swift
enum DeviceType {
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    static var isIPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }
}
```

### Android 구현
```kotlin
@Composable
fun rememberWindowSizeClass(): WindowSizeClass {
    val configuration = LocalConfiguration.current
    val screenWidth = configuration.screenWidthDp.dp

    return when {
        screenWidth < 600.dp -> WindowSizeClass.Compact
        screenWidth < 840.dp -> WindowSizeClass.Medium
        else -> WindowSizeClass.Expanded
    }
}

enum class WindowSizeClass {
    Compact,   // 스마트폰
    Medium,    // 폴더블, 태블릿 세로
    Expanded   // 태블릿 가로, 데스크톱
}

@Composable
fun AdaptiveLayout() {
    val windowSize = rememberWindowSizeClass()

    when (windowSize) {
        WindowSizeClass.Compact -> MusiconPhoneLayout()
        else -> MusiconTabletLayout()
    }
}
```

---

**작성일**: 2025-10-31
**버전**: v1.2 기준
