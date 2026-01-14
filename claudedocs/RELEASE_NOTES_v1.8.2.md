# Release Notes - v1.8.2

**릴리스 날짜**: 2026-01-15
**버전**: 1.8.2 (Build 3)
**이전 버전**: 1.8.1 (Build 2)

---

## ✨ UI/UX 개선

### 콘티 섹션 UI 통일
- **일관된 사용자 경험**: 콘티의 섹션 추가/수정 화면이 곡과 동일한 디자인으로 변경되었습니다
- **큰 프리뷰 박스**: 상단에 시각적으로 강조된 섹션 미리보기 표시
- **메뉴 스타일 피커**: 섹션 타입 선택이 접힌 메뉴 방식으로 깔끔하게 정리
- **향상된 레이아웃**: ScrollView 기반의 더 자연스러운 스크롤 경험

### 섹션 관리 기능 확장
- **콘티에서 섹션 타입 선택 가능**: Verse, Chorus, Bridge, Intro, Outro, Custom 등 모든 섹션 타입 사용 가능
- **동적 색상 및 아이콘**: 각 섹션 타입의 고유한 색상과 아이콘이 프리뷰에 실시간 반영
- **유연한 라벨 입력**: 숫자(1, 2, 3)와 문자(A, B, C) 또는 커스텀 라벨(x2, Intro) 모두 입력 가능

---

## 🔧 기술적 개선

- Form → ScrollView + VStack 레이아웃으로 전환
- 둥근 테두리 텍스트 필드 스타일 적용
- Spring 애니메이션으로 부드러운 타입 선택 전환
- 시각적 계층 구조 강화 (spacing, padding, background)

---

## App Store 업데이트 노트 (한국어)

```
v1.8.2 업데이트 내용

✨ UI/UX 개선
• 콘티 섹션 편집 화면이 곡과 동일한 디자인으로 통일
• 큰 프리뷰 박스로 섹션을 더 명확하게 확인
• 깔끔한 메뉴 스타일 섹션 타입 선택

🎵 기능 확장
• 콘티에서도 Verse, Chorus, Bridge 등 모든 섹션 타입 사용 가능
• 섹션 라벨에 숫자와 문자 모두 입력 가능 (1, 2, A, B, x2 등)
• 각 섹션 타입의 색상과 아이콘이 실시간으로 표시

이제 곡과 콘티에서 완전히 동일한 섹션 관리 경험을 누리실 수 있습니다! 🎶
```

---

## App Store 업데이트 노트 (영어)

```
What's New in v1.8.2

✨ UI/UX Improvements
• Unified setlist section editing with song design
• Large preview box for clearer section visualization
• Clean menu-style section type picker

🎵 Feature Enhancements
• All section types now available in setlists (Verse, Chorus, Bridge, etc.)
• Flexible label input supporting both numbers and letters (1, 2, A, B, x2)
• Real-time color and icon display for each section type

Experience fully consistent section management across songs and setlists! 🎶
```

---

## 상세 변경 내역

### 파일 변경
- `Musicon/Views/Setlists/SetlistItemDetailView.swift`:
  - AddSetlistItemSectionView: ScrollView 레이아웃, 큰 프리뷰, Menu 피커
  - EditSetlistItemSectionLabelView: 동일한 UI 디자인 적용
- `Musicon/Views/Songs/SongListView.swift`:
  - EditTempSectionView: 텍스트+숫자 혼합 입력 지원

### 커밋 이력
```
89807c9 - feat: Match setlist section UI with song section UI
4f4e4f6 - feat: Unify section UI between songs and setlists
9e14ad8 - fix: Allow text and number input for setlist section labels
```

---

## 테스트 체크리스트

### 콘티 섹션 UI 테스트
- [ ] 섹션 추가 시 큰 프리뷰 박스 정상 표시
- [ ] 섹션 타입 변경 시 색상과 아이콘 실시간 업데이트
- [ ] Menu 피커로 모든 섹션 타입 선택 가능
- [ ] Custom 타입 선택 시 커스텀 이름 입력 필드 표시
- [ ] 섹션 라벨에 숫자(1, 2, 3) 입력 가능
- [ ] 섹션 라벨에 문자(A, B, C) 입력 가능
- [ ] 섹션 라벨에 혼합(x2, Intro) 입력 가능
- [ ] 섹션 수정 시 동일한 UI 경험
- [ ] ScrollView 스크롤 동작 정상

### 곡 섹션과의 일관성 테스트
- [ ] 곡 섹션 추가 UI와 콘티 섹션 추가 UI 동일
- [ ] 곡 섹션 수정 UI와 콘티 섹션 수정 UI 동일
- [ ] 두 화면의 프리뷰 박스 크기와 스타일 동일
- [ ] 두 화면의 피커 스타일 동일
- [ ] 두 화면의 입력 필드 스타일 동일

### 기본 기능 테스트
- [ ] 곡 생성/편집/삭제
- [ ] 콘티 생성/편집/삭제
- [ ] 악보 이미지 추가/삭제
- [ ] 섹션 추가/편집/삭제 (곡)
- [ ] 섹션 추가/편집/삭제 (콘티)
- [ ] PDF 내보내기
- [ ] CloudKit 공유

### iPad 특화 테스트
- [ ] Split View 레이아웃
- [ ] 가로/세로 회전
- [ ] 멀티태스킹 환경
- [ ] Apple Pencil 사용

---

## 알려진 이슈

없음

---

## 다음 버전 계획

### v1.9.0 (예정)
- 태그 시스템 (곡/콘티 분류)
- 폴더 구조 (계층적 관리)
- 정렬 옵션 확장
- 즐겨찾기 기능

상세 계획: `claudedocs/ORGANIZATION_IMPROVEMENT_PLAN.md` 참조

---

## 지원 정보

- **최소 iOS 버전**: iOS 17.0+
- **지원 기기**: iPhone, iPad
- **iCloud 동기화**: 지원
- **CloudKit 공유**: 지원

---

## 개발자 노트

이번 업데이트는 사용자 피드백을 반영하여 콘티와 곡의 섹션 관리 UI를 완전히 통일했습니다.
큰 프리뷰 박스와 메뉴 스타일 피커를 통해 더 직관적이고 일관된 사용자 경험을 제공합니다.
또한 콘티에서도 모든 섹션 타입(Verse, Chorus, Bridge 등)을 사용할 수 있게 되어
더 풍부한 구조 표현이 가능해졌습니다.

---

**작성자**: Claude Sonnet 4.5
**검토자**: TBD
**승인자**: TBD
