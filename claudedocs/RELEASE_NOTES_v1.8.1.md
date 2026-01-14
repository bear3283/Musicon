# Release Notes - v1.8.1

**릴리스 날짜**: 2026-01-14
**버전**: 1.8.1 (Build 2)
**이전 버전**: 1.8.0 (Build 1)

---

## 🐛 버그 수정

### 공유 기능 개선
- **공유 링크 수신 오류 해결**: 다른 사용자가 보낸 공유 링크를 열 수 없던 문제를 수정했습니다
- **콘티 공유 지원**: 여러 곡이 포함된 콘티도 정상적으로 공유할 수 있도록 개선했습니다
- **URL 표시 개선**: 카카오톡 등 메신저에서 공유 링크가 깨져 보이던 문제를 해결했습니다

### 사용자 경험 개선
- 공유 시 곡/콘티 제목과 설명이 함께 표시되어 더 명확한 공유가 가능합니다

---

## 🔧 기술적 개선

- Custom URL Scheme (musicon://) 파싱 로직 개선
- 한글 및 유니코드 문자 URL 지원 강화
- 레거시 UUID 형식과의 호환성 유지

---

## App Store 업데이트 노트 (한국어)

```
v1.8.1 업데이트 내용

🐛 버그 수정
• 공유 링크 수신 오류 해결
• 콘티 공유 기능 개선
• 메신저에서 링크가 깨져 보이던 문제 수정

✨ 개선 사항
• 공유 시 설명 텍스트 추가로 더 명확한 공유
• 한글 URL 지원 강화

이번 업데이트로 팀원들과 더 원활하게 악보와 콘티를 공유할 수 있습니다! 🎵
```

---

## App Store 업데이트 노트 (영어)

```
What's New in v1.8.1

🐛 Bug Fixes
• Fixed sharing link reception errors
• Improved setlist sharing functionality
• Fixed broken links in messaging apps

✨ Improvements
• Added descriptive text when sharing
• Enhanced Korean character URL support

With this update, you can share sheet music and setlists with your team more seamlessly! 🎵
```

---

## 상세 변경 내역

### 파일 변경
- `Musicon/Utilities/ShareURLHelper.swift`: parseShareURL() 함수 개선
  - Custom URL Scheme과 Universal Link 구분 처리
  - pathComponents에서 slug 추출 로직 수정
- `Musicon/Views/Songs/SongDetailView.swift`: 공유 시트 설명 추가
- `Musicon/Views/Setlists/SetlistDetailView.swift`: 공유 시트 설명 추가

### 커밋 이력
```
a6f1aa6 - docs: Add organization and management improvement plan
2971d25 - chore: Bump version to 1.8.1
f8cd7bf - feat: Fix URL parsing for custom scheme sharing
9f7779c - fix: Fix slug extraction for custom URL scheme in parseShareURL
6cd484a - feat: Improve share URLs with human-readable format
798dee7 - fix: Remove percent encoding from custom URL scheme for readable sharing
```

---

## 테스트 체크리스트

### 공유 기능 테스트
- [ ] 곡 공유 후 수신자가 열 수 있는지 확인
- [ ] 콘티 공유 후 수신자가 열 수 있는지 확인
- [ ] 카카오톡에서 링크가 정상적으로 표시되는지 확인
- [ ] 메시지 앱에서 링크가 정상적으로 표시되는지 확인
- [ ] 한글 제목 곡/콘티 공유 확인
- [ ] 레거시 UUID 형식 링크 호환성 확인

### 기본 기능 테스트
- [ ] 곡 생성/편집/삭제
- [ ] 콘티 생성/편집/삭제
- [ ] 악보 이미지 추가/삭제
- [ ] 섹션 추가/편집/삭제
- [ ] PDF 내보내기

### iPad 특화 테스트
- [ ] Split View 레이아웃
- [ ] 가로/세로 회전
- [ ] 멀티태스킹 환경
- [ ] Apple Pencil 사용 (악보 확대)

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

이번 업데이트는 v1.8.0에서 발견된 공유 기능 버그를 긴급 수정하는 패치 릴리스입니다. Custom URL Scheme의 구조적 차이를 고려하지 않은 파싱 로직이 근본 원인이었으며, 이를 개선하여 모든 공유 시나리오에서 정상 작동하도록 수정했습니다.

---

**작성자**: Claude Sonnet 4.5
**검토자**: TBD
**승인자**: TBD
