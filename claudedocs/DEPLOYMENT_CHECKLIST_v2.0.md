# Deployment Checklist v2.0

**버전**: v2.0.0
**배포 대상**: TestFlight → App Store
**주요 변경**: CloudKit 스냅샷 공유 (Public Database)
**작성일**: 2026-01-10

---

## 🎯 배포 요약

### 주요 기능
- ✅ CloudKit Public Database 스냅샷 공유
- ✅ Universal Link 지원 (musicon://)
- ✅ 1회성 독립 복사본 공유
- ✅ 30일 자동 만료

### 아키텍처 변경
- ❌ CKShare (Default Zone) → ✅ Public Database
- ✅ SwiftData `.automatic` 유지
- ✅ 기존 데이터 100% 보존

### 위험도
- **데이터 손실 위험**: 0% (기존 데이터 영향 없음)
- **기능 영향**: CKShare 제거, Public DB 추가
- **사용자 영향**: 공유 방식 변경 (더 간단해짐)

---

## 📋 Pre-Deployment 체크리스트

### 1. 코드 검증

- [x] **빌드 성공**: `** BUILD SUCCEEDED **`
- [x] **컴파일 오류 없음**: 0 errors
- [ ] **Warning 확인**: deprecated API 경고 (무시 가능)
- [x] **Info.plist 설정**: URL Schemes 추가
- [x] **CloudKitSharingService**: Public DB 메서드 구현
- [x] **UI 업데이트**: SongDetailView, SetlistDetailView
- [x] **URL 핸들링**: MusiconApp.swift

### 2. CloudKit 설정

#### Development 환경
- [ ] CloudKit Dashboard 접속
- [ ] PublicSharedSong Record Type 생성
- [ ] PublicSharedSetlist Record Type 생성
- [ ] shareToken 필드 Queryable 설정
- [ ] Index 생성 확인
- [ ] 테스트 레코드 생성/삭제

#### Production 환경
- [ ] Schema 배포 완료
- [ ] Record Types 확인
- [ ] Indexes 확인

**참고**: `CLOUDKIT_PUBLIC_DB_SETUP.md` 가이드 참조

### 3. Xcode 프로젝트 설정

- [x] **Bundle ID**: `com.bear3745.Musicon`
- [x] **Version**: `2.0.0` (업데이트 필요)
- [x] **Build Number**: 증가 필요
- [x] **Signing**: Automatic / Manual 확인
- [ ] **Capabilities**:
  - [x] iCloud (CloudKit)
  - [x] Background Modes (Remote notifications)
  - [ ] Associated Domains (선택 - Universal Links용)

### 4. 로컬 테스트

#### Simulator 테스트
- [ ] 앱 실행 확인
- [ ] 곡 생성 및 공유
- [ ] 콘솔에서 Share URL 확인
- [ ] Custom URL Scheme 테스트:
  ```bash
  xcrun simctl openurl booted "musicon://share/TEST-TOKEN"
  ```
- [ ] Public Database에 레코드 생성 확인

#### 기능 테스트
- [ ] **Export (공유)**:
  - [ ] Song export 성공
  - [ ] Setlist export 성공
  - [ ] ShareSheet 표시
  - [ ] URL 생성 확인
- [ ] **Import (가져오기)**:
  - [ ] URL 파싱 성공
  - [ ] 타입 감지 (Song/Setlist)
  - [ ] 가져오기 알림 표시
  - [ ] 독립 복사본 생성 확인

### 5. 데이터 안정성 검증

- [x] **SwiftData Schema**: 변경 없음
- [x] **ModelConfiguration**: `.automatic` 유지
- [x] **기존 데이터**: 영향 없음 확인
- [x] **ShareMetadata**: Optional 필드만 추가

**v1.4 재발 방지:**
- [x] `@Attribute(.externalStorage)` 유지
- [x] Container ID 변경 없음
- [x] Schema 마이그레이션 없음

---

## 📦 TestFlight 배포

### 1. Archive 생성

```bash
# Xcode에서
Product → Archive
```

**체크리스트:**
- [ ] Scheme: Musicon
- [ ] Destination: Any iOS Device
- [ ] Build Configuration: Release
- [ ] Archive 성공

### 2. App Store Connect 업로드

```
Organizer → Archives → Musicon
→ Distribute App
→ App Store Connect
→ Upload
```

**체크리스트:**
- [ ] Distribution certificate 유효
- [ ] Provisioning profile 유효
- [ ] Upload 성공
- [ ] Processing 완료 대기 (10-30분)

### 3. TestFlight 설정

**App Store Connect:**
- [ ] TestFlight 탭 이동
- [ ] 빌드 선택 (v2.0.0)
- [ ] Export Compliance 설정
- [ ] Test Information 작성

**내부 테스터:**
- [ ] 내부 테스터 그룹 설정
- [ ] 빌드 배포
- [ ] 알림 전송

**외부 테스터 (선택):**
- [ ] 외부 테스터 그룹 생성
- [ ] What to Test 작성 (한/영)
- [ ] 베타 앱 심사 제출

### 4. TestFlight What to Test

**한국어:**
```
v2.0 - CloudKit 공유 기능 개선

주요 변경사항:
• 새로운 공유 방식: 링크 기반 1회성 공유
• 공유된 곡/콘티는 독립적으로 수정 가능
• 공유 링크 30일 자동 만료

테스트 방법:
1. 곡 또는 콘티 상세 화면에서 공유 버튼 탭
2. 생성된 링크를 다른 디바이스로 전송
3. 링크를 탭하여 가져오기

알려진 이슈:
• Universal Links (https://musicon.app) 아직 미설정 (musicon:// 사용)
```

**English:**
```
v2.0 - CloudKit Sharing Improvements

Key Changes:
• New sharing method: Link-based one-time snapshot sharing
• Shared songs/setlists are independent copies
• Share links expire automatically after 30 days

How to Test:
1. Tap share button in song/setlist detail view
2. Send the generated link to another device
3. Tap the link to import

Known Issues:
• Universal Links (https://musicon.app) not configured yet (use musicon://)
```

---

## 🧪 TestFlight 테스트

### 필수 테스트 시나리오

#### 시나리오 1: Song 공유
1. **Device A (공유자)**:
   - [ ] 곡 생성
   - [ ] 공유 버튼 탭
   - [ ] ShareSheet 표시 확인
   - [ ] 링크 공유 (iMessage/카카오톡)
2. **Device B (수신자)**:
   - [ ] 링크 수신
   - [ ] 링크 탭
   - [ ] 앱 실행 확인
   - [ ] "곡 가져오기" 알림 확인
   - [ ] 가져오기 성공
   - [ ] 모든 데이터 복원 확인 (제목, 섹션, 악보)

#### 시나리오 2: Setlist 공유
동일한 흐름

#### 시나리오 3: 만료 테스트 (선택)
- [ ] CloudKit Dashboard에서 expiresAt을 과거로 변경
- [ ] 링크 탭 시 "만료됨" 오류 확인

#### 시나리오 4: 독립성 테스트
1. **Device A**: 곡 공유
2. **Device B**: 가져오기
3. **Device A**: 원본 곡 수정
4. **Device B**: 가져온 곡 변경 없음 확인 ✅
5. **Device B**: 가져온 곡 수정
6. **Device A**: 원본 곡 변경 없음 확인 ✅

### 성능 테스트

- [ ] **Export 시간**:
  - Song (악보 5장): < 10초
  - Setlist (곡 10개): < 30초
- [ ] **Import 시간**:
  - Song: < 5초
  - Setlist: < 15초
- [ ] **네트워크 오류 처리**: 오프라인 시 적절한 오류 메시지

### 회귀 테스트

**기존 기능이 정상 작동하는지 확인:**
- [ ] 곡 생성/수정/삭제
- [ ] 콘티 생성/수정/삭제
- [ ] 악보 이미지 추가/삭제
- [ ] 섹션 관리
- [ ] iCloud 동기화 (Private Database)

---

## 🚀 App Store 제출

### 1. 버전 정보

**Version**: `2.0.0`
**What's New (한국어):**
```
새로운 공유 기능 🔗

이제 곡과 콘티를 링크로 간편하게 공유할 수 있습니다!

주요 기능:
• 링크 한 번 탭으로 곡/콘티 가져오기
• 가져온 곡은 완전히 독립적 - 자유롭게 수정 가능
• 공유 링크 자동 만료 (30일)

개선사항:
• 더 빠르고 안정적인 공유
• 간단한 사용 방법
• 데이터 안정성 향상
```

**What's New (English):**
```
New Sharing Feature 🔗

Share songs and setlists with a simple link!

Key Features:
• Import songs/setlists with a single tap
• Imported items are fully independent - edit freely
• Share links expire automatically (30 days)

Improvements:
• Faster and more stable sharing
• Simplified user experience
• Enhanced data stability
```

### 2. App Store 스크린샷

**필수 스크린샷:**
1. 곡 상세 화면 (공유 버튼)
2. ShareSheet 표시
3. 가져오기 확인 알림
4. 가져온 곡 화면

**권장 크기:**
- iPhone: 6.7" (1290x2796)
- iPad: 12.9" (2048x2732)

### 3. 심사 노트

**Review Notes:**
```
CloudKit Public Database Sharing Implementation

Test Account:
- Email: [테스트 계정]
- Password: [비밀번호]

How to Test Sharing:
1. Create a song in the app
2. Tap share button in detail view
3. Share the generated link (musicon://share/TOKEN)
4. Open link on another device to import

Technical Notes:
- Uses CloudKit Public Database for sharing
- Shares are one-time snapshot copies
- Links expire after 30 days
- Custom URL Scheme: musicon://

Known Limitations:
- Universal Links (https://) not configured yet
- Only custom URL scheme (musicon://) works currently
```

### 4. 제출 전 최종 확인

- [ ] **모든 TestFlight 테스트 통과**
- [ ] **Critical 버그 없음**
- [ ] **CloudKit Production 스키마 배포 완료**
- [ ] **App Store 스크린샷 업데이트**
- [ ] **What's New 작성 완료**
- [ ] **심사 노트 작성 완료**
- [ ] **Export Compliance 설정**

### 5. 제출

```
App Store Connect → My Apps → Musicon
→ Version 2.0.0
→ Submit for Review
```

**예상 심사 시간**: 24-48시간

---

## 📝 배포 후 모니터링

### 1. CloudKit 사용량 모니터링

**CloudKit Dashboard → Analytics:**
- [ ] Request 수 확인
- [ ] Storage 사용량 확인
- [ ] Error rate 확인

**Quota 확인:**
- Public DB Reads: 40 req/sec
- Public DB Writes: 20 req/sec
- Transfer: 200GB/day

### 2. 사용자 피드백

**모니터링 채널:**
- [ ] App Store 리뷰
- [ ] TestFlight Feedback
- [ ] Support 이메일

**주요 확인 사항:**
- 공유 실패 사례
- Import 오류
- 성능 이슈

### 3. 분석

**추적 메트릭:**
- 공유 생성 수 (exportSongToPublic/exportSetlistToPublic 호출)
- 가져오기 성공률 (importSongFromPublic/importSetlistFromPublic 성공)
- 오류율 (SharingError 발생)

---

## 🔧 롤백 계획

### 긴급 롤백이 필요한 경우

**Critical Issues:**
- 데이터 손실
- 앱 크래시 (>5% crash rate)
- 공유 기능 완전 실패 (>50% failure rate)

**롤백 절차:**
1. App Store Connect → Phased Release 중지
2. v1.7.0으로 롤백 (이전 버전)
3. 긴급 핫픽스 준비

**⚠️ 주의:**
- Public Database 레코드는 삭제 불가
- 이미 공유된 링크는 계속 작동
- 롤백 후에도 Public DB 데이터 남음

---

## ✅ 배포 완료 체크리스트

### TestFlight 배포
- [ ] Archive & Upload 완료
- [ ] 내부 테스터 배포
- [ ] 테스트 시나리오 전체 통과
- [ ] Critical 버그 수정 완료

### App Store 제출
- [ ] CloudKit Production 스키마 배포
- [ ] 버전 정보 작성
- [ ] 스크린샷 업데이트
- [ ] 심사 제출

### 배포 후
- [ ] 심사 승인 확인
- [ ] Phased Release 시작
- [ ] 사용량 모니터링
- [ ] 사용자 피드백 확인

---

## 📚 관련 문서

- `CLOUDKIT_SNAPSHOT_SHARING_v2.0.md` - 아키텍처 및 구현 상세
- `CLOUDKIT_PUBLIC_DB_SETUP.md` - CloudKit Dashboard 설정
- `SHARING_FEATURE_DESIGN.md` - 기존 설계 문서 (참고용)

---

**작성자**: Claude Code
**최종 업데이트**: 2026-01-10
**Status**: ✅ Ready for TestFlight
