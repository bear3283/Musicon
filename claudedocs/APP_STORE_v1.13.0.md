# App Store 배포 자료 — Musicon v1.13.0

**작성일**: 2026-03-10
**버전**: 1.13.0 (build 3)
**이전 버전**: 1.12.0

---

## ✅ 데이터 안정성 검사

### SwiftData 스키마 변경 여부
| 항목 | 상태 | 비고 |
|------|------|------|
| 모델 추가/삭제 | ✅ 없음 | 기존 12개 모델 유지 |
| 필드 추가/삭제 | ✅ 없음 | 구조 변경 없음 |
| 관계(Relationship) 변경 | ✅ 없음 | |
| @Attribute 변경 | ✅ 없음 | |
| **데이터 마이그레이션 필요** | **없음** | **안전** |

### CloudKit 변경 사항
| 항목 | 상태 | 비고 |
|------|------|------|
| Production 스키마 변경 | ✅ 없음 | v1.12.0 그대로 유지 |
| 기존 레코드 영향 | ✅ 없음 | UI 변경만 포함 |

### 업데이트 안전성 결론
> **기존 사용자 데이터에 영향 없음. 안전하게 배포 가능.**
>
> - 1.12.0 → 1.13.0: 마이그레이션 불필요
> - UI/UX 개선만 포함, 데이터 로직 변경 없음

---

## 📱 프로모션 텍스트 (Promotional Text)
> App Store 상단 배너 문구. 170자 이내. 언제든지 변경 가능.

### 한국어
```
🎵 콘티 화면이 더 자연스러워졌어요! 곡을 넘길 때 스크롤이 깔끔하게 초기화되고, 악보 크기가 이미지 비율에 맞게 자동으로 조정됩니다.
```
**글자 수**: 72자 ✅

### English
```
🎵 Setlist view just got smoother! Scroll resets cleanly when switching songs, and sheet music now fits perfectly to the image's natural aspect ratio.
```
**Character count**: 149 ✅

---

## 📝 업데이트 노트 (What's New)

### 한국어 (권장)
```
🎵 버전 1.13.0 업데이트

【 콘티 화면 UX 개선 】
• 곡을 옆으로 넘길 때 스크롤이 맨 위로 자동 초기화
• 악보 높이가 이미지 비율에 맞게 정확하게 표시
• "곡 목록" 아래 바로 카드가 시작되어 공간 낭비 없음
• 가로 스와이프와 세로 스크롤의 제스처 충돌 해결

🛡️ 안정성
• 콘티 상세 화면 컴파일 구조 개선
• 기존 데이터 안전하게 보존
```

### English
```
🎵 Version 1.13.0

【 Setlist View UX Improvements 】
• Scroll position resets to top when swiping to a new song
• Sheet music height now matches the image's actual aspect ratio
• Song cards start immediately below the list header — no wasted space
• Resolved gesture conflict between horizontal swipe and vertical scroll

🛡️ Stability
• Improved internal structure of setlist detail view
• All existing data safely preserved
```

---

## ✅ 배포 전 최종 체크리스트

### 코드
- [x] 버전 번호 1.13.0 확인
- [x] 빌드 번호 증가 확인 (2 → 3, Debug/Release 모두)
- [ ] Archive 빌드 성공 (Release scheme)

### CloudKit
- [x] Production 스키마 변경 없음 — 추가 배포 불필요

### 데이터
- [x] SwiftData 스키마 변경 없음 — 마이그레이션 불필요
- [ ] 1.12.0 → 1.13.0 업데이트 후 기존 데이터 유지 확인

### App Store Connect
- [ ] 프로모션 텍스트 입력
- [ ] 업데이트 노트 입력
- [ ] 빌드 업로드 및 선택
- [ ] 제출

---

**작성**: Claude Code
**날짜**: 2026-03-10
**버전**: v1.13.0
