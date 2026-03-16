# App Store 배포 자료 — Musicon v1.14.0

**작성일**: 2026-03-13
**버전**: 1.14.0 (build 4)
**이전 버전**: 1.13.0 (build 3)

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
| Production 스키마 변경 | ✅ 없음 | v1.13.0 그대로 유지 |
| 기존 레코드 영향 | ✅ 없음 | UI 변경만 포함 |

### 업데이트 안전성 결론
> **기존 사용자 데이터에 영향 없음. 안전하게 배포 가능.**
>
> - 1.13.0 → 1.14.0: 마이그레이션 불필요
> - UI 버그 수정만 포함, 데이터 로직 변경 없음

---

## 🐛 수정된 버그

### iPad 악보보기 세로 모드 — 헤더 겹침 수정
- **문제**: iPad 세로 모드에서 곡 정보(제목, 키, BPM) 및 섹션 구조(V→C→B)가 악보 이미지 위에 오버레이되어 악보 상단이 가려짐
- **원인**: `isPortrait && !isIPad` 조건으로 iPad가 overlay 분기 처리되고, `showHeader || isPortrait` 조건으로 헤더가 강제 표시됨
- **수정**: `if isPortrait`으로 변경 — iPhone/iPad 모두 세로 모드에서 VStack 레이아웃 적용
- **결과**:
  - 세로 모드: 헤더가 악보 위 별도 영역에 고정 표시 (겹침 없음)
  - 가로 모드: 기존과 동일하게 탭 시 헤더 표시/숨김 유지

**변경 파일**: `Musicon/Views/Setlists/SetlistSheetMusicView.swift`

---

## 📱 프로모션 텍스트 (Promotional Text)
> 170자 이내. App Store 상단 배너. 언제든지 변경 가능.

### 한국어
```
🎵 iPad 악보보기가 더 편해졌어요! 세로 모드에서 곡 정보가 악보를 가리지 않고, 악보를 온전히 볼 수 있습니다.
```
**글자 수**: 57자 ✅

### English
```
🎵 iPad sheet music view improved! In portrait mode, song info no longer overlaps your sheet music — see every note clearly.
```
**Character count**: 122 ✅

---

## 📝 업데이트 노트 (What's New)

### 한국어
```
🎵 버전 1.14.0 업데이트

【 iPad 악보보기 개선 】
• 세로 모드에서 곡 정보(제목·키·BPM·구조)가 악보를 가리지 않도록 수정
• 가로 모드는 기존과 동일하게 탭하면 정보 표시/숨김

🛡️ 안정성
• 기존 데이터 안전하게 보존
```

### English
```
🎵 Version 1.14.0

【 iPad Sheet Music View Fix 】
• Fixed: Song info (title, key, BPM, structure) no longer overlaps sheet music in portrait mode
• Landscape mode unchanged: tap to show/hide song info

🛡️ Stability
• All existing data safely preserved
```

---

## ✅ 배포 전 최종 체크리스트

### 코드
- [x] 버전 번호 1.14.0 확인
- [x] 빌드 번호 증가 확인 (3 → 4, Debug/Release 모두)
- [x] 빌드 성공 확인 (에러/워닝 없음)
- [x] git commit 완료 (`32ec685`)
- [ ] Archive 빌드 성공 (Release scheme)

### CloudKit
- [x] Production 스키마 변경 없음 — 추가 배포 불필요

### 데이터
- [x] SwiftData 스키마 변경 없음 — 마이그레이션 불필요
- [ ] 1.13.0 → 1.14.0 업데이트 후 기존 데이터 유지 확인 (실기기)

### App Store Connect
- [ ] 프로모션 텍스트 입력
- [ ] 업데이트 노트 입력
- [ ] 빌드 업로드 및 선택
- [ ] 제출

---

**작성**: Claude Code
**날짜**: 2026-03-13
**버전**: v1.14.0
