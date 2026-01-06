# Musicon v1.7.0 배포 체크리스트

**버전**: 1.7.0 (Build 2)
**배포 준비일**: 2026-01-05
**배포 준비도**: ✅ READY

---

## 📦 완료된 준비 작업

### ✅ 1. 코드 및 버전 관리
- [x] 버전 번호 업데이트: 1.7.0
- [x] 빌드 번호 업데이트: 2
- [x] Git 커밋 완료
- [x] 모든 변경사항 main 브랜치 병합
- [x] 빌드 성공 확인

**커밋 해시**:
- `9aee870` - Version bump to 1.7.0
- `3941442` - App Store copy

### ✅ 2. 기술 검증
- [x] CloudKit 컨테이너 설정 일관성: 100%
- [x] SwiftData 마이그레이션 안전성: LOW 위험
- [x] @Attribute(.externalStorage) 유지 확인
- [x] 에러 처리 완성도 검증
- [x] 데이터 변환 로직 검증
- [x] UI/UX 완성도 확인

**위험도**: 🟢 LOW

### ✅ 3. 문서화
- [x] 배포 준비도 평가 보고서
  - 📄 `DEPLOYMENT_READINESS_v1.7.0.md`
- [x] App Store 프로모션 자료
  - 📄 `APP_STORE_COPY_v1.7.0.md`
- [x] 데이터베이스 마이그레이션 가이드
  - 📄 `DATABASE_MIGRATION_GUIDE.md`

---

## 🚀 App Store 제출 준비 단계

### 📝 1단계: Xcode에서 아카이브 생성

```bash
# Xcode에서:
1. Product → Archive 선택
2. 아카이브 완료 대기
3. Organizer에서 아카이브 확인
```

**체크사항**:
- [ ] 릴리즈 빌드 설정 확인
- [ ] 코드 서명 인증서 유효
- [ ] Provisioning Profile 유효
- [ ] 아카이브 성공

---

### 📤 2단계: App Store Connect 업로드

```bash
# Organizer에서:
1. "Distribute App" 클릭
2. "App Store Connect" 선택
3. "Upload" 선택
4. 자동 서명 옵션 확인
5. "Upload" 클릭
```

**체크사항**:
- [ ] 업로드 성공
- [ ] App Store Connect에서 빌드 확인 (최대 15분 소요)
- [ ] 처리 완료 대기

---

### 🎯 3단계: TestFlight 설정 (권장)

#### TestFlight 정보 입력

**테스트 정보**:
```
테스트 목적: v1.7.0 베타 테스트 - YouTube 링크 및 CloudKit 공유 기능

테스트 지침:
1. YouTube 링크 기능
   - 곡/콘티에 YouTube 링크 추가
   - 노트에서 링크 탭하여 재생 확인

2. CloudKit 공유 기능
   - 곡/콘티 공유 버튼 클릭
   - 공유 링크 전송
   - 다른 기기에서 공유 링크 수락
   - 공유 뱃지 표시 확인

3. 마이그레이션
   - 1.4.1에서 1.7.0 업데이트
   - 기존 데이터 보존 확인

4. 에러 시나리오
   - iCloud 미로그인 상태에서 공유 시도
   - 네트워크 오프라인 상태에서 공유 시도
```

**체크사항**:
- [ ] 테스트 정보 입력
- [ ] 베타 테스터 초대 (내부/외부)
- [ ] 최소 7일 베타 테스트 계획

---

### 📱 4단계: App Store 제출 정보 입력

#### 기본 정보

**앱 이름**: Musicon

**부제목** (30자):
- 한국어: `찬양팀 악보 및 콘티 관리`
- English: `Worship Team Sheet Music Manager`

**프로모션 텍스트** (170자):
```
한국어:
🎵 YouTube 링크와 CloudKit 공유 기능 추가! 곡과 콘티에 YouTube 영상을 연결하고, iCloud로 다른 사용자와 쉽게 공유하세요. 찬양팀 협업이 더욱 편리해집니다!

English:
🎵 YouTube links & CloudKit sharing added! Connect YouTube videos to songs/setlists and share with others via iCloud. Perfect for worship team collaboration!
```

**체크사항**:
- [ ] 프로모션 텍스트 입력
- [ ] 부제목 입력

---

#### 업데이트 노트

**추천 버전** (간결하고 명확):
```
🎉 버전 1.7.0 업데이트

✨ 새로운 기능

【 YouTube 링크 】
• 곡과 콘티에 YouTube 링크 추가
• 노트에서 바로 영상 재생
• 연습할 때 참고 영상 빠르게 확인

【 CloudKit 공유 】
• 곡과 콘티를 다른 사용자와 공유
• 공유 링크로 간편하게 전송
• 받은 공유 항목을 한 번에 추가
• 공유 뱃지로 쉽게 구분

🛡️ 개선 사항
• iCloud 연동 안정성 향상
• 에러 메시지 개선 및 해결 가이드 제공
• 공유 상태 실시간 표시

💡 참고사항
• 공유 기능은 iCloud 로그인이 필요합니다
• 기존 데이터는 안전하게 보존됩니다

찬양팀 협업이 더욱 쉬워졌습니다! 🙏
```

**체크사항**:
- [ ] 업데이트 노트 입력 (한국어/영어)
- [ ] 4000자 이내 확인

---

#### 스크린샷

**필수 스크린샷** (우선순위):

1. **CloudKit 공유 화면**
   - 공유 버튼 클릭 시 나타나는 UICloudSharingController
   - 캡션: "곡과 콘티를 팀원과 쉽게 공유"

2. **공유 뱃지 표시**
   - 곡 목록에서 공유 뱃지가 보이는 화면
   - 파란색 뱃지(받은 공유) + 금색 아이콘(내가 공유)
   - 캡션: "공유 항목을 한눈에 확인"

3. **YouTube 링크**
   - 노트에 YouTube 링크가 표시된 화면
   - 캡션: "YouTube 영상으로 바로 연습"

4. **악보 표시** (기존)
   - PDF 악보가 깔끔하게 표시된 화면
   - 캡션: "PDF 악보를 깔끔하게 표시"

5. **콘티 관리** (기존)
   - 콘티 목록 또는 상세 화면
   - 캡션: "예배 순서를 체계적으로 관리"

**크기 요구사항**:
- iPhone 6.5" (1242 x 2688): 최소 3장
- iPad Pro 12.9" (2048 x 2732): 최소 3장

**체크사항**:
- [ ] iPhone 스크린샷 준비 (3-10장)
- [ ] iPad 스크린샷 준비 (3-10장)
- [ ] 새 기능(공유, YouTube) 강조
- [ ] 실제 기능 화면 (모의 화면 금지)

---

#### 앱 정보

**카테고리**:
- 주 카테고리: 음악 (Music)
- 부 카테고리: 없음

**연령 등급**: 4+ (모든 연령)

**키워드** (100자):
```
한국어: 찬양,악보,콘티,세트리스트,교회,워십,ccm,예배,음악,PDF,공유,협업
English: worship,sheet music,setlist,church,ccm,praise,music,PDF,share,collaborate
```

**지원 URL**:
```
https://github.com/bear3283/Musicon/issues
```

**마케팅 URL** (선택):
```
https://github.com/bear3283/Musicon
```

**체크사항**:
- [ ] 카테고리 선택
- [ ] 연령 등급 설정
- [ ] 키워드 입력
- [ ] URL 입력

---

#### 개인정보 보호

**데이터 수집**: 없음

**iCloud 사용**:
- 목적: 사용자 데이터 동기화 및 공유
- Apple 제공 서비스 사용
- 제3자와 공유 없음

**체크사항**:
- [ ] 개인정보 보호 설정 완료
- [ ] iCloud 사용 목적 명시

---

### 🎬 5단계: 앱 심사 제출

#### 앱 심사 정보

**연락처 정보**:
- 이름: [담당자 이름]
- 전화: [연락처]
- 이메일: [이메일]

**심사 노트**:
```
v1.7.0 업데이트 내용:

1. YouTube 링크 기능
   - Song/SetlistItem 모델에 youtubeLink 속성 추가
   - 노트에서 YouTube 링크 탭 시 YouTube 앱으로 연결
   - 별도 권한 요청 없음

2. CloudKit 공유 기능
   - iCloud 계정 필요
   - UICloudSharingController 사용
   - CKShare를 통한 데이터 공유
   - 네트워크 권한 자동 처리

테스트 계정:
- iCloud 계정이 필요한 기능이므로, 테스터용 Apple ID 제공 권장
- 샘플 데이터 포함

기타:
- 광고 없음
- 인앱 구매 없음
- 제3자 SDK 사용 없음
- 개인정보 수집 없음
```

**데모 계정** (필요시):
- iCloud 기능 테스트를 위한 Apple ID 계정 정보 제공

**체크사항**:
- [ ] 심사 정보 입력
- [ ] 연락처 정보 입력
- [ ] 데모 계정 제공 (선택)

---

#### 심사 제출

**최종 체크**:
- [ ] 모든 필수 정보 입력 완료
- [ ] 스크린샷 업로드 완료
- [ ] 업데이트 노트 입력 완료
- [ ] 빌드 선택 완료
- [ ] "Submit for Review" 클릭

---

## ⏱️ 예상 일정

### TestFlight 베타 (권장)
```
Day 0:    TestFlight 업로드
Day 0-7:  베타 테스터 피드백 수집
Day 7:    피드백 검토 및 수정 (필요시)
```

### App Store 심사
```
Day 0:    심사 제출
Day 0-1:  자동 검수 (1-2시간)
Day 1-3:  사람 검수 (24-48시간)
Day 3:    승인 또는 거부 통지
```

### Staged Rollout (승인 후)
```
Day 0-2:  10% 사용자
Day 2-4:  25% 사용자
Day 4-6:  50% 사용자
Day 6+:   100% 사용자
```

**총 예상 기간**: 10-17일

---

## 📊 모니터링 계획

### 배포 후 모니터링

**일일 체크** (첫 주):
- [ ] App Store Connect - 크래시 로그
- [ ] CloudKit Dashboard - 공유 활동
- [ ] 사용자 리뷰 - 데이터 유실 신고
- [ ] 에러 빈도 - iCloud 관련 에러

**주간 체크** (2-4주):
- [ ] 크래시율 < 0.5% 유지
- [ ] 평점 유지/개선
- [ ] 부정적 리뷰 대응
- [ ] 공유 기능 사용률 확인

---

## 🎯 성공 지표

### 기술적 목표
- ✅ 크래시율 < 0.5%
- ✅ 데이터 유실 신고 = 0건
- ✅ CloudKit 에러율 < 5%
- ✅ 마이그레이션 성공률 = 100%

### 사용자 경험 목표
- 공유 생성 성공률 > 95%
- 공유 수락 성공률 > 95%
- 에러 메시지 이해도 > 90%
- 평점 4.0+ 유지

---

## 🚨 긴급 대응 계획

### 심각한 버그 발견 시

**즉시 조치**:
1. Staged Rollout 중단
2. 버그 재현 및 분석
3. 긴급 패치 버전 준비 (1.7.1)
4. TestFlight 긴급 배포
5. App Store 긴급 업데이트 제출

**연락망**:
- 개발자: [연락처]
- 지원팀: [연락처]

---

## 📚 참고 문서

- 📄 `DEPLOYMENT_READINESS_v1.7.0.md` - 배포 준비도 평가
- 📄 `APP_STORE_COPY_v1.7.0.md` - App Store 자료
- 📄 `DATABASE_MIGRATION_GUIDE.md` - 마이그레이션 가이드

---

## ✅ 최종 확인

**배포 준비 상태**: ✅ READY FOR DEPLOYMENT

**위험도**: 🟢 LOW

**블로커**: 없음

**권장 배포 일정**:
1. TestFlight: 즉시 가능
2. App Store 심사: 베타 완료 후
3. 정식 출시: 심사 승인 후 Staged Rollout

---

**체크리스트 작성**: Claude Code - Analyzer Persona
**작성일**: 2026-01-05
**버전**: 1.7.0 (Build 2)
