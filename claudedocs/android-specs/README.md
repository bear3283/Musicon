# Musicon - Android 개발 가이드

이 문서들은 iOS 앱 **Musicon v1.2**를 Android로 이식하기 위한 완전한 개발 가이드입니다.

## 📚 문서 목록

### [01. 프로젝트 개요](01-project-overview.md)
- 앱 개요 및 핵심 기능
- Android 개발 요구사항
- 권장 기술 스택
- 프로젝트 구조
- iOS ↔ Android 기술 매핑

### [02. 데이터 모델](02-data-models.md)
- 데이터베이스 스키마 (ER 다이어그램)
- 모든 엔티티의 iOS vs Android 구현
  - Song (곡)
  - SongSection (곡 구조)
  - Setlist (콘티)
  - SetlistItem (콘티 항목)
  - SetlistItemSection (콘티 곡 구조)
  - CustomSectionType (사용자 정의 섹션)
- Room Database 구성
- 데이터 검증 로직

### [03. UI/UX 사양](03-ui-specifications.md)
- 디자인 시스템 (색상, 타이포그래피, 간격)
- 공통 컴포넌트 (Badge, SectionChip, IconButton, Card)
- 화면 구조 (iPhone / iPad 레이아웃)
- 반응형 디자인 구현
- Material Design 3 적용

### [04. 기능 명세](04-feature-specifications.md)
- **곡 관리**
  - 곡 목록 화면
  - 곡 상세 화면
  - 곡 구조 편집 (Drag & Drop)
- **콘티 관리**
  - 콘티 목록 화면
  - 콘티 상세 화면
  - URL 자동 감지 및 링크 변환
- **설정 화면**
  - 커스텀 섹션 타입 관리

### [05. 고급 기능](05-advanced-features.md)
- **PDF 생성 및 공유**
  - iText7 사용법
  - 표지 페이지 생성
  - 악보 이미지 배치
  - 공유 Intent
- **다국어 지원 (Localization)**
  - 한국어 / 영어
  - strings.xml 구조
  - 타입 세이프한 접근
- **이미지 처리**
  - 갤러리 / 카메라
  - 이미지 압축 및 저장

### [06. 데이터 동기화](06-data-synchronization.md)
- **클라우드 동기화 전략**
  - 옵션 1: Firebase Firestore + Cloud Storage (권장)
  - 옵션 2: Google Drive API
  - 옵션 3: 자체 백엔드 (REST API)
- 동기화 UX 권장사항
  - 자동 동기화 (백그라운드)
  - 수동 동기화 (Pull to Refresh)
  - 동기화 상태 표시
  - 충돌 해결 UI
- 인증 및 보안 (Firebase Authentication)

---

## 🚀 빠른 시작

### 1. 프로젝트 생성
```bash
# Android Studio에서 새 프로젝트 생성
# Empty Compose Activity 선택
# 패키지명: com.yourcompany.musicon
# Minimum SDK: API 26 (Android 8.0)
```

### 2. 의존성 추가 (build.gradle)
```gradle
plugins {
    id 'com.android.application'
    id 'org.jetbrains.kotlin.android'
    id 'com.google.devtools.ksp'
    id 'com.google.dagger.hilt.android'
    id 'com.google.gms.google-services'  // Firebase
}

dependencies {
    // Compose
    implementation platform('androidx.compose:compose-bom:2024.01.00')
    implementation 'androidx.compose.ui:ui'
    implementation 'androidx.compose.material3:material3'
    implementation 'androidx.compose.ui:ui-tooling-preview'
    implementation 'androidx.navigation:navigation-compose:2.7.6'

    // Room
    implementation 'androidx.room:room-runtime:2.6.1'
    implementation 'androidx.room:room-ktx:2.6.1'
    ksp 'androidx.room:room-compiler:2.6.1'

    // Hilt
    implementation 'com.google.dagger:hilt-android:2.50'
    ksp 'com.google.dagger:hilt-compiler:2.50'
    implementation 'androidx.hilt:hilt-navigation-compose:1.1.0'

    // Coroutines
    implementation 'org.jetbrains.kotlinx:kotlinx-coroutines-android:1.7.3'

    // Firebase
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
    implementation 'com.google.firebase:firebase-firestore-ktx'
    implementation 'com.google.firebase:firebase-storage-ktx'
    implementation 'com.google.firebase:firebase-auth-ktx'

    // Image
    implementation 'io.coil-kt:coil-compose:2.5.0'

    // PDF
    implementation 'com.itextpdf:kernel:7.2.5'
    implementation 'com.itextpdf:layout:7.2.5'

    // WorkManager
    implementation 'androidx.work:work-runtime-ktx:2.9.0'
}
```

### 3. 프로젝트 구조 생성
```bash
com.yourcompany.musicon/
├── data/
│   ├── local/
│   │   ├── dao/
│   │   ├── entity/
│   │   └── database/
│   ├── remote/
│   └── repository/
├── domain/
│   ├── model/
│   └── usecase/
├── ui/
│   ├── theme/
│   ├── navigation/
│   ├── screens/
│   └── components/
├── util/
└── MusiconApplication.kt
```

### 4. 핵심 파일부터 구현
1. **데이터 모델**: `domain/model/` → `data/local/entity/`
2. **데이터베이스**: `MusiconDatabase.kt`, DAO 인터페이스
3. **디자인 시스템**: `ui/theme/` (Color, Typography, Spacing)
4. **화면**: `ui/screens/` (SongListScreen → SongDetailScreen)
5. **동기화**: `data/repository/SyncRepository.kt`

---

## 📖 추가 리소스

### iOS 앱 구조 이해
- iOS 앱의 모든 로직과 UI는 `Musicon/` 디렉토리에 있음
- SwiftUI + SwiftData 기반 MVVM 패턴
- CloudKit 자동 동기화

### 개발 우선순위
1. **Phase 1**: 로컬 데이터베이스 + 기본 UI (오프라인 작동)
2. **Phase 2**: 클라우드 동기화 추가
3. **Phase 3**: PDF 생성 및 공유
4. **Phase 4**: 고급 기능 (커스텀 섹션, Drag & Drop)

### 테스트 전략
- **Unit Tests**: Repository, UseCase 로직
- **UI Tests**: Compose 화면 테스트
- **Integration Tests**: Room + 동기화 흐름

---

## 💡 개발 팁

### SwiftUI → Jetpack Compose 변환
| SwiftUI | Jetpack Compose |
|---------|-----------------|
| `VStack` | `Column` |
| `HStack` | `Row` |
| `List` | `LazyColumn` |
| `ForEach` | `items()` |
| `@State` | `remember { mutableStateOf() }` |
| `@Published` | `StateFlow` / `LiveData` |
| `.sheet()` | `ModalBottomSheet` |
| `.alert()` | `AlertDialog` |

### 디버깅 도구
- **Room Database Inspector**: Android Studio → View → Tool Windows → App Inspection
- **Firestore Debugger**: Firebase Console
- **Layout Inspector**: Compose UI 계층 구조 확인

### 성능 최적화
- `LazyColumn`의 `key` 파라미터 사용 (재구성 최적화)
- 이미지 캐싱 (Coil 라이브러리)
- WorkManager로 백그라운드 동기화

---

## 📞 문의

이 문서에 대한 질문이나 피드백이 있으시면 이슈를 생성해주세요.

**작성일**: 2025-10-31
**iOS 버전**: v1.2
**대상 Android SDK**: API 26+ (Android 8.0+)
