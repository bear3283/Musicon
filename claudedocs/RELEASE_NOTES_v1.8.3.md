# Release Notes - v1.8.3

**릴리스 날짜**: 2026-01-27
**버전**: 1.8.3 (Build 1)
**이전 버전**: 1.8.2 (Build 3)

---

## ✨ 새로운 기능

### 태그 시스템 (Phase 1)
- **태그 생성 및 관리**: 곡과 콘티를 분류할 수 있는 태그 시스템 추가
- **색상 커스터마이징**: 12가지 프리셋 색상으로 태그 구분
- **스마트 필터링**: AND/OR 모드로 태그 기반 필터링
- **사용 빈도 추적**: 자주 사용하는 태그를 상단에 표시

### 폴더 시스템 (Phase 2)
- **폴더 구조**: 곡과 콘티를 폴더로 정리
- **2단계 중첩**: 상위/하위 폴더로 계층적 관리
- **아이콘 및 색상**: 12가지 아이콘과 색상으로 폴더 커스터마이징
- **드래그 앤 드롭**: iPad에서 직관적인 폴더 이동 (향후 지원 예정)

### 정렬 및 즐겨찾기 (Phase 3)
- **다양한 정렬 옵션**: 최신순, 제목순, 템포순, 공연일순 등
- **즐겨찾기**: 스와이프로 빠르게 즐겨찾기 추가/제거
- **즐겨찾기 필터**: 즐겨찾기만 모아보기

### 통계 대시보드 (Phase 4)
- **요약 카드**: 전체 곡, 콘티, 태그, 즐겨찾기 수 한눈에 확인
- **곡 분석**: 템포 범위, 코드 분포, 박자 분포
- **콘티 분석**: 평균 곡 수, 예정된 공연
- **인기 태그**: 가장 많이 사용되는 태그 TOP 5
- **최근 활동**: 최근 수정된 곡과 콘티

---

## 🔧 기술적 개선

- SwiftData 스키마에 Tag, Folder 모델 추가
- CloudKit 호환 관계 설정 (옵셔널 + nullify)
- Swift Charts를 활용한 시각화
- 접근성 레이블 완전 지원

---

## App Store 업데이트 노트 (한국어)

```
v1.8.3 업데이트 - 정리 기능 대폭 강화!

🏷️ 태그 시스템
• 곡과 콘티에 태그를 추가하여 분류
• 12가지 색상으로 태그 구분
• AND/OR 모드로 스마트 필터링

📁 폴더 시스템
• 폴더로 곡과 콘티를 깔끔하게 정리
• 2단계 중첩 폴더 지원
• 아이콘과 색상으로 폴더 커스터마이징

⭐ 정렬 및 즐겨찾기
• 최신순, 제목순, 템포순 등 다양한 정렬
• 스와이프로 즐겨찾기 추가/제거
• 즐겨찾기만 모아보기

📊 통계 대시보드
• 라이브러리 현황을 한눈에 파악
• 템포, 코드, 박자 분석
• 인기 태그 및 최근 활동 확인

더 체계적인 음악 라이브러리 관리를 경험해보세요! 🎶
```

---

## App Store 업데이트 노트 (영어)

```
What's New in v1.8.3 - Enhanced Organization!

🏷️ Tag System
• Add tags to categorize songs and setlists
• 12 preset colors for visual distinction
• Smart filtering with AND/OR modes

📁 Folder System
• Organize songs and setlists into folders
• Support for 2-level nested folders
• Customize with icons and colors

⭐ Sort & Favorites
• Multiple sort options: newest, title, tempo, etc.
• Swipe to add/remove favorites
• Filter to show favorites only

📊 Statistics Dashboard
• Library overview at a glance
• Tempo, key, and time signature analysis
• Top tags and recent activity

Experience better organized music library management! 🎶
```

---

## 상세 변경 내역

### 새로 추가된 파일
```
Musicon/Models/
├── Tag.swift                    # 태그 모델
├── Folder.swift                 # 폴더 모델
└── Enums/SortOption.swift       # 정렬 옵션

Musicon/Components/Shared/
├── TagChip.swift                # 태그 칩 UI
├── TagFilterView.swift          # 태그 필터 UI
├── TagSelectionSheet.swift      # 태그 선택 시트
├── FolderChip.swift             # 폴더 칩 UI
└── FolderSelectionSheet.swift   # 폴더 선택 시트

Musicon/Views/Settings/
├── TagManagementView.swift      # 태그 관리
├── AddTagView.swift             # 태그 추가/수정
├── FolderManagementView.swift   # 폴더 관리
├── AddFolderView.swift          # 폴더 추가/수정
└── StatisticsView.swift         # 통계 대시보드
```

### 수정된 파일
- `Song.swift`: tags, folder, isFavorite 속성 추가
- `Setlist.swift`: tags, folder, isFavorite 속성 추가
- `ValidationError.swift`: 태그/폴더 유효성 검사 오류 추가
- `LocalizedString.swift`: 새 기능 문자열 키 추가
- `SongListView.swift`: 정렬, 필터, 즐겨찾기 기능 통합
- `SetlistListView.swift`: 정렬, 필터, 즐겨찾기 기능 통합
- `SongInfoSection.swift`: 태그/폴더 선택 UI 추가
- `SetlistInfoSection.swift`: 태그/폴더 선택 UI 추가
- `SettingsView.swift`: 새 관리 메뉴 링크 추가
- `Localizable.strings` (EN/KO): 92줄 추가

### 커밋 이력
```
5f56ce5 - fix: Remove duplicate .localized call in FolderManagementView
a98cf10 - feat: Add organization and management features
2f00b3c - feat: Add essential workflow improvements
```

---

## 테스트 체크리스트

### 태그 시스템 테스트
- [ ] 태그 생성 (이름, 색상)
- [ ] 태그 수정
- [ ] 태그 삭제 (사용 중인 태그 포함)
- [ ] 곡에 태그 추가/제거
- [ ] 콘티에 태그 추가/제거
- [ ] 태그 AND 필터링
- [ ] 태그 OR 필터링

### 폴더 시스템 테스트
- [ ] 폴더 생성 (이름, 아이콘, 색상)
- [ ] 하위 폴더 생성 (2단계까지)
- [ ] 폴더 수정
- [ ] 폴더 삭제 (내용물 보존 확인)
- [ ] 곡을 폴더에 할당
- [ ] 콘티를 폴더에 할당
- [ ] 순환 참조 방지 테스트

### 정렬 및 즐겨찾기 테스트
- [ ] 곡 정렬 (모든 옵션)
- [ ] 콘티 정렬 (모든 옵션)
- [ ] 즐겨찾기 추가 (스와이프)
- [ ] 즐겨찾기 제거 (스와이프)
- [ ] 즐겨찾기 필터 토글

### 통계 대시보드 테스트
- [ ] 요약 카드 숫자 정확성
- [ ] 템포 범위 표시
- [ ] 코드 분포 차트
- [ ] 박자 분포
- [ ] 인기 태그 표시
- [ ] 최근 활동 표시

### CloudKit 동기화 테스트
- [ ] 새 태그 동기화 (iPhone ↔ iPad)
- [ ] 태그 수정 동기화
- [ ] 폴더 동기화 (중첩 폴더 포함)
- [ ] 즐겨찾기 상태 동기화
- [ ] 기존 데이터 마이그레이션 (업데이트 시)

### iPad 특화 테스트
- [ ] Split View 레이아웃
- [ ] 가로/세로 회전
- [ ] 태그/폴더 관리 UI 적응

---

## 알려진 이슈

### 경미한 이슈
- 폴더의 self-reference 관계가 CloudKit에서 동기화 지연될 수 있음

### 향후 개선 예정
- 폴더 기반 필터링 추가
- 정렬 설정 영구 저장 (UserDefaults)
- iPad에서 드래그 앤 드롭으로 폴더 이동

---

## 다음 버전 계획

### v1.9.0 (예정)
- 악보 주석 시스템 완성
- 폴더 기반 필터링
- 통계 대시보드 확장 (월별 추이 차트)

---

## 지원 정보

- **최소 iOS 버전**: iOS 18.0+
- **지원 기기**: iPhone, iPad
- **iCloud 동기화**: 지원
- **CloudKit 공유**: 지원

---

## 개발자 노트

v1.8.3은 사용자들이 오랫동안 요청했던 정리 기능을 대폭 강화한 버전입니다.
태그와 폴더 시스템을 통해 수백 곡의 라이브러리도 체계적으로 관리할 수 있습니다.
즐겨찾기와 다양한 정렬 옵션으로 자주 사용하는 곡을 빠르게 찾을 수 있으며,
통계 대시보드에서 라이브러리 현황을 한눈에 파악할 수 있습니다.

모든 새 기능은 CloudKit과 호환되어 여러 기기 간 원활한 동기화가 가능합니다.

---

**작성자**: Claude Opus 4.5
**검토자**: TBD
**승인자**: TBD
