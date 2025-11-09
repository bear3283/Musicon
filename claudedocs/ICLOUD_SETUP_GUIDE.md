# iCloud CloudKit 동기화 설정 가이드

## 📋 목차
1. [현재 상태 확인](#1-현재-상태-확인)
2. [Xcode 프로젝트 설정](#2-xcode-프로젝트-설정)
3. [CloudKit Dashboard 설정](#3-cloudkit-dashboard-설정)
4. [코드 활성화](#4-코드-활성화)
5. [테스트 방법](#5-테스트-방법)
6. [문제 해결](#6-문제-해결)

---

## 1. 현재 상태 확인

### ✅ 이미 완료된 설정
- **Entitlements 파일**: `Musicon.entitlements` 생성 완료
- **CloudKit Container ID**: `iCloud.com.bear3745.Musicon` 설정됨
- **APS Environment**: `production` 설정됨
- **CloudKitManager**: 계정 상태 모니터링 코드 구현됨

### ⚠️ 현재 비활성화 상태
```swift
// MusiconApp.swift line 41
let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .none  // 비활성화됨
```

---

## 2. Xcode 프로젝트 설정

### Step 1: Signing & Capabilities 확인

1. **Xcode에서 프로젝트 열기**
   ```
   Musicon.xcodeproj 클릭
   ```

2. **Target 선택**
   - 좌측 네비게이터에서 `Musicon` 프로젝트 클릭
   - TARGETS에서 `Musicon` 선택

3. **Signing & Capabilities 탭**
   - Team 선택되어 있는지 확인
   - Bundle Identifier: `com.bear3745.Musicon`

4. **iCloud Capability 확인**
   - `+ Capability` 버튼 클릭 (이미 추가되어 있으면 Skip)
   - `iCloud` 검색 후 더블클릭
   - Services 섹션에서:
     - ✅ CloudKit 체크
   - Containers 섹션에서:
     - ✅ `iCloud.com.bear3745.Musicon` 체크

5. **Background Modes 확인** (선택사항 - 백그라운드 동기화용)
   - `+ Capability` 버튼 클릭
   - `Background Modes` 추가
   - ✅ Remote notifications 체크

### Step 2: Info.plist 확인

Info.plist에 자동으로 추가되었는지 확인:
```xml
<key>NSUbiquitousContainers</key>
<dict>
    <key>iCloud.com.bear3745.Musicon</key>
    <dict>
        <key>NSUbiquitousContainerIsDocumentScopePublic</key>
        <true/>
        <key>NSUbiquitousContainerName</key>
        <string>Musicon</string>
        <key>NSUbiquitousContainerSupportedFolderLevels</key>
        <string>Any</string>
    </dict>
</dict>
```

---

## 3. CloudKit Dashboard 설정

### Step 1: CloudKit Dashboard 접속

1. **웹 브라우저에서 접속**
   ```
   https://icloud.developer.apple.com/dashboard
   ```

2. **Apple ID로 로그인**
   - Apple Developer 계정으로 로그인

3. **Container 선택**
   - `iCloud.com.bear3745.Musicon` 클릭

### Step 2: Schema 초기화 (Development 환경)

⚠️ **중요**: 반드시 Development 환경에서 먼저 설정

1. **Development 환경 선택**
   - 상단의 Environment 드롭다운에서 `Development` 선택

2. **Schema 자동 생성 대기**
   - SwiftData는 첫 실행 시 자동으로 Schema를 CloudKit에 생성
   - 앱을 실행하기 전까지는 비어있음

### Step 3: Record Types 확인할 항목

앱 실행 후 다음 Record Types가 자동 생성되어야 합니다:

```
✅ CD_Song
   - title (String)
   - tempo (Int64)
   - key (String)
   - timeSignature (String)
   - notes (String, optional)
   - sheetMusicImages (Bytes, List)
   - createdAt (Date/Time)
   - updatedAt (Date/Time)

✅ CD_SongSection
   - type (Int64)
   - order (Int64)
   - customLabel (String, optional)
   - customName (String, optional)
   - relationshipTo_song (Reference)

✅ CD_Setlist
   - title (String)
   - date (Date/Time)
   - createdAt (Date/Time)
   - updatedAt (Date/Time)

✅ CD_SetlistItem
   - title (String)
   - key (String, optional)
   - tempo (Int64, optional)
   - timeSignature (String, optional)
   - notes (String, optional)
   - sheetMusicImages (Bytes, List)
   - order (Int64)
   - relationshipTo_setlist (Reference)

✅ CD_SetlistItemSection
   - type (Int64)
   - order (Int64)
   - customLabel (String, optional)
   - customName (String, optional)
   - relationshipTo_item (Reference)

✅ CD_CustomSectionType
   - name (String)
   - colorHex (String)
   - icon (String)

✅ CD_SectionDefault
   - sectionType (Int64)
   - buttonText (String)
```

### Step 4: Indexes 설정 (성능 최적화)

각 Record Type에 대해 다음 Indexes 추가 권장:

**CD_Song**:
- `recordName` (Queryable, Sortable)
- `modifiedTimestamp` (Queryable, Sortable)

**CD_Setlist**:
- `recordName` (Queryable, Sortable)
- `date` (Queryable, Sortable)
- `modifiedTimestamp` (Queryable, Sortable)

### Step 5: Security Roles (접근 권한 설정)

1. **Security 탭 클릭**

2. **Record Types 권한 설정**
   - 모든 Record Types에 대해:
     - ✅ World: Read (공개 읽기는 보통 비활성화)
     - ✅ Authenticated: Read, Write, Create
     - ✅ Creator: Read, Write, Delete

3. **기본 권한 설정**
   ```
   Authenticated Users:
   - Create: ✅ (새 레코드 생성 가능)
   - Read: ✅ (자신의 레코드 읽기 가능)
   - Write: ✅ (자신의 레코드 수정 가능)

   Creator:
   - Delete: ✅ (자신이 만든 레코드 삭제 가능)
   ```

### Step 6: Production으로 배포

Development에서 테스트 완료 후:

1. **Schema 배포**
   - Schema 탭에서 `Deploy to Production` 버튼 클릭
   - ⚠️ 한번 배포하면 되돌릴 수 없으니 신중히!

2. **Production 환경 확인**
   - Environment를 `Production`으로 변경
   - Schema가 정상적으로 배포되었는지 확인

---

## 4. 코드 활성화

### Step 1: MusiconApp.swift 수정

```swift
// MusiconApp.swift

var sharedModelContainer: ModelContainer = {
    let schema = Schema([
        Song.self,
        SongSection.self,
        Setlist.self,
        SetlistItem.self,
        SetlistItemSection.self,
        CustomSectionType.self,
        SectionDefault.self
    ])

    // ✅ CloudKit 환경별 설정
    #if DEBUG
    // Development 환경 (시뮬레이터/디버그 빌드)
    let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
    #else
    // Production 환경 (TestFlight/App Store)
    let cloudKitConfig: ModelConfiguration.CloudKitDatabase = .automatic
    #endif

    let modelConfiguration = ModelConfiguration(
        schema: schema,
        isStoredInMemoryOnly: false,
        allowsSave: true,
        cloudKitDatabase: cloudKitConfig
    )

    do {
        return try ModelContainer(for: schema, configurations: [modelConfiguration])
    } catch {
        print("❌ ModelContainer 생성 실패:")
        print("에러: \(error)")
        print("에러 설명: \(error.localizedDescription)")

        // CloudKit 초기화 실패 시 로컬 전용으로 폴백
        print("⚠️ CloudKit 초기화 실패. 로컬 전용 모드로 실행합니다.")
        let fallbackConfig = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        do {
            return try ModelContainer(for: schema, configurations: [fallbackConfig])
        } catch {
            fatalError("로컬 ModelContainer도 생성 실패: \(error)")
        }
    }
}()
```

### Step 2: 데이터 모델 CloudKit 호환성 확인

모든 모델이 CloudKit 호환 타입을 사용하는지 확인:

**✅ 지원되는 타입**:
- String, Int, Double, Bool, Date, UUID
- Data (이미지 등)
- Array<Codable>
- Optional 타입

**❌ 지원되지 않는 타입**:
- enum (원시값으로 저장해야 함)
- Set (Array로 변환)
- 복잡한 nested 구조

**현재 모델 확인 사항**:
```swift
// ✅ SongSection.swift - CloudKit 호환
var type: SectionType?  // enum은 옵셔널로, rawValue로 저장됨
var order: Int = 0      // 기본값 있음
var customLabel: String?  // 옵셔널

// ✅ Song.swift - CloudKit 호환
var sheetMusicImages: [Data] = []  // Data 배열
var createdAt: Date = Date()       // 기본값 있음
```

---

## 5. 테스트 방법

### Phase 1: Development 테스트 (시뮬레이터)

1. **Clean Build**
   ```
   Xcode > Product > Clean Build Folder (⇧⌘K)
   ```

2. **시뮬레이터 초기화**
   ```
   시뮬레이터 앱 삭제
   Device > Erase All Content and Settings...
   ```

3. **iCloud 로그인**
   ```
   시뮬레이터 > Settings > Sign in to your iPhone
   Apple ID 로그인
   ```

4. **앱 실행**
   ```
   Xcode에서 Run (⌘R)
   ```

5. **Schema 생성 확인**
   ```
   Console에서 로그 확인:
   ✅ "📱 iCloud 계정 상태: 사용 가능"

   CloudKit Dashboard 확인:
   Development > Schema > Record Types
   → CD_Song, CD_Setlist 등 생성 확인
   ```

6. **데이터 생성 및 동기화 테스트**
   ```
   a. 시뮬레이터에서 곡 생성
   b. CloudKit Dashboard > Data > Records
   c. CD_Song 레코드가 생성되었는지 확인
   ```

### Phase 2: 다중 디바이스 테스트

**필요한 것**:
- 같은 Apple ID로 로그인된 2개 이상의 디바이스
- 예: iPhone 실기 + iPad 시뮬레이터

**테스트 시나리오**:

1. **디바이스 A에서 데이터 생성**
   ```
   - 곡 3개 생성
   - 콘티 1개 생성 (곡 2개 추가)
   ```

2. **디바이스 B에서 확인**
   ```
   - 앱 실행 후 자동 동기화 대기 (보통 5-30초)
   - 곡 목록에 3개 표시되는지 확인
   - 콘티 목록에 1개 표시되는지 확인
   ```

3. **양방향 동기화 테스트**
   ```
   - 디바이스 B에서 곡 1개 추가 편집
   - 디바이스 A에서 변경사항 확인
   ```

4. **충돌 해결 테스트**
   ```
   - 비행기 모드로 오프라인 상태 만들기
   - 양쪽에서 같은 곡 편집
   - 온라인으로 전환 후 CloudKit의 자동 충돌 해결 확인
   ```

### Phase 3: Production 테스트 (TestFlight)

1. **Schema를 Production으로 배포**
   ```
   CloudKit Dashboard > Deploy to Production
   ```

2. **Archive & Upload**
   ```
   Xcode > Product > Archive
   Distribute App > TestFlight
   ```

3. **TestFlight에서 설치 및 테스트**
   ```
   실제 디바이스에서 TestFlight 설치
   동일한 테스트 시나리오 실행
   ```

---

## 6. 문제 해결

### 문제 1: "계정을 확인할 수 없습니다"

**원인**: iCloud 로그인 안됨 또는 네트워크 문제

**해결**:
```
1. 설정 > Apple ID > iCloud 확인
2. iCloud Drive 활성화되어 있는지 확인
3. Wi-Fi/셀룰러 연결 확인
```

### 문제 2: "Schema 초기화 실패"

**원인**: CloudKit Container가 없거나 권한 문제

**해결**:
```
1. CloudKit Dashboard에서 Container 존재 확인
2. Xcode > Signing & Capabilities 확인
3. Bundle ID와 Container ID 일치 확인
4. Clean Build Folder 후 재빌드
```

### 문제 3: "데이터가 동기화되지 않음"

**원인**: Schema가 Production으로 배포 안됨 또는 네트워크 문제

**해결**:
```
1. 환경 확인:
   - Debug 빌드: Development Schema 사용
   - Release/TestFlight: Production Schema 사용

2. CloudKit Dashboard > Data > Records 확인
   - 레코드가 생성되고 있는지 확인

3. Console 로그 확인:
   - "CKError" 검색
   - 에러 메시지 분석
```

### 문제 4: "Relationship이 깨짐"

**원인**: 외래 키 관계가 CloudKit에 제대로 반영 안됨

**해결**:
```swift
// SwiftData Relationship은 CloudKit Reference로 자동 매핑됨
// 확인 사항:

@Relationship(inverse: \Song.sections)
var song: Song?  // ✅ Optional

@Relationship(deleteRule: .cascade)
var sections: [SongSection]?  // ✅ Optional 배열

// CloudKit Dashboard에서 확인:
// CD_SongSection 레코드의 relationshipTo_song 필드
```

### 문제 5: "앱이 크래시"

**원인**: 호환되지 않는 데이터 타입 또는 Migration 실패

**해결**:
```
1. 앱 삭제 후 재설치
2. 시뮬레이터 초기화
3. CloudKit Dashboard에서 Development Data 삭제
4. 로컬 데이터베이스 삭제:
   ~/Library/Developer/CoreSimulator/.../Documents/
```

### 디버깅 팁

**CloudKit 로그 활성화**:
```swift
// MusiconApp.swift
init() {
    // CloudKit 디버그 로그 활성화
    UserDefaults.standard.set(true, forKey: "com.apple.coredata.CloudKitDebug")
}
```

**동기화 상태 모니터링**:
```swift
// 추가 구현 필요
NotificationCenter.default.addObserver(
    forName: NSPersistentCloudKitContainer.eventChangedNotification,
    object: nil,
    queue: .main
) { notification in
    print("🔄 CloudKit 이벤트: \(notification)")
}
```

---

## 7. 체크리스트

### 개발 시작 전
- [ ] Apple Developer 계정 활성화
- [ ] Xcode Signing 설정 완료
- [ ] iCloud Capability 추가
- [ ] CloudKit Dashboard 접속 확인

### Development 환경
- [ ] 시뮬레이터에 iCloud 로그인
- [ ] 앱 실행 후 Schema 자동 생성 확인
- [ ] CloudKit Dashboard에서 Record Types 확인
- [ ] 테스트 데이터 생성 및 동기화 확인

### Production 배포 전
- [ ] Development에서 충분한 테스트 완료
- [ ] Schema를 Production으로 배포
- [ ] Security Roles 설정 확인
- [ ] TestFlight 빌드 업로드
- [ ] 실제 디바이스에서 최종 테스트

### 앱 스토어 제출 전
- [ ] 여러 디바이스에서 동기화 테스트
- [ ] 오프라인/온라인 전환 테스트
- [ ] 데이터 충돌 시나리오 테스트
- [ ] iCloud 계정 없을 때 동작 확인

---

## 8. 참고 자료

**Apple 공식 문서**:
- [CloudKit Documentation](https://developer.apple.com/documentation/cloudkit)
- [SwiftData with CloudKit](https://developer.apple.com/documentation/swiftdata/cloudkit)
- [CloudKit Console Guide](https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitQuickStart/Introduction/Introduction.html)

**추가 학습 자료**:
- WWDC Videos: "CloudKit Best Practices"
- Apple Developer Forums: CloudKit 카테고리
- Stack Overflow: [cloudkit] 태그

---

## 다음 단계

이 가이드를 따라 설정을 완료한 후:

1. **MusiconApp.swift의 CloudKit 활성화**
2. **Development 환경에서 테스트**
3. **문제 발생 시 이 문서의 "문제 해결" 섹션 참고**
4. **Production 배포 전 충분한 테스트**

문제가 발생하면 Console 로그를 확인하고, 이 문서의 해당 섹션을 참고하세요.
