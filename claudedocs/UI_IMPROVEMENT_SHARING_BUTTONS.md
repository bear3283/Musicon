# UI 개선: 공유 기능 버튼 통합 설계

## 현재 상태 분석

### 곡 상세 화면 (SongDetailView.swift:33-42)
**현재 버튼 구성:**
- **편집 버튼**: 텍스트 버튼 ("편집" / "완료")
- 위치: 우측 상단 (`.topBarTrailing`)
- **총 1개 버튼**

### 콘티 상세 화면 (SetlistDetailView.swift:233-286)
**현재 버튼 구성 (HStack):**
1. **PDF 공유 버튼** (Menu): `square.and.arrow.up` 아이콘
   - 2가지 PDF 레이아웃 선택 (가로 2단 / 세로 1단)
   - PDF 생성 후 iOS 공유 시트로 전달
2. **악보 보기 버튼**: `music.note.list` 아이콘 (악보가 있을 때만 표시)
3. **편집 버튼**: `pencil` 아이콘 (일반 모드) / "완료" 텍스트 (편집 모드)
- **총 3개 버튼** (악보가 있을 때) / 2개 (악보 없을 때)

---

## 개선안: CloudKit 공유 버튼 추가

### 디자인 원칙
1. **일관성**: 곡과 콘티 모두 동일한 아이콘 스타일 사용
2. **직관성**: PDF는 문서 아이콘, 공유는 iOS 표준 공유 아이콘
3. **차별성**: 기존 PDF 공유와 CloudKit 공유를 명확히 구분
4. **접근성**: SF Symbols 사용으로 VoiceOver 지원 최적화

### SF Symbols 아이콘 선택

| 기능 | 아이콘 | 설명 |
|------|--------|------|
| **편집** | `pencil` | 이미 콘티에서 사용 중, 곡에도 적용하여 일관성 확보 |
| **CloudKit 공유** | `square.and.arrow.up` | iOS 표준 공유 아이콘, 사용자에게 가장 익숙 |
| **PDF 내보내기** | `arrow.down.doc` | 문서 다운로드를 직관적으로 표현 |
| **악보 보기** | `music.note.list` | 기존 유지 (명확한 의미 전달) |

#### 아이콘 대안 옵션
**PDF 아이콘 후보:**
- `arrow.down.doc` ⭐ **추천** - "PDF로 내보내기" 의미 명확
- `arrow.down.doc.fill` - 더 강조된 버전
- `doc.richtext` - 문서 형식 강조
- `doc.text` - 심플한 문서 아이콘

**공유 아이콘 후보:**
- `square.and.arrow.up` ⭐ **추천** - iOS 표준
- `person.2` - 사람들과 공유하는 느낌 (보조 옵션)
- `paperplane` - 전송하는 느낌 (보조 옵션)

---

## 개선된 UI 구성

### 곡 상세 화면 (SongDetailView)
**변경 후 버튼 구성 (2개):**

```swift
HStack(spacing: 12) {
    // 1. CloudKit 공유 버튼
    Button {
        showingCloudKitShare = true
    } label: {
        Label("공유", systemImage: "square.and.arrow.up")
            .labelStyle(.iconOnly)
    }
    .foregroundStyle(Color.accentGold)

    // 2. 편집 버튼
    Button {
        isEditing.toggle()
    } label: {
        if isEditing {
            Text("완료")
                .fontWeight(.semibold)
        } else {
            Label("편집", systemImage: "pencil")
                .labelStyle(.iconOnly)
        }
    }
    .foregroundStyle(Color.accentGold)
}
```

**버튼 순서 (왼쪽 → 오른쪽):**
1. **공유** (`square.and.arrow.up`)
2. **편집** (`pencil`) / 완료 (텍스트)

### 콘티 상세 화면 (SetlistDetailView)
**변경 후 버튼 구성 (4개):**

```swift
HStack(spacing: 12) {
    // 1. PDF 내보내기 버튼 (Menu 유지)
    Menu {
        Button {
            exportToPDF(layout: .landscape2Column)
        } label: {
            Label("가로 2단", systemImage: "rectangle.split.2x1")
        }
        Button {
            exportToPDF(layout: .portrait1Column)
        } label: {
            Label("세로 1단", systemImage: "rectangle.portrait")
        }
    } label: {
        Label("PDF 내보내기", systemImage: "arrow.down.doc")
            .labelStyle(.iconOnly)
    }
    .foregroundStyle(Color.accentGold)

    // 2. CloudKit 공유 버튼 (신규)
    Button {
        showingCloudKitShare = true
    } label: {
        Label("공유", systemImage: "square.and.arrow.up")
            .labelStyle(.iconOnly)
    }
    .foregroundStyle(Color.accentGold)

    // 3. 악보 보기 버튼 (기존 유지)
    if hasSheetMusic {
        Button {
            showingSheetMusicView = true
        } label: {
            Label("악보 보기", systemImage: "music.note.list")
                .labelStyle(.iconOnly)
        }
        .foregroundStyle(Color.accentGold)
    }

    // 4. 편집 버튼 (기존 유지)
    Button {
        withAnimation(.easeInOut(duration: 0.3)) {
            isEditing.toggle()
        }
    } label: {
        if isEditing {
            Text("완료")
                .fontWeight(.semibold)
        } else {
            Label("편집", systemImage: "pencil")
                .labelStyle(.iconOnly)
        }
    }
    .foregroundStyle(Color.accentGold)
}
```

**버튼 순서 (왼쪽 → 오른쪽):**
1. **PDF 내보내기** (`arrow.down.doc`) - Menu
2. **CloudKit 공유** (`square.and.arrow.up`) - 신규
3. **악보 보기** (`music.note.list`) - 조건부 표시
4. **편집** (`pencil`) / 완료 (텍스트)

---

## 버튼 배치 전략

### 정보 계층 구조 (Information Hierarchy)
1. **일차 작업** (Primary): PDF 내보내기, CloudKit 공유
   - 사용자가 가장 자주 사용할 기능
   - 왼쪽에 배치하여 접근성 향상
2. **이차 작업** (Secondary): 악보 보기
   - 맥락에 따른 기능 (악보가 있을 때만)
3. **상태 전환** (State Toggle): 편집 모드
   - 가장 오른쪽 배치 (iOS 관례)

### 시각적 균형
- **곡**: 2개 버튼 → 간결하고 깔끔
- **콘티**: 4개 버튼 → 기능이 많지만 균형있게 배치
- **일관성**: 편집 버튼은 항상 가장 오른쪽 위치

---

## 접근성 (Accessibility)

### VoiceOver 지원
```swift
// CloudKit 공유 버튼
.accessibilityLabel("곡 공유")
.accessibilityHint("CloudKit으로 다른 사용자와 곡을 공유합니다")

// PDF 내보내기 버튼
.accessibilityLabel("PDF 내보내기")
.accessibilityHint("콘티를 PDF 파일로 내보냅니다")

// 악보 보기 버튼 (기존 유지)
.accessibilityLabel("악보 보기")
.accessibilityHint("전체 콘티의 악보를 연속으로 봅니다")

// 편집 버튼 (기존 유지)
.accessibilityLabel(isEditing ? "완료" : "편집")
.accessibilityHint(isEditing ? "편집 모드를 종료합니다" : "편집 모드로 전환합니다")
```

### 한국어 지역화 (Localization)
```swift
// LocalizedString.swift에 추가 필요
static let actionShareCloudKit = "actionShareCloudKit" // "공유"
static let actionExportPDF = "actionExportPDF" // "PDF 내보내기"
static let a11ySongShareCloudKit = "a11ySongShareCloudKit" // "곡 공유"
static let a11ySongShareCloudKitHint = "a11ySongShareCloudKitHint" // "CloudKit으로..."
static let a11ySetlistExportPDF = "a11ySetlistExportPDF" // "PDF 내보내기"
static let a11ySetlistExportPDFHint = "a11ySetlistExportPDFHint" // "콘티를 PDF..."
```

---

## 사용자 경험 (UX) 플로우

### 곡 공유 플로우
```
1. 곡 상세 화면
   ↓
2. [공유] 버튼 탭
   ↓
3. AcceptShareView 또는 UICloudSharingController 표시
   ↓
4. 공유 옵션 선택 (메시지, 메일, AirDrop 등)
   ↓
5. 공유 완료 확인
```

### 콘티 공유 플로우
```
1. 콘티 상세 화면
   ↓
2. [공유] 버튼 탭 (PDF 아님!)
   ↓
3. AcceptShareView 또는 UICloudSharingController 표시
   ↓
4. 공유 옵션 선택
   ↓
5. 공유 완료 확인 (콘티 전체가 하나의 단위로 공유됨)
```

### PDF 내보내기 플로우 (기존 유지)
```
1. 콘티 상세 화면
   ↓
2. [PDF 내보내기] 버튼 탭
   ↓
3. Menu 표시: 가로 2단 / 세로 1단
   ↓
4. 레이아웃 선택
   ↓
5. PDF 생성 및 iOS 공유 시트 표시
```

---

## 구현 체크리스트

### Phase 1: 아이콘 변경 (기존 기능 유지)
- [ ] **SongDetailView.swift**
  - [ ] "편집" 텍스트 → `pencil` 아이콘으로 변경
  - [ ] HStack으로 버튼 그룹화 준비
  - [ ] 접근성 레이블 유지

- [ ] **SetlistDetailView.swift**
  - [ ] PDF 공유 Menu 아이콘: `square.and.arrow.up` → `arrow.down.doc`
  - [ ] 버튼 레이블 변경: "공유" → "PDF 내보내기"
  - [ ] Menu 항목 아이콘 추가 (가로 2단, 세로 1단)
  - [ ] 접근성 레이블 업데이트

### Phase 2: CloudKit 공유 버튼 추가 (UI만)
- [ ] **SongDetailView.swift**
  - [ ] CloudKit 공유 버튼 추가 (`square.and.arrow.up`)
  - [ ] `@State private var showingCloudKitShare = false` 추가
  - [ ] 버튼 순서: [공유, 편집]
  - [ ] 접근성 레이블 추가

- [ ] **SetlistDetailView.swift**
  - [ ] CloudKit 공유 버튼 추가 (`square.and.arrow.up`)
  - [ ] `@State private var showingCloudKitShare = false` 추가
  - [ ] 버튼 순서: [PDF, 공유, 악보, 편집]
  - [ ] 접근성 레이블 추가

### Phase 3: 지역화 (Localization)
- [ ] **LocalizedString.swift**
  - [ ] `actionShareCloudKit` 추가
  - [ ] `actionExportPDF` 추가
  - [ ] `a11ySongShareCloudKit` 추가
  - [ ] `a11ySongShareCloudKitHint` 추가
  - [ ] `a11ySetlistExportPDF` 추가
  - [ ] `a11ySetlistExportPDFHint` 추가

- [ ] **ko.lproj/Localizable.strings**
  - [ ] 한국어 번역 추가

- [ ] **en.lproj/Localizable.strings**
  - [ ] 영어 번역 추가

### Phase 4: CloudKit 공유 기능 연결 (구현 단계)
- [ ] CloudKitSharingService 연결
- [ ] Share 생성 로직 통합
- [ ] AcceptShareView 또는 UICloudSharingController 표시
- [ ] 에러 처리 및 로딩 상태 표시

---

## 시각적 비교

### 변경 전 vs 변경 후

**곡 상세 화면:**
```
[변경 전]
우측 상단: [편집]

[변경 후]
우측 상단: [🔼] [✏️]
           공유  편집
```

**콘티 상세 화면 (악보가 있을 때):**
```
[변경 전]
우측 상단: [🔼] [🎵] [✏️]
           PDF  악보  편집

[변경 후]
우측 상단: [📄⬇️] [🔼] [🎵] [✏️]
           PDF    공유  악보  편집
```

---

## 디자인 결정 근거

### 1. PDF 아이콘을 `arrow.down.doc`으로 선택한 이유
- ✅ "내보내기" 액션을 명확히 전달 (다운로드 화살표)
- ✅ "문서" 형식을 시각적으로 표현 (doc 아이콘)
- ✅ iOS 시스템 아이콘과 일관성 유지
- ✅ `square.and.arrow.up`과 명확히 구분됨

### 2. 공유 아이콘을 `square.and.arrow.up`으로 유지한 이유
- ✅ iOS 전역에서 사용되는 표준 공유 아이콘
- ✅ 사용자가 즉시 "공유" 기능으로 인식 가능
- ✅ UICloudSharingController와 시각적 일관성
- ✅ 학습 비용 없음 (익숙한 아이콘)

### 3. 편집 버튼을 가장 오른쪽에 배치한 이유
- ✅ iOS 관례: 편집/완료 버튼은 우측 상단
- ✅ 상태 전환 버튼은 고정 위치가 중요
- ✅ 사용자 기대치와 일치
- ✅ 다른 버튼들과의 시각적 분리

### 4. 버튼 순서 결정 근거 (콘티)
- **PDF → 공유 → 악보 → 편집**
- PDF와 공유: 외부로 내보내는 기능 (왼쪽 그룹)
- 악보: 내부 보기 기능 (중간)
- 편집: 상태 전환 (오른쪽 고정)

---

## 테스트 시나리오

### 기능 테스트
1. **곡 상세 화면**
   - [ ] 편집 버튼 아이콘 정상 표시
   - [ ] 공유 버튼 탭 시 적절한 동작 (미구현 상태 확인)
   - [ ] 편집 모드 전환 시 "완료" 텍스트 표시
   - [ ] 버튼 간격 및 정렬 확인

2. **콘티 상세 화면**
   - [ ] PDF 내보내기 아이콘 변경 확인
   - [ ] PDF Menu 정상 작동 (가로/세로 선택)
   - [ ] 공유 버튼 탭 시 적절한 동작
   - [ ] 악보 버튼 조건부 표시 확인
   - [ ] 편집 모드 전환 정상 작동
   - [ ] 4개 버튼 정렬 및 간격 확인

### 접근성 테스트
1. **VoiceOver 테스트**
   - [ ] 각 버튼의 레이블 정확히 읽힘
   - [ ] 힌트 메시지 적절히 제공
   - [ ] 버튼 순서대로 탐색 가능

2. **다이나믹 타입 테스트**
   - [ ] 큰 글씨 설정 시 버튼 크기 조정 확인
   - [ ] 아이콘 크기 적절히 확대

3. **다크 모드 테스트**
   - [ ] 아이콘 색상 정상 표시 (accentGold)
   - [ ] 대비율 충분

### 디바이스 테스트
- [ ] iPhone (다양한 크기)
- [ ] iPad
- [ ] 가로/세로 모드

---

## 예상 사용자 피드백 대응

### Q: PDF 버튼과 공유 버튼의 차이가 뭔가요?
**A:**
- **PDF 내보내기** (`arrow.down.doc`): 콘티를 PDF 파일로 변환하여 인쇄하거나 다른 앱으로 공유할 수 있습니다.
- **공유** (`square.and.arrow.up`): 콘티나 곡을 다른 Musicon 사용자와 직접 공유하여 그들의 라이브러리에 추가할 수 있습니다.

### Q: 버튼이 너무 많지 않나요?
**A:**
- 곡 화면: 2개 (간결함 유지)
- 콘티 화면: 4개 (기능이 많지만 그룹화로 정리)
- 각 버튼은 명확한 목적을 가지며, 자주 사용하는 기능입니다.

### Q: 아이콘만 보고 기능을 알 수 있을까요?
**A:**
- ✅ `arrow.down.doc`: "문서 내보내기" 직관적
- ✅ `square.and.arrow.up`: iOS 표준 "공유" 아이콘
- ✅ `music.note.list`: 악보 리스트 명확
- ✅ `pencil`: 편집 보편적 표현
- VoiceOver 사용자에게는 전체 레이블 제공

---

## 다음 단계

### 즉시 구현 가능 (Phase 1-2)
1. 아이콘 변경 작업 (기존 기능 유지)
2. CloudKit 공유 버튼 UI 추가 (동작 없이 준비만)
3. 지역화 문자열 추가

### CloudKit 공유 기능 구현 후 (Phase 4)
1. `showingCloudKitShare` 상태와 CloudKitSharingService 연결
2. AcceptShareView 또는 UICloudSharingController 통합
3. 에러 처리 및 로딩 상태 추가
4. 전체 플로우 테스트

### 설계 검토 포인트
- [ ] 아이콘 선택에 동의하시나요? (`arrow.down.doc` for PDF)
- [ ] 버튼 순서가 직관적인가요?
- [ ] 추가 개선사항이 있나요?

---

## 참고: SF Symbols 버전 호환성

사용된 모든 아이콘은 iOS 14+ 에서 사용 가능:
- `square.and.arrow.up` - iOS 13.0+
- `pencil` - iOS 13.0+
- `music.note.list` - iOS 13.0+
- `arrow.down.doc` - iOS 14.0+

**호환성 확인**: Musicon의 최소 배포 타겟이 iOS 14 이상인지 확인 필요.
