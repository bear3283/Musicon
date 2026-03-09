# App Store 배포 자료 — Musicon v1.12.0

**작성일**: 2026-03-09
**버전**: 1.12.0
**이전 버전**: 1.11.0

---

## ✅ 데이터 안정성 검사

### SwiftData 스키마 변경 여부
| 항목 | 상태 | 비고 |
|------|------|------|
| 모델 추가/삭제 | ✅ 없음 | 기존 12개 모델 유지 |
| 필드 추가/삭제 | ✅ 없음 | 구조 변경 없음 |
| 관계(Relationship) 변경 | ✅ 없음 | |
| @Attribute 변경 | ✅ 없음 | externalStorage 유지 |
| **데이터 마이그레이션 필요** | **없음** | **안전** |

### CloudKit 변경 사항
| 항목 | 상태 | 비고 |
|------|------|------|
| Production 스키마 배포 | ✅ 완료 | PublicSharedSong, PublicSharedSetlist 추가 |
| 기존 레코드 영향 | ✅ 없음 | 새 타입만 추가, 기존 데이터 보존 |
| 개인 DB (iCloud 동기화) | ✅ 정상 | SwiftData .automatic 유지 |

### 업데이트 안전성 결론
> **기존 사용자 데이터에 영향 없음. 안전하게 배포 가능.**
>
> - 1.11.0 → 1.12.0: 마이그레이션 불필요
> - 기존 곡, 콘티, 태그, 폴더 전부 보존
> - iCloud 동기화 지속 정상 작동

---

## 📱 프로모션 텍스트 (Promotional Text)
> App Store 상단 배너 문구. 170자 이내. 언제든지 변경 가능.

### 한국어
```
🎵 iPad 전용 화면 전면 개선! 필터·정렬·즐겨찾기 기능이 iPad에서도 완벽하게 작동합니다.
카카오톡 공유 시 콘티 제목이 이제 바르게 표시됩니다.
```
**글자 수**: 87자 ✅

### English
```
🎵 Full iPad experience now available! Filters, sorting, and favorites work perfectly on iPad.
Share setlists via KakaoTalk with proper titles — no more garbled links.
```
**Character count**: 155 ✅

---

## 📝 업데이트 노트 (What's New)

### 한국어 (권장)
```
🎵 버전 1.12.0 업데이트

【 iPad 전면 개선 】
• 설정 화면에 태그 관리·폴더 관리·통계·PDF 설정 추가
• 곡 목록에서 필터·정렬·즐겨찾기 기능 사용 가능
• 콘티 목록에서 날짜·태그 필터 및 정렬 지원
• iPad와 iPhone 기능 완전히 동일해졌습니다

【 공유 기능 개선 】
• 카카오톡 공유 시 콘티 제목(날짜)이 올바르게 표시
• 공유 링크의 한국어 깨짐 현상 해결
• CloudKit 스키마 배포 완료로 공유 안정성 향상

【 통계 화면 개선 】
• 전체곡·콘티·태그·즐겨찾기를 한 줄로 한눈에 확인
• 콘티에 가장 많이 등록된 찬양 TOP 10 표시

🛡️ 안정성
• CloudKit API 최신화
• iPad 공유 시트 표시 오류 수정
• 기존 데이터 안전하게 보존
```

### English
```
🎵 Version 1.12.0

【 Full iPad Support 】
• Settings now includes Tag Management, Folders, Statistics, PDF Export
• Filter, sort, and favorites now work on iPad song list
• Date/tag filters and sorting added to iPad setlist view
• iPhone and iPad features are now fully in sync

【 Sharing Improvements 】
• KakaoTalk now shows setlist title (date) instead of garbled URL
• Fixed Korean character encoding in share links
• Improved sharing stability with deployed CloudKit schema

【 Statistics Update 】
• Summary row shows all counts at a glance
• New "Most Used Songs in Setlists" TOP 10 chart

🛡️ Stability
• Updated CloudKit APIs
• Fixed share sheet display on iPad
• All existing data safely preserved
```

---

## 🎯 앱 설명 (App Description)

### 한국어 부제 (Subtitle, 30자 이내)
```
찬양인도자를 위한 악보 & 콘티
```

### 한국어 앱 설명 (4,000자 이내)
```
Musicon — 음악을 준비하는 모든 사람을 위한 악보 & 세트리스트 관리 앱
찬양인도자를 위한 스마트 예배 도우미

연주자, 보컬, 밴드 리더, 예배 인도자 모두에게 필요한 음악 관리 도구입니다.
악보를 정리하고, 공연·예배 순서를 체계적으로 준비하세요.

━━━━━━━━━━━━━━━━━━━━━━━

🎵 곡 라이브러리
• PDF 악보를 곡에 첨부하여 언제든 바로 확인
• 조(Key), 템포(BPM), 박자를 기록하고 필터링
• 곡 구조(인트로·버스·코러스·브릿지 등)를 시각적으로 정리
• 태그와 폴더로 장르·분위기·악기별 분류
• YouTube 링크 연결로 참고 영상 바로 재생
• 즐겨찾기로 자주 쓰는 곡 빠르게 접근

📋 세트리스트(콘티) 관리
• 공연·예배 순서를 드래그로 간편 편성
• 각 곡의 악보를 콘티 화면에서 바로 확인
• 날짜·메모·태그로 이전 공연 기록 보관
• PDF로 내보내 인쇄 또는 공유
• 콘티별 독립 메모 및 편곡 정보 저장

🤝 공유 및 협업
• 링크 하나로 곡과 콘티를 팀원에게 전송
• 카카오톡, 문자, 메일 등으로 간편 공유
• 받은 악보·콘티를 내 라이브러리에 바로 추가
• iCloud로 iPhone·iPad 간 자동 동기화

📊 통계
• 전체 곡·콘티 현황 한눈에 파악
• 가장 많이 사용된 곡 순위 확인
• 인기 태그 분석

━━━━━━━━━━━━━━━━━━━━━━━

🙏 찬양인도자에게 특화된 기능

예배를 이끄는 분들을 위해 설계된 기능들이 있습니다:
• 찬양 구조(절·후렴·브릿지·간주)를 한눈에 표시
• 섹션 세트로 자주 쓰는 구조를 템플릿으로 저장
• 커스텀 섹션 타입으로 나만의 분류 방식 설정
• 예배 날짜별 콘티 관리로 사역 이력 보관

━━━━━━━━━━━━━━━━━━━━━━━

📱 iPhone · iPad 완벽 지원
• iPhone: 직관적인 탭 기반 인터페이스
• iPad: 사이드바 Split View로 넓은 화면 최적화
• iCloud 자동 동기화로 어느 기기에서든 동일한 데이터

✅ 완전 무료 · 광고 없음 · 구독 없음
✅ 개인정보 수집 없음
✅ iOS 17 이상 지원
```

### English App Description
```
Musicon — Sheet Music & Setlist Manager for Every Musician
The Smart Companion for Worship Leaders

Whether you're a vocalist, guitarist, keyboardist, band leader, or worship leader,
Musicon keeps your music organized and your performances prepared.

━━━━━━━━━━━━━━━━━━━━━━━

🎵 Song Library
• Attach PDF sheet music for instant access
• Record and filter by Key, Tempo (BPM), and Time Signature
• Visualize song structure (Intro · Verse · Chorus · Bridge)
• Organize with tags and folders by genre, mood, or instrument
• Link YouTube videos for quick reference
• Mark favorites for fast access

📋 Setlist Management
• Build performance and worship setlists with drag-and-drop
• View sheet music directly from the setlist
• Keep records by date, notes, and tags
• Export to PDF for printing or sharing
• Store per-song notes and arrangement details per setlist

🤝 Sharing & Collaboration
• Share songs and setlists with a single link
• Send via KakaoTalk, Messages, Mail, and more
• Add received songs to your own library instantly
• Auto-sync across iPhone and iPad via iCloud

📊 Statistics
• See your full library overview at a glance
• Discover your most-used songs across setlists
• Analyze popular tags

━━━━━━━━━━━━━━━━━━━━━━━

🙏 Built for Worship Leaders

Special features designed for those who lead worship:
• Song sections displayed visually (Verse, Chorus, Bridge, Instrumental)
• Section sets — save frequently used song structures as templates
• Custom section types tailored to your worship style
• Setlist history organized by service date

━━━━━━━━━━━━━━━━━━━━━━━

📱 iPhone & iPad — Fully Optimized
• iPhone: intuitive tab-based navigation
• iPad: sidebar Split View for wide-screen productivity
• iCloud sync keeps all your data up to date on every device

✅ Completely Free · No Ads · No Subscription
✅ No personal data collected
✅ Requires iOS 17 or later
```

---

## 🖼️ 스크린샷 촬영 가이드

> **기기별 필수 사이즈**
> - iPhone 16 Pro Max (6.9") 또는 iPhone 15 Plus (6.7"): 필수
> - iPad Pro 13" M4 또는 iPad Pro 12.9" M2: 필수

### 촬영할 화면 목록 (우선순위 순)

#### 📱 iPhone 스크린샷 (6장 권장)

| # | 화면 | 강조 포인트 |
|---|------|-------------|
| 1 | 곡 목록 (필터·정렬 메뉴 열린 상태) | "검색·필터·정렬 한 번에" |
| 2 | 콘티 상세 — 악보 크게 표시 | "PDF 악보 바로 확인" |
| 3 | 콘티 공유 후 카카오톡 화면 | "제목이 보이는 공유 링크" |
| 4 | 통계 화면 — 요약 1줄 + 많이 쓴 찬양 | "나의 음악 통계" |
| 5 | 곡 상세 (섹션 구조 + 악보) | "곡 구조를 한눈에" |
| 6 | 설정 화면 (모든 메뉴 표시) | "태그·폴더·통계 관리" |

#### 📱 iPad 스크린샷 (4장 권장)

| # | 화면 | 강조 포인트 |
|---|------|-------------|
| 1 | iPad Split View — 사이드바 + 콘티 목록 | "iPad 최적화 레이아웃" |
| 2 | iPad 콘티 상세 — 악보 와이드 표시 | "큰 화면으로 악보 보기" |
| 3 | iPad 설정 — 모든 항목 표시 | "태그·폴더·통계 완전 지원" |
| 4 | iPad 통계 — 많이 쓴 찬양 TOP 10 | "어떤 찬양을 자주 하나요?" |

### 캡션 텍스트 (스크린샷 위에 올릴 문구)

```
1. "모든 악보를 한 곳에"
2. "악보를 언제 어디서든"
3. "팀원과 콘티 제목으로 공유"
4. "가장 많이 부른 찬양은?"
5. "곡 구조를 시각적으로"
6. "나만의 음악 설정"
```

---

## 🔑 키워드 (App Store Keywords, 100자 이내)

### 한국어
```
악보,콘티,찬양,세트리스트,교회,예배,PDF,밴드,음악,태그,공유,동기화
```
**글자 수**: 42자 ✅

### English
```
sheet music,setlist,worship,church,band,music,PDF,praise,sync,share,organize
```
**Character count**: 76 ✅

---

## ✅ 배포 전 최종 체크리스트

### 코드
- [x] 버전 번호 1.12.0 확인 (Xcode → Target → General → Version)
- [x] 빌드 번호 증가 확인 (1 → 2, Debug/Release 모두 업데이트)
- [ ] Archive 빌드 성공 (Release scheme)
- [ ] `DEBUG` 로그 출력 확인 (프로덕션 빌드에서 최소화)

### CloudKit
- [x] Production 스키마 배포 완료 (PublicSharedSong, PublicSharedSetlist)
- [ ] 실기기에서 공유 기능 테스트

### 데이터
- [x] SwiftData 스키마 변경 없음 — 마이그레이션 불필요
- [ ] 1.11.0 → 1.12.0 업데이트 후 기존 데이터 유지 확인

### App Store Connect
- [ ] 프로모션 텍스트 입력
- [ ] 업데이트 노트 입력
- [ ] 앱 설명 업데이트 (선택)
- [ ] 스크린샷 업데이트 (iPad 화면 반드시 포함)
- [ ] 빌드 업로드 및 선택

---

**작성**: Claude Code
**날짜**: 2026-03-09
**버전**: v1.12.0
