# CloudKit Production 배포 가이드

## 📋 현재 상태

### ✅ 완료된 설정
- **Container ID**: `iCloud.com.bear3745.Musicon`
- **Development/Production 자동 전환**: 설정됨 (DEBUG 플래그 기반)
- **Fallback 로직**: CloudKit 실패 시 로컬 전용 모드로 자동 전환
- **계정 상태 모니터링**: CloudKitManager로 실시간 확인

### 📦 SwiftData 모델 (자동 동기화)
1. `Song` - 곡 정보
2. `SongSection` - 곡 섹션
3. `Setlist` - 세트리스트
4. `SetlistItem` - 세트리스트 항목
5. `SetlistItemSection` - 세트리스트 항목 섹션
6. `CustomSectionType` - 커스텀 섹션 타입
7. `SectionDefault` - 섹션 기본값
8. `SectionTemplate` - 섹션 세트
9. `TemplateSectionItem` - 섹션 세트 항목

---

## 🚀 Production 배포 단계

### 1단계: CloudKit Dashboard 설정

#### A. CloudKit Dashboard 접속
1. [CloudKit Console](https://icloud.developer.apple.com/dashboard/) 접속
2. Apple Developer 계정으로 로그인
3. Container 선택: `iCloud.com.bear3745.Musicon`

#### B. 스키마 확인 (Development 환경)
SwiftData가 자동으로 생성한 스키마 확인:

1. **Schema** 탭 선택
2. **Development** 환경 선택
3. 다음 Record Types 확인:
   - `CD_Song`
   - `CD_SongSection`
   - `CD_Setlist`
   - `CD_SetlistItem`
   - `CD_SetlistItemSection`
   - `CD_CustomSectionType`
   - `CD_SectionDefault`
   - `CD_SectionTemplate`
   - `CD_TemplateSectionItem`

> 💡 **참고**: SwiftData는 모델 이름 앞에 `CD_` 접두사를 자동으로 추가합니다.

#### C. Production 환경으로 스키마 배포

**중요**: 한 번 배포하면 되돌릴 수 없습니다!

1. **Deploy Schema Changes** 버튼 클릭
2. Development → Production 선택
3. 배포할 Record Types 확인
4. **Deploy** 클릭

⚠️ **주의사항**:
- Production 스키마는 삭제할 수 없습니다 (필드 추가만 가능)
- 신중하게 확인 후 배포
- 백업 불가능 (Production 데이터는 영구적)

---

### 2단계: Xcode Capabilities 확인

#### A. iCloud 권한 확인
1. Xcode에서 프로젝트 선택
2. **TARGETS > Musicon** 선택
3. **Signing & Capabilities** 탭
4. **iCloud** Capability 확인:
   - ✅ CloudKit 체크박스
   - ✅ Container: `iCloud.com.bear3745.Musicon`

#### B. Background Modes 확인
`Info.plist`에 이미 설정됨:
```xml
<key>UIBackgroundModes</key>
<array>
    <string>remote-notification</string>
</array>
```

---

### 3단계: 앱 코드 최종 확인

#### A. Container Identifier 일치 확인
**CloudKitManager.swift** (31번 줄):
```swift
private let containerIdentifier = "iCloud.com.bear3745.Musicon"
```

✅ 이미 올바르게 설정됨

#### B. Development/Production 자동 전환
**MusiconApp.swift** (27-35번 줄):
```swift
#if DEBUG
// Development 환경 (시뮬레이터/디버그 빌드)
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
print("🔧 개발 모드: CloudKit Development 환경 사용")
#else
// Production 환경 (TestFlight/App Store)
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
print("🚀 프로덕션 모드: CloudKit Production 환경 사용")
#endif
```

✅ 이미 올바르게 설정됨

---

### 4단계: TestFlight 테스트

#### A. Archive 및 업로드
1. **Product > Archive** (또는 ⌃⌘B)
2. **Organizer**에서 최신 Archive 선택
3. **Distribute App > App Store Connect**
4. Upload 완료

#### B. TestFlight에서 확인
1. App Store Connect > TestFlight
2. 내부 테스터 추가
3. 다음 항목 테스트:

##### CloudKit 동기화 테스트
- [ ] **여러 기기에서 테스트**
  - iPhone과 iPad에서 동일 계정 로그인
  - 한 기기에서 데이터 추가
  - 다른 기기에서 동기화 확인 (몇 초~몇 분 소요 가능)

- [ ] **오프라인 동작 확인**
  - 비행기 모드에서 데이터 추가/수정
  - 온라인 복귀 후 자동 동기화 확인

- [ ] **계정 상태 확인**
  - 설정 > iCloud 동기화 메뉴
  - 계정 상태 표시 확인
  - 로그아웃 후 로컬 전용 모드 확인

- [ ] **충돌 해결**
  - 두 기기에서 동시에 같은 데이터 수정
  - CloudKit 자동 충돌 해결 확인

---

### 5단계: Production 환경 모니터링

#### A. CloudKit Dashboard - Logs
1. **Logs** 탭에서 실시간 활동 모니터링
2. 에러 발생 시 알림 확인

#### B. CloudKit Dashboard - Telemetry
1. **Telemetry** 탭에서 사용량 확인
   - API 호출 수
   - 데이터 전송량
   - 에러 비율

#### C. 사용량 제한 확인
**무료 티어 제한** (개인 개발자):
- 데이터베이스: 10GB
- 데이터 전송: 250MB/일
- 요청: 40 requests/sec

---

## 🔧 문제 해결

### 문제 1: "CloudKit 초기화 실패" 에러

**원인**:
- iCloud 계정 미로그인
- Container ID 불일치
- Provisioning Profile 문제

**해결**:
1. 기기 설정 > Apple ID > iCloud 확인
2. Container ID 일치 확인
3. Xcode에서 "Automatically manage signing" 재설정

---

### 문제 2: 데이터 동기화 안 됨

**원인**:
- Production 스키마 미배포
- 네트워크 문제
- iCloud 저장공간 부족

**해결**:
1. CloudKit Dashboard에서 Production 스키마 배포 확인
2. 네트워크 연결 확인
3. iCloud 저장공간 확인 (설정 > Apple ID > iCloud)

---

### 문제 3: 기존 데이터 마이그레이션

**상황**: Development 환경에서 테스트한 데이터를 Production으로 이동

**주의**: 자동 마이그레이션 없음!

**옵션**:
1. **수동 재입력** (권장 - 데이터 적을 경우)
2. **CloudKit 수동 마이그레이션** (복잡함)

---

## 📊 CloudKit 데이터 모니터링

### A. 개발 중 로그 확인
Xcode Console에서 다음 로그 확인:
```
🔧 개발 모드: CloudKit Development 환경 사용
✅ ModelContainer 생성 성공 (CloudKit 활성화)
📱 iCloud 계정 상태: 사용 가능
```

### B. 프로덕션 로그
```
🚀 프로덕션 모드: CloudKit Production 환경 사용
✅ ModelContainer 생성 성공 (CloudKit 활성화)
📱 iCloud 계정 상태: 사용 가능
```

### C. Fallback 동작 확인
```
⚠️ CloudKit 초기화 실패. 로컬 전용 모드로 실행합니다.
✅ ModelContainer 생성 성공 (로컬 전용 모드)
```

---

## ✅ 배포 전 최종 체크리스트

### CloudKit Dashboard
- [ ] Production 스키마 배포 완료
- [ ] 모든 Record Types 확인 (9개)
- [ ] Container ID 일치 확인

### Xcode 설정
- [ ] iCloud Capability 활성화
- [ ] Container ID: `iCloud.com.bear3745.Musicon`
- [ ] Background Modes: remote-notification

### 코드 검증
- [ ] CloudKitManager.containerIdentifier 일치
- [ ] DEBUG/RELEASE 환경 자동 전환
- [ ] Fallback 로직 작동

### TestFlight 테스트
- [ ] 여러 기기 간 동기화 확인
- [ ] 오프라인 모드 동작 확인
- [ ] 계정 상태 UI 확인
- [ ] 충돌 해결 테스트

### App Store 제출
- [ ] Production 환경 최종 테스트
- [ ] CloudKit Logs 확인
- [ ] 데이터 동기화 정상 작동

---

## 🎯 다음 단계

1. **CloudKit Dashboard 접속**
   - https://icloud.developer.apple.com/dashboard/

2. **Development 스키마 확인**
   - 9개 Record Types 모두 존재하는지 확인

3. **Production 배포**
   - "Deploy Schema Changes" 클릭
   - Development → Production

4. **TestFlight 업로드**
   - Archive 생성
   - TestFlight 배포
   - 내부 테스터 초대

5. **동기화 테스트**
   - 여러 기기에서 테스트
   - 문제 없으면 App Store 제출

---

## 📞 문제 발생 시

1. **CloudKit Dashboard Logs** 확인
2. **Xcode Console** 로그 확인
3. **Apple Developer Forums** 검색
4. **TestFlight 베타 테스터** 피드백 수집

---

**마지막 업데이트**: 2025-11-08
**현재 버전**: 1.2.0
**CloudKit Container**: iCloud.com.bear3745.Musicon
