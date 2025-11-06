# Musicon - Android 개발 가이드: 프로젝트 개요

## 📱 앱 개요

**Musicon**은 음악가를 위한 곡 관리 및 콘티(Setlist) 제작 애플리케이션입니다.

### 핵심 기능
1. **곡 관리 (Song Management)**
   - 곡 제목, 키, 템포, 박자 관리
   - 곡 구조 (Verse, Chorus, Bridge 등) 시각적 표현
   - 악보 이미지 첨부 (최대 10장)
   - 메모 및 검색 기능

2. **콘티 관리 (Setlist Management)**
   - 공연용 곡 순서 구성
   - 곡별 독립적인 키/템포 조정
   - 공연일자 및 메모 관리
   - PDF 악보 공유 기능

3. **데이터 동기화**
   - iCloud 자동 동기화 (iOS)
   - Android에서는 Google Drive 또는 자체 백엔드 고려

4. **다국어 지원**
   - 한국어 / 영어
   - 타입 세이프한 지역화 시스템

5. **반응형 디자인**
   - iPhone: 탭 기반 네비게이션
   - iPad: Split View 레이아웃
   - Android: Material Design 3 적용 권장

---

## 🎯 개발 목표

### Android 앱 요구사항
- **최소 SDK 버전**: API 26 (Android 8.0) 이상
- **타겟 SDK 버전**: API 34 (Android 14)
- **개발 언어**: Kotlin
- **아키텍처**: MVVM + Repository Pattern
- **UI 프레임워크**: Jetpack Compose
- **데이터베이스**: Room (SQLite 기반)
- **동기화**: WorkManager + Cloud Storage API

### 핵심 라이브러리 권장사항
```gradle
// Jetpack Compose
androidx.compose.ui:ui
androidx.compose.material3:material3
androidx.navigation:navigation-compose

// Room Database
androidx.room:room-runtime
androidx.room:room-ktx

// ViewModel & LiveData
androidx.lifecycle:lifecycle-viewmodel-compose
androidx.lifecycle:lifecycle-runtime-compose

// Coroutines
org.jetbrains.kotlinx:kotlinx-coroutines-android

// Image Handling
io.coil-kt:coil-compose

// PDF Generation
com.itextpdf:itext7-core

// Dependency Injection
com.google.dagger:hilt-android
```

---

## 📂 권장 프로젝트 구조

```
com.yourcompany.musicon/
├── data/
│   ├── local/
│   │   ├── dao/
│   │   │   ├── SongDao.kt
│   │   │   ├── SetlistDao.kt
│   │   │   └── CustomSectionTypeDao.kt
│   │   ├── entity/
│   │   │   ├── SongEntity.kt
│   │   │   ├── SetlistEntity.kt
│   │   │   ├── SongSectionEntity.kt
│   │   │   └── SetlistItemEntity.kt
│   │   └── database/
│   │       └── MusiconDatabase.kt
│   ├── remote/
│   │   └── (클라우드 동기화 API)
│   └── repository/
│       ├── SongRepository.kt
│       └── SetlistRepository.kt
├── domain/
│   ├── model/
│   │   ├── Song.kt
│   │   ├── Setlist.kt
│   │   └── SectionType.kt
│   └── usecase/
│       ├── GetSongsUseCase.kt
│       └── CreateSetlistUseCase.kt
├── ui/
│   ├── theme/
│   │   ├── Color.kt
│   │   ├── Typography.kt
│   │   └── Theme.kt
│   ├── navigation/
│   │   └── MusiconNavGraph.kt
│   ├── screens/
│   │   ├── songs/
│   │   │   ├── SongListScreen.kt
│   │   │   └── SongDetailScreen.kt
│   │   ├── setlists/
│   │   │   ├── SetlistListScreen.kt
│   │   │   └── SetlistDetailScreen.kt
│   │   └── settings/
│   │       └── SettingsScreen.kt
│   └── components/
│       ├── SongCard.kt
│       ├── SectionChip.kt
│       └── SheetMusicViewer.kt
├── util/
│   ├── LocalizationHelper.kt
│   ├── LinkDetector.kt
│   └── PdfExporter.kt
└── MusiconApplication.kt
```

---

## 🔄 iOS vs Android 기술 매핑

| iOS 기술 | Android 대응 |
|---------|------------|
| SwiftUI | Jetpack Compose |
| SwiftData | Room Database |
| CloudKit | Firebase / Google Drive API |
| @Published | StateFlow / LiveData |
| @State | remember / mutableStateOf |
| NavigationStack | NavController |
| List | LazyColumn |
| TabView | BottomNavigation / NavigationBar |
| .sheet() | ModalBottomSheet / Dialog |
| @Environment | CompositionLocal / Hilt DI |

---

## 📋 다음 단계

1. **데이터 모델 검토** → `02-data-models.md`
2. **UI/UX 사양** → `03-ui-specifications.md`
3. **기능 명세** → `04-feature-specifications.md`
4. **API 및 데이터 흐름** → `05-data-flow.md`

---

**작성일**: 2025-10-31
**버전**: v1.2 기준
