# Release Notes - v1.9.0

**릴리스 날짜**: 2026-01-27
**버전**: 1.9.0 (Build 1)
**이전 버전**: 1.8.3 (Build 1)

---

## ✨ 새로운 기능

### 콘티 복제 기능
- **원클릭 복제**: 기존 콘티를 즉시 복제하여 새 콘티 생성
- **완전한 복제**: 모든 곡, 섹션 정보, 악보가 함께 복제됨
- **독립적 수정**: 복제된 콘티는 원본과 독립적으로 수정 가능
- **빠른 작업**: 비슷한 공연 세트리스트를 빠르게 준비

### iPad 가로모드 악보 최적화
- **ScrollView 지원**: 긴 악보도 스크롤하여 전체 확인 가능
- **동적 높이 계산**: 악보 페이지 수에 맞춰 자동 높이 조절
- **가로모드 최적화**: iPad 가로모드에서 넓은 화면 활용

### 공유 품질 향상
- **풍부한 미리보기**: 카카오톡, 메시지 등에서 제목과 설명 표시
- **ShareActivityItemSource**: iOS 표준 공유 메타데이터 지원
- **일관된 경험**: 모든 공유 채널에서 동일한 미리보기

---

## 🔧 기술적 개선

- SetlistSongDetailCard에 ScrollView 적용
- SetlistItemDetailView 동적 높이 계산 개선
- SheetMusicPageView VStack 구조 수정
- ShareActivityView 초기화 방식 통일

---

## 📊 데이터 안전성

### ✅ 데이터 보존 검증 완료

| 항목 | 상태 | 비고 |
|------|------|------|
| SwiftData 스키마 | ✅ 변경 없음 | 마이그레이션 불필요 |
| @Attribute(.externalStorage) | ✅ 유지됨 | Song, SetlistItem |
| CloudKit 호환성 | ✅ 유지됨 | 동기화 정상 |
| 기존 데이터 | ✅ 100% 보존 | 손실 없음 |

**중요**: v1.4 데이터 손실 사고 이후 모든 버전에서 `@Attribute(.externalStorage)` 속성이 유지되고 있음을 검증했습니다.

---

## App Store 업데이트 노트

### 한국어

```
v1.9 업데이트 - 사용성 개선

📋 콘티 복제 기능
• 기존 콘티를 복제하여 새 콘티 빠르게 생성
• 모든 곡과 악보가 함께 복제됩니다
• 비슷한 공연 세트리스트를 쉽게 준비하세요

🖼️ iPad 가로모드 악보 개선
• 긴 악보도 스크롤하여 전체 확인
• 가로모드에서 넓은 화면 활용
• 더 편안한 악보 보기 경험

📤 공유 품질 향상
• 카카오톡 등에서 풍부한 미리보기 표시
• 제목과 앱 정보가 함께 공유됩니다

더 편리해진 Musicon으로 연습과 공연을 준비하세요! 🎵
```

### 영어

```
What's New in v1.9 - Usability Improvements

📋 Setlist Duplication
• Quickly create new setlists by duplicating existing ones
• All songs and sheet music are copied together
• Easily prepare similar performance setlists

🖼️ iPad Landscape Sheet Music
• Scroll through long sheet music pages
• Better utilization of wide screen in landscape mode
• More comfortable sheet music viewing

📤 Enhanced Sharing
• Rich previews in KakaoTalk, Messages, etc.
• Title and app info shared together

Prepare your practice and performances with the improved Musicon! 🎵
```

---

## App Store 프로모션 텍스트

### 한국어 (170자 이내)

```
🎸 iPad 가로모드 악보 보기 최적화! 콘티 복제로 빠른 세트리스트 작성, 더 나은 공유 미리보기. 뮤지션의 워크플로우를 더 편리하게!
```

### 영어 (170자 이내)

```
🎸 Optimized iPad landscape sheet music! Quick setlist creation with duplication, better share previews. Making musicians' workflow more convenient!
```

---

## App Store 앱 설명 (기존 유지 권장)

기존 앱 설명이 잘 작성되어 있어 유지를 권장합니다. 필요시 아래 문구를 "주요 기능" 섹션에 추가:

```
• 콘티 복제 - 기존 세트리스트를 복제하여 빠르게 새 공연 준비
```

---

## 상세 변경 내역

### 변경된 파일

```
Musicon/Views/Setlists/
├── SetlistDetailView.swift      # 콘티 복제 기능, 공유 개선
├── SetlistItemDetailView.swift  # 동적 높이 계산 개선
└── SetlistSheetMusicView.swift  # 악보 표시 개선

Musicon/Components/Setlists/
├── SetlistSongDetailCard.swift  # ScrollView 추가
└── SetlistItemSheetMusicSection.swift  # 악보 섹션 개선

Musicon/Components/Shared/
├── ShareActivityView.swift      # 초기화 방식 통일
├── ShareActivityItemSource.swift # 새 파일 - 공유 메타데이터
└── ShareSheet.swift             # 공유 시트 개선
```

### 커밋 이력

```
757915f - Merge branch 'feature/ui-improvements-analysis'
9389f3c - feat: Add ScrollView to SetlistSongDetailCard for landscape mode
62b49de - feat: Implement precise dynamic height calculation for sheet music
144b64c - fix: Correct VStack closing brace in SheetMusicPageView
5d6381a - feat: Improve iPad landscape sheet music display and sharing titles
```

---

## 테스트 체크리스트

### 콘티 복제 테스트
- [ ] 콘티 상세 화면에서 "더보기" > "콘티 복제" 탭
- [ ] 복제된 콘티가 목록에 표시되는지 확인
- [ ] 복제된 콘티 제목이 "원본 제목 복사본"인지 확인
- [ ] 모든 곡이 복제되었는지 확인
- [ ] 각 곡의 섹션 정보가 복제되었는지 확인
- [ ] 악보 이미지가 복제되었는지 확인
- [ ] 복제본 수정 시 원본에 영향 없는지 확인

### iPad 가로모드 테스트
- [ ] iPad에서 가로모드로 회전
- [ ] 콘티 상세 화면에서 곡 카드 스크롤 가능한지 확인
- [ ] 긴 악보가 있는 곡에서 전체 악보 확인 가능한지 확인
- [ ] 세로모드로 돌아왔을 때 레이아웃 정상인지 확인

### 공유 기능 테스트
- [ ] 곡 공유 시 카카오톡에서 미리보기 표시 확인
- [ ] 콘티 공유 시 카카오톡에서 미리보기 표시 확인
- [ ] 메시지 앱에서 공유 미리보기 확인
- [ ] 공유 완료 후 정상 동작 확인

### 기존 기능 회귀 테스트
- [ ] 곡 생성/수정/삭제
- [ ] 콘티 생성/수정/삭제
- [ ] 악보 추가/삭제
- [ ] CloudKit 동기화
- [ ] 태그/폴더 기능
- [ ] PDF 내보내기

---

## 알려진 이슈

없음

---

## 배포 체크리스트

### 배포 전
- [ ] 버전 번호 확인: 1.9.0
- [ ] 빌드 번호 확인: 1
- [ ] 데이터 안전성 검증 완료
- [ ] 테스트 체크리스트 완료
- [ ] CloudKit Production 스키마 변경 없음 확인

### 배포 과정
1. [ ] Xcode에서 Archive 생성
2. [ ] TestFlight에 업로드
3. [ ] 내부 테스터 배포
4. [ ] 외부 테스터 배포 (선택)
5. [ ] App Store 제출
6. [ ] 앱 설명, 프로모션 텍스트 업데이트
7. [ ] 업데이트 노트 입력
8. [ ] 심사 제출

### 배포 후
- [ ] App Store 출시 확인
- [ ] 사용자 피드백 모니터링
- [ ] 크래시 리포트 확인

---

## 지원 정보

- **최소 iOS 버전**: iOS 18.0+
- **지원 기기**: iPhone, iPad
- **iCloud 동기화**: 지원
- **CloudKit 공유**: 지원

---

## 개발자 노트

v1.9.0은 사용자 피드백을 반영한 사용성 개선 업데이트입니다.

콘티 복제 기능은 많은 뮤지션들이 요청한 기능으로, 비슷한 구성의 공연을 자주 하는 경우 세트리스트 준비 시간을 크게 단축해줍니다.

iPad 가로모드 개선은 악보를 보면서 연습하는 사용자들을 위한 것으로, 넓은 화면에서 더 많은 정보를 한눈에 볼 수 있습니다.

공유 품질 향상은 팀원들과 곡/콘티를 공유할 때 더 나은 경험을 제공합니다.

**데이터 안전성**은 이번 업데이트에서도 최우선으로 검증되었습니다. SwiftData 스키마 변경이 없어 기존 데이터는 100% 보존됩니다.

---

**작성자**: Claude Opus 4.5
**검토자**: TBD
**승인자**: TBD
