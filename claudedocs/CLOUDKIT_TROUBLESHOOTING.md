# CloudKit 동기화 문제 해결 가이드

## 📋 목차
1. [증상별 문제 진단](#증상별-문제-진단)
2. [설정 문제](#1-설정-문제)
3. [계정 문제](#2-계정-문제)
4. [코드 문제](#3-코드-문제)
5. [네트워크 문제](#4-네트워크-문제)
6. [권한 문제](#5-권한-문제)
7. [환경 문제](#6-환경-문제)
8. [데이터 모델 문제](#7-데이터-모델-문제)
9. [디버깅 방법](#디버깅-방법)

---

## 증상별 문제 진단

### 증상 1: CloudKit Dashboard에 Record Type이 생성되지 않음

**체크리스트**:
```
□ 앱이 실행되는가?
□ 데이터를 생성했는가?
□ iCloud에 로그인되어 있는가?
□ Development 환경을 보고 있는가?
□ Entitlements가 설정되어 있는가?
```

→ [설정 문제](#1-설정-문제) 또는 [계정 문제](#2-계정-문제) 확인

---

### 증상 2: 데이터가 로컬에만 저장되고 동기화 안됨

**체크리스트**:
```
□ cloudKitDatabase = .automatic인가?
□ iCloud 계정 상태가 "사용 가능"인가?
□ 네트워크 연결이 정상인가?
□ Console에 에러 로그가 있는가?
```

→ [코드 문제](#3-코드-문제) 또는 [네트워크 문제](#4-네트워크-문제) 확인

---

### 증상 3: "CloudKit 초기화 실패" 에러

**체크리스트**:
```
□ Container ID가 일치하는가?
□ Team이 올바르게 선택되었는가?
□ Provisioning Profile이 유효한가?
□ Developer 계정이 활성화되어 있는가?
```

→ [설정 문제](#1-설정-문제) 또는 [권한 문제](#5-권한-문제) 확인

---

### 증상 4: 한 기기에서만 보이고 다른 기기에서 안보임

**체크리스트**:
```
□ 같은 Apple ID로 로그인되어 있는가?
□ 두 기기 모두 인터넷 연결이 되어 있는가?
□ Production Schema가 배포되었는가? (Release 빌드)
□ 동기화 대기 시간을 충분히 주었는가? (최대 1-2분)
```

→ [환경 문제](#6-환경-문제) 확인

---

## 1. 설정 문제

### 문제 1-1: Entitlements 누락

**증상**:
```
앱 실행 시 즉시 Fallback 모드로 전환
Console: "⚠️ CloudKit 초기화 실패. 로컬 전용 모드로 실행합니다."
```

**원인**: `Musicon.entitlements` 파일이 없거나 잘못 설정됨

**확인 방법**:
```bash
# 1. 파일 존재 확인
cat Musicon/Musicon.entitlements

# 2. 내용 확인
grep -A 5 "icloud-services" Musicon/Musicon.entitlements
```

**해결 방법**:
```xml
<!-- Musicon.entitlements -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- CloudKit 서비스 활성화 -->
    <key>com.apple.developer.icloud-services</key>
    <array>
        <string>CloudKit</string>
    </array>

    <!-- Container ID -->
    <key>com.apple.developer.icloud-container-identifiers</key>
    <array>
        <string>iCloud.com.bear3745.Musicon</string>
    </array>

    <!-- Push Notifications -->
    <key>aps-environment</key>
    <string>production</string>
</dict>
</plist>
```

---

### 문제 1-2: Xcode Capabilities 미설정

**증상**:
```
빌드는 성공하지만 CloudKit 기능이 작동하지 않음
```

**확인 방법**:
1. Xcode 프로젝트 열기
2. TARGETS > Musicon 선택
3. Signing & Capabilities 탭
4. iCloud Capability 확인

**해결 방법**:
```
1. + Capability 버튼 클릭
2. "iCloud" 검색 후 추가
3. Services:
   ✅ CloudKit 체크
4. Containers:
   ✅ iCloud.com.bear3745.Musicon 체크
```

**스크린샷**:
```
Signing & Capabilities
├─ iCloud
│  ├─ Services
│  │  └─ ☑️ CloudKit
│  └─ Containers
│     └─ ☑️ iCloud.com.bear3745.Musicon
```

---

### 문제 1-3: Container ID 불일치

**증상**:
```
Console: "CKError: Container not found"
```

**확인 방법**:
```bash
# 1. Entitlements 확인
grep "iCloud.com" Musicon/Musicon.entitlements

# 2. CloudKitManager 확인
grep "containerIdentifier" Musicon/Utilities/CloudKitManager.swift
```

**해결 방법**:
```
두 위치의 Container ID가 정확히 일치해야 합니다:

1. Musicon.entitlements:
   iCloud.com.bear3745.Musicon

2. CloudKitManager.swift:
   private let containerIdentifier = "iCloud.com.bear3745.Musicon"

⚠️ 대소문자, 점(.), 하이픈(-) 모두 정확히 일치해야 함!
```

---

## 2. 계정 문제

### 문제 2-1: iCloud 미로그인

**증상**:
```
설정 > iCloud 동기화: "iCloud 계정 없음" (주황색)
CloudKitManager.accountStatus = .noAccount
```

**확인 방법**:
```
iPhone/iPad 설정 앱:
설정 > 상단의 사용자 이름
→ "iPhone에 로그인" 버튼이 보이면 미로그인 상태
```

**해결 방법**:
```
1. 설정 > iPhone에 로그인
2. Apple ID/암호 입력
3. 2단계 인증 완료
4. iCloud 활성화
5. Musicon 앱 재실행
```

**시뮬레이터에서**:
```
1. Settings > Sign in to your iPhone
2. Apple ID 입력
3. Two-factor authentication 완료
```

---

### 문제 2-2: iCloud Drive 비활성화

**증상**:
```
로그인은 되어 있지만 데이터 동기화 안됨
```

**확인 방법**:
```
설정 > [사용자 이름] > iCloud > iCloud Drive
→ 꺼져 있으면 문제
```

**해결 방법**:
```
1. 설정 > [사용자 이름] > iCloud
2. iCloud Drive 켜기
3. Musicon 토글 켜기
```

---

### 문제 2-3: 저장공간 부족

**증상**:
```
Console: "CKError: Quota exceeded"
일부 데이터만 동기화되고 멈춤
```

**확인 방법**:
```
설정 > [사용자 이름] > iCloud > 저장 공간 관리
→ 사용 가능한 공간 확인
```

**해결 방법**:
```
1. iCloud 저장공간 정리
2. 불필요한 백업 삭제
3. 사진/비디오 정리
4. 또는 iCloud+ 구독
```

---

## 3. 코드 문제

### 문제 3-1: cloudKitDatabase = .none

**증상**:
```
모든 데이터가 로컬에만 저장됨
CloudKit Dashboard에 아무것도 없음
```

**확인 방법**:
```swift
// MusiconApp.swift 확인
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = ???
```

**해결 방법**:
```swift
// ❌ 잘못된 설정
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .none

// ✅ 올바른 설정
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
```

**현재 Musicon 상태**:
```swift
// MusiconApp.swift:31
#if DEBUG
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic ✅
#else
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic ✅
#endif
```

---

### 문제 3-2: ModelConfiguration 누락

**증상**:
```
빌드는 되지만 CloudKit 연결 안됨
```

**확인 방법**:
```swift
// MusiconApp.swift에서 확인
let modelConfiguration = ModelConfiguration(
    schema: schema,
    cloudKitDatabase: ???  // 이 줄이 있는지 확인
)
```

**해결 방법**:
```swift
// ✅ 올바른 설정
let modelConfiguration = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    allowsSave: true,
    cloudKitDatabase: cloudKitConfig  // 반드시 필요!
)
```

---

### 문제 3-3: 모델이 Schema에 누락

**증상**:
```
일부 데이터만 동기화됨
특정 모델의 Record Type이 생성되지 않음
```

**확인 방법**:
```swift
// MusiconApp.swift
let schema = Schema([
    Song.self,
    SongSection.self,
    // ... 11개 모두 있는지 확인
])
```

**해결 방법**:
```swift
// ✅ 모든 모델 포함 확인
let schema = Schema([
    Song.self,                   // 1
    SongSection.self,            // 2
    Setlist.self,                // 3
    SetlistItem.self,            // 4
    SetlistItemSection.self,     // 5
    CustomSectionType.self,      // 6
    SectionDefault.self,         // 7
    SectionTemplate.self,        // 8
    TemplateSectionItem.self,    // 9
    SheetMusicAnnotation.self,   // 10
    SectionSticker.self          // 11
])
```

---

## 4. 네트워크 문제

### 문제 4-1: 인터넷 연결 없음

**증상**:
```
데이터가 로컬에만 저장됨
동기화 대기 중 상태로 멈춤
```

**확인 방법**:
```
1. 제어센터 > 비행기 모드 확인
2. Wi-Fi/셀룰러 데이터 연결 확인
3. 브라우저로 웹사이트 접속 테스트
```

**해결 방법**:
```
1. 비행기 모드 끄기
2. Wi-Fi 재연결
3. 셀룰러 데이터 활성화
4. 앱 재실행 (자동 동기화 시작)
```

---

### 문제 4-2: iCloud 서버 장애

**증상**:
```
Console: "CKError: Service unavailable"
CloudKitManager.accountStatus = .temporarilyUnavailable
```

**확인 방법**:
```
Apple System Status 페이지 확인:
https://www.apple.com/kr/support/systemstatus/

→ iCloud 항목이 녹색인지 확인
```

**해결 방법**:
```
1. Apple 서버 복구 대기
2. 나중에 다시 시도
3. 데이터는 로컬에 저장되어 있음
4. 서버 복구 후 자동 동기화됨
```

---

## 5. 권한 문제

### 문제 5-1: Apple Developer 계정 미활성화

**증상**:
```
Xcode: "No profiles for 'com.bear3745.Musicon' were found"
CloudKit Container를 찾을 수 없음
```

**확인 방법**:
```
https://developer.apple.com/account
→ 로그인 후 계정 상태 확인
```

**해결 방법**:
```
1. Apple Developer Program 가입
2. 연회비 결제 ($99/년)
3. 계정 활성화 대기 (24-48시간)
4. Xcode에서 Team 재선택
```

---

### 문제 5-2: Provisioning Profile 만료

**증상**:
```
Archive는 되지만 Upload 실패
"Provisioning profile expired"
```

**확인 방법**:
```
Xcode:
Preferences > Accounts > [Apple ID] > Manage Certificates
→ Provisioning Profiles 확인
```

**해결 방법**:
```
1. Xcode > Preferences > Accounts
2. Download Manual Profiles
3. 또는 "Automatically manage signing" 재활성화
```

---

### 문제 5-3: 스크린 타임 제한

**증상**:
```
CloudKitManager.accountStatus = .restricted
```

**확인 방법**:
```
설정 > 스크린 타임 > 콘텐츠 및 개인 정보 보호
→ iCloud 접근 제한 확인
```

**해결 방법**:
```
1. 설정 > 스크린 타임
2. 콘텐츠 및 개인 정보 보호 > 계정 변경사항
3. "허용" 선택
```

---

## 6. 환경 문제

### 문제 6-1: Development/Production 환경 불일치

**증상**:
```
Debug 빌드는 동기화되는데 Release 빌드는 안됨
또는 그 반대
```

**원인 분석**:
```
Debug 빌드 → Development Schema
Release 빌드 → Production Schema

Production Schema가 배포 안되면 Release에서 실패!
```

**확인 방법**:
```
CloudKit Dashboard:
1. Development 환경 → Record Types 확인
2. Production 환경 → Record Types 확인

Production에 없으면 문제!
```

**해결 방법**:
```
1. CloudKit Dashboard 접속
2. Environment: Development 선택
3. Schema > Record Types 확인 (11개 모두 있는지)
4. Deploy Schema Changes 클릭
5. Development → Production 선택
6. Deploy 클릭
7. Production 환경에서 Record Types 확인
```

---

### 문제 6-2: 시뮬레이터 vs 실기 차이

**증상**:
```
시뮬레이터에서는 되는데 실기에서 안됨
```

**원인**:
```
시뮬레이터와 실기가 다른 iCloud 계정 사용
또는 실기에서 iCloud 미로그인
```

**확인 방법**:
```
시뮬레이터: Settings > Apple ID 확인
실제 기기: 설정 > 사용자 이름 확인
→ 같은 Apple ID인지 확인
```

**해결 방법**:
```
1. 실제 기기에서 iCloud 로그인
2. 같은 Apple ID 사용
3. 양쪽 모두 앱 재실행
```

---

## 7. 데이터 모델 문제

### 문제 7-1: CloudKit 비호환 타입 사용

**증상**:
```
Console: "Cannot encode type XXX"
특정 필드가 CloudKit에 저장 안됨
```

**CloudKit 호환 타입**:
```swift
✅ 지원:
- String, Int, Double, Bool, Date, UUID
- Data
- Array<Codable>
- Optional 타입

❌ 미지원:
- Set → Array로 변환 필요
- enum 직접 저장 → rawValue 사용
- 복잡한 nested 구조
```

**확인 방법**:
```swift
// 문제가 되는 모델 찾기
// 예: enum을 직접 저장하는 경우

// ❌ 잘못된 사용
var type: SectionType  // enum 직접 저장

// ✅ 올바른 사용
var type: SectionType?  // Optional enum (rawValue로 저장됨)
```

**해결 방법**:
```swift
// enum은 Optional로 만들거나
var type: SectionType?

// 또는 rawValue를 별도로 저장
var typeRawValue: Int
var type: SectionType {
    get { SectionType(rawValue: typeRawValue) ?? .verse }
    set { typeRawValue = newValue.rawValue }
}
```

---

### 문제 7-2: Relationship 설정 누락

**증상**:
```
메인 엔티티는 저장되는데 관계된 엔티티는 안됨
예: Song은 저장되는데 SongSection은 안 보임
```

**확인 방법**:
```swift
// Song.swift
@Relationship(deleteRule: .cascade)
var sections: [SongSection]?  // 이 줄이 있는지 확인

// SongSection.swift
@Relationship(inverse: \Song.sections)
var song: Song?  // 이 줄이 있는지 확인
```

**해결 방법**:
```swift
// ✅ 양방향 Relationship 설정
// Song.swift
@Relationship(deleteRule: .cascade)
var sections: [SongSection]?

// SongSection.swift
@Relationship(inverse: \Song.sections)
var song: Song?
```

---

### 문제 7-3: 초기값 없는 필수 필드

**증상**:
```
모델 생성 시 크래시
Console: "Required attribute XXX is nil"
```

**확인 방법**:
```swift
// 문제가 되는 패턴
@Model
class Song {
    var title: String  // 초기값 없는 필수 필드
}
```

**해결 방법**:
```swift
// 방법 1: Optional로 만들기
var title: String?

// 방법 2: 기본값 제공
var title: String = ""

// 방법 3: init에서 필수 매개변수로
init(title: String) {
    self.title = title
}
```

---

## 디버깅 방법

### 1. Console 로그 확인

**Xcode Console에서 확인할 로그**:
```
✅ 성공 로그:
"🔧 개발 모드: CloudKit Development 환경 사용"
"✅ ModelContainer 생성 성공 (CloudKit 활성화)"
"📱 iCloud 계정 상태: 사용 가능"

⚠️ 경고 로그:
"⚠️ CloudKit 초기화 실패. 로컬 전용 모드로 실행합니다."
"📱 iCloud 계정 상태: iCloud 계정 없음"

❌ 에러 로그:
"CKError"로 시작하는 모든 로그
"NSPersistentCloudKitContainer" 관련 에러
```

**필터링 방법**:
```
Xcode Console에서:
1. 검색창에 "CloudKit" 입력
2. 또는 "CKError" 입력
3. 또는 "iCloud" 입력
```

---

### 2. CloudKit Dashboard 실시간 모니터링

**Development 환경 확인**:
```
1. https://icloud.developer.apple.com/dashboard/
2. Container: iCloud.com.bear3745.Musicon
3. Environment: Development

Schema 탭:
→ Record Types가 생성되는지 확인

Data 탭:
→ Records가 추가되는지 실시간 확인

Logs 탭:
→ 에러 로그 확인
```

---

### 3. CloudKit 디버그 로그 활성화

**코드 추가**:
```swift
// MusiconApp.swift에 추가
init() {
    // CloudKit 상세 로그 활성화
    UserDefaults.standard.set(true, forKey: "com.apple.coredata.CloudKitDebug")
}
```

**효과**:
```
Console에 더 많은 CloudKit 관련 로그 출력:
- 동기화 시작/완료
- Record 업로드/다운로드
- 에러 상세 정보
```

---

### 4. 네트워크 인터셉터로 확인

**Charles Proxy 또는 Proxyman 사용**:
```
1. 프록시 도구 설치
2. iOS 기기 연결
3. SSL 인증서 설치
4. iCloud 트래픽 확인
   - api.apple-cloudkit.com
   - CKUploadRequest/CKDownloadRequest
```

---

### 5. 단계별 테스트

**최소한의 테스트 시나리오**:
```swift
// Step 1: 계정 상태 확인
Task {
    await CloudKitManager.shared.checkAccountStatus()
    print("계정 상태: \(CloudKitManager.shared.accountStatus)")
}
// 기대: .available

// Step 2: 단일 데이터 생성
let song = Song(title: "테스트")
modelContext.insert(song)
try? modelContext.save()
// 기대: Console에 저장 성공 로그

// Step 3: CloudKit Dashboard 확인
// Development > Data > Records
// 기대: CD_Song 레코드 1개 생성됨

// Step 4: 다른 기기에서 확인
// 기대: 5-30초 내 동기화됨
```

---

## 체크리스트 요약

### 설정 체크리스트
- [ ] Musicon.entitlements 파일 존재
- [ ] CloudKit 서비스 활성화
- [ ] Container ID: iCloud.com.bear3745.Musicon
- [ ] Xcode Capabilities에 iCloud 추가
- [ ] Container 선택됨

### 계정 체크리스트
- [ ] iCloud 로그인됨
- [ ] iCloud Drive 활성화
- [ ] 저장공간 충분
- [ ] 스크린 타임 제한 없음

### 코드 체크리스트
- [ ] cloudKitDatabase = .automatic
- [ ] 11개 모델 모두 Schema에 포함
- [ ] Relationship 설정 완료
- [ ] CloudKit 호환 타입 사용

### 환경 체크리스트
- [ ] Development Schema 생성됨
- [ ] Production Schema 배포됨 (Release용)
- [ ] 네트워크 연결 정상
- [ ] Apple 서버 정상

---

## 긴급 문제 해결 순서

**우선순위 1: 기본 설정 확인** (5분)
```
1. 설정 > Apple ID → 로그인 확인
2. Xcode > Capabilities → iCloud 확인
3. MusiconApp.swift → cloudKitConfig 확인
```

**우선순위 2: Console 로그 분석** (5분)
```
1. Xcode Console 확인
2. "CKError" 검색
3. 에러 메시지 복사
4. 이 문서에서 검색
```

**우선순위 3: 환경 확인** (10분)
```
1. CloudKit Dashboard 접속
2. Development/Production 환경 확인
3. Record Types 존재 여부 확인
4. Schema 배포 필요 시 배포
```

**우선순위 4: Clean Build** (5분)
```
1. Clean Build Folder (⇧⌘K)
2. 앱 삭제
3. 재빌드 및 재설치
4. 테스트 데이터 생성
```

---

**마지막 업데이트**: 2025-01-11
**Musicon 버전**: 1.2.0
