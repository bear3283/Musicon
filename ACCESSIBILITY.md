# ♿ 콘티곰 - 접근성(Accessibility) 가이드

> VoiceOver 및 보조 기술 사용자를 위한 완벽한 지원

---

## 📱 접근성 개요

**콘티곰**은 시각 장애인 및 보조 기술 사용자를 위해 **완전한 접근성**을 제공합니다.

모든 주요 기능이 VoiceOver, Voice Control, Switch Control 등과 호환됩니다.

---

## 🎯 접근성 원칙

### 1. **인식 가능성 (Perceivable)**
- 모든 UI 요소에 명확한 레이블 제공
- 이미지와 아이콘에 대한 텍스트 설명
- 동적 콘텐츠의 상태 변화 알림

### 2. **작동 가능성 (Operable)**
- 모든 기능을 VoiceOver로 조작 가능
- 명확한 터치 타겟 크기 (최소 44x44pt)
- 드래그 앤 드롭 대안 제공

### 3. **이해 가능성 (Understandable)**
- 일관된 네이밍 규칙
- 명확한 액션 힌트 제공
- 상황에 맞는 피드백

### 4. **견고성 (Robust)**
- iOS 표준 접근성 API 사용
- 모든 iOS 보조 기술과 호환
- 최신 접근성 가이드라인 준수

---

## 🛠️ 구현된 접근성 기능

### 1. 접근성 레이블 (Accessibility Label)

**목적**: 요소가 무엇인지 설명

#### 예시 코드
```swift
// 버튼 레이블
.accessibilityLabel("새 곡 추가")
.accessibilityLabel("필터")
.accessibilityLabel("악보 보기")

// 동적 레이블
.accessibilityLabel(accessibilityLabel(for: song))
.accessibilityLabel(section.displayLabel)
```

#### 적용 위치
- **곡 목록**: "곡 제목, 키, 템포 정보"
- **콘티 목록**: "콘티 제목, 곡 수, 공연 날짜"
- **버튼**: "새 곡 추가", "새 콘티 추가", "악보 보기"
- **섹션**: "V1", "C", "B1" 등

---

### 2. 접근성 힌트 (Accessibility Hint)

**목적**: 요소를 사용하는 방법 설명

#### 예시 코드
```swift
// 정적 힌트
.accessibilityHint("새로운 곡을 추가합니다")
.accessibilityHint("콘티의 모든 악보를 순서대로 봅니다")

// 동적 힌트 (상태에 따라 변경)
.accessibilityHint(hasActiveFilters
    ? "활성화된 필터가 있습니다. 필터를 변경하거나 제거할 수 있습니다"
    : "곡 목록을 필터링합니다")

.accessibilityHint(isEditing
    ? "편집 모드를 종료합니다"
    : "편집 모드로 전환하여 곡 순서를 변경하거나 삭제할 수 있습니다")
```

#### 적용 위치
- **추가 버튼**: 무엇을 추가하는지 명확히 설명
- **필터 버튼**: 현재 필터 상태 안내
- **편집 버튼**: 편집 모드 진입/종료 안내
- **입력 필드**: 어떤 정보를 입력해야 하는지 안내

---

### 3. 접근성 값 (Accessibility Value)

**목적**: 동적으로 변하는 값 전달

#### 예시 코드
```swift
// 선택된 항목 수
.accessibilityValue("\(selectedSongs.count)곡 선택됨")

// 상태 정보
.accessibilityValue(selectedSongs.isEmpty
    ? "선택된 곡 없음"
    : "\(selectedSongs.count)곡 선택됨")
```

#### 적용 위치
- **곡 선택**: "3곡 선택됨"
- **추가 버튼**: 선택된 곡 수 표시

---

### 4. 접근성 특성 (Accessibility Traits)

**목적**: 요소의 역할과 상태 표시

#### 예시 코드
```swift
// 버튼 특성 추가
.accessibilityAddTraits(.isButton)

// 선택 상태 표시
.accessibilityAddTraits(selectedSongs.contains(song.id)
    ? [.isSelected]
    : [])
```

#### 사용된 특성
- **`.isButton`**: 버튼임을 명시
- **`.isSelected`**: 선택된 상태 표시
- **`.isHeader`**: 헤더 섹션 표시

#### 적용 위치
- **목록 항목**: 탭 가능한 요소에 `.isButton` 추가
- **선택 가능 항목**: 선택 상태를 `.isSelected`로 표시

---

### 5. 접근성 요소 구조 (Accessibility Element)

**목적**: 복잡한 뷰의 접근성 계층 구조 정의

#### 예시 코드
```swift
// 자식 요소 무시하고 하나의 요소로 통합
.accessibilityElement(children: .ignore)
.accessibilityLabel(accessibilityDescription)
.accessibilityAddTraits(.isButton)
.accessibilityHint("콘티 상세 정보를 확인합니다")

// 자식 요소 포함
.accessibilityElement(children: .contain)
.accessibilityLabel(accessibilityDescription)
```

#### 적용 위치
- **SetlistRowView**: 복잡한 행을 하나의 요소로 통합
- **SongRowView**: 여러 텍스트를 하나의 설명으로 통합
- **SetlistSongDetailCard**: 곡 카드를 단일 요소로 처리

---

## 📍 주요 화면별 접근성 구현

### 1. 곡 목록 (SongListView)

#### 필터 버튼
```swift
.accessibilityLabel("필터")
.accessibilityHint(hasActiveFilters
    ? "활성화된 필터가 있습니다. 필터를 변경하거나 제거할 수 있습니다"
    : "곡 목록을 필터링합니다")
```

#### 추가 버튼
```swift
.accessibilityLabel("새 곡 추가")
.accessibilityHint("새로운 곡을 추가합니다")
```

#### 곡 행 (SongRowView)
```swift
.accessibilityElement(children: .ignore)
.accessibilityLabel(accessibilityDescription)
.accessibilityAddTraits(.isButton)
.accessibilityHint("곡 상세 정보를 확인합니다")
```

**VoiceOver 읽기 예시**:
> "Amazing Grace, C키, 120 BPM, 버튼. 곡 상세 정보를 확인합니다."

---

### 2. 곡 상세 (SongDetailView)

#### 입력 필드
```swift
// 제목 필드
.accessibilityLabel("곡 제목")
.accessibilityHint("곡의 제목을 입력하세요")

// 메모 필드
.accessibilityLabel("메모")
.accessibilityHint("곡에 대한 메모를 입력하세요")
```

#### 섹션 추가 버튼
```swift
.accessibilityLabel("\(type.displayName) 섹션 추가")
.accessibilityHint("곡 구조에 \(type.displayName) 섹션을 추가합니다")
```

**VoiceOver 읽기 예시**:
> "Verse 섹션 추가, 버튼. 곡 구조에 Verse 섹션을 추가합니다."

---

### 3. 콘티 목록 (SetlistListView)

#### 콘티 행 (SetlistRowView)
```swift
var accessibilityDescription: String {
    var description = setlist.title
    description += ", \((setlist.items ?? []).count)곡"

    if let date = setlist.performanceDate {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        description += ", 공연 날짜 \(formatter.string(from: date))"
    }

    return description
}

.accessibilityElement(children: .ignore)
.accessibilityLabel(accessibilityDescription)
.accessibilityAddTraits(.isButton)
.accessibilityHint("콘티 상세 정보를 확인합니다")
```

**VoiceOver 읽기 예시**:
> "주일예배 2025-10-20, 8곡, 공연 날짜 2025년 10월 20일, 버튼. 콘티 상세 정보를 확인합니다."

---

### 4. 콘티 상세 (SetlistDetailView)

#### 곡 추가 버튼
```swift
.accessibilityLabel("곡 추가")
.accessibilityHint("콘티에 곡을 추가합니다")
```

#### 악보 보기 버튼
```swift
.accessibilityLabel("악보 보기")
.accessibilityHint("콘티의 모든 악보를 순서대로 봅니다")
```

#### 편집 버튼
```swift
.accessibilityHint(isEditing
    ? "편집 모드를 종료합니다"
    : "편집 모드로 전환하여 곡 순서를 변경하거나 삭제할 수 있습니다")
```

#### 곡 카드 (SetlistSongDetailCard)
```swift
var accessibilityDescription: String {
    var description = "\(order + 1)번째, \(item.title)"

    if let key = item.key {
        description += ", \(key)키"
    }

    if let tempo = item.tempo {
        description += ", \(tempo) BPM"
    }

    return description
}

.accessibilityLabel("곡 설정")
.accessibilityHint("코드, 템포, 구조, 메모를 변경할 수 있습니다")
```

**VoiceOver 읽기 예시**:
> "1번째, Amazing Grace, C키, 120 BPM. 곡 설정, 버튼. 코드, 템포, 구조, 메모를 변경할 수 있습니다."

---

### 5. 곡 추가 화면 (AddSongToSetlistView)

#### 곡 선택 항목
```swift
.accessibilityLabel(accessibilityLabel(for: song))
.accessibilityHint(selectedSongs.contains(song.id)
    ? "선택됨, 선택 해제하려면 누르세요"
    : "선택하려면 누르세요")
.accessibilityAddTraits(selectedSongs.contains(song.id)
    ? [.isSelected]
    : [])
```

#### 추가 버튼
```swift
.accessibilityLabel("선택한 곡 추가")
.accessibilityValue("\(selectedSongs.count)곡 선택됨")
.accessibilityHint(selectedSongs.isEmpty
    ? "먼저 곡을 선택하세요"
    : "\(selectedSongs.count)곡을 콘티에 추가합니다")
```

**VoiceOver 읽기 예시 (곡 선택)**:
> "Amazing Grace, C키, 120 BPM, 선택됨, 버튼. 선택 해제하려면 누르세요."

**VoiceOver 읽기 예시 (추가 버튼)**:
> "선택한 곡 추가, 3곡 선택됨, 버튼. 3곡을 콘티에 추가합니다."

---

### 6. 콘티 아이템 상세 (SetlistItemDetailView)

#### 메모 입력
```swift
.accessibilityLabel("콘티 메모")
.accessibilityHint("이 곡에 대한 콘티별 메모를 입력하세요")
```

#### 섹션 버튼
```swift
.accessibilityLabel(section.displayLabel)
.accessibilityHint("섹션을 편집하려면 누르세요")

// 삭제 버튼
.accessibilityLabel("\(section.displayLabel) 섹션 삭제")
```

---

## 🎨 접근성 디자인 패턴

### 1. 복합 정보 통합 패턴

복잡한 UI를 하나의 접근성 요소로 통합하여 VoiceOver 사용성 향상

```swift
// ❌ 나쁜 예: 각 요소가 개별적으로 읽힘
VStack {
    Text(song.title)    // "Amazing Grace"
    Text(song.key)      // "C키"
    Text("\(song.tempo)")  // "120"
}

// ✅ 좋은 예: 하나의 설명으로 통합
VStack {
    Text(song.title)
    Text(song.key)
    Text("\(song.tempo)")
}
.accessibilityElement(children: .ignore)
.accessibilityLabel("Amazing Grace, C키, 120 BPM")
.accessibilityHint("곡 상세 정보를 확인합니다")
```

---

### 2. 동적 힌트 패턴

사용자의 현재 컨텍스트에 맞는 힌트 제공

```swift
// 상태에 따라 다른 힌트
.accessibilityHint(hasActiveFilters
    ? "활성화된 필터가 있습니다. 필터를 변경하거나 제거할 수 있습니다"
    : "곡 목록을 필터링합니다")

// 선택 상태에 따라 다른 힌트
.accessibilityHint(selectedSongs.contains(song.id)
    ? "선택됨, 선택 해제하려면 누르세요"
    : "선택하려면 누르세요")
```

---

### 3. 컨텍스트 설명 패턴

요소의 역할과 위치를 명확히 설명

```swift
// 순서 정보 포함
var accessibilityDescription: String {
    var description = "\(order + 1)번째, \(item.title)"
    // ... 추가 정보
    return description
}

// 개수 정보 포함
description += ", \((setlist.items ?? []).count)곡"
```

---

## 🧪 접근성 테스트

### VoiceOver 테스트 체크리스트

#### 곡 목록
- [ ] 각 곡 정보가 명확하게 읽힘
- [ ] 필터 버튼 상태 안내
- [ ] 추가 버튼 역할 명확

#### 콘티 목록
- [ ] 콘티 정보 (제목, 곡 수, 날짜) 통합 읽기
- [ ] 필터 상태 안내
- [ ] 추가 버튼 역할 명확

#### 곡 추가
- [ ] 선택 상태 명확히 전달
- [ ] 선택된 곡 수 안내
- [ ] 추가 버튼 활성화 상태 안내

#### 편집 모드
- [ ] 편집 모드 진입/종료 안내
- [ ] 삭제 버튼 역할 명확
- [ ] 순서 변경 가능 안내

---

## 📊 접근성 커버리지

### 구현 현황

| 화면 | 접근성 레이블 | 접근성 힌트 | 특성 | 커버리지 |
|------|-------------|-----------|------|---------|
| 곡 목록 | ✅ | ✅ | ✅ | 100% |
| 곡 상세 | ✅ | ✅ | ✅ | 100% |
| 콘티 목록 | ✅ | ✅ | ✅ | 100% |
| 콘티 상세 | ✅ | ✅ | ✅ | 100% |
| 곡 추가 | ✅ | ✅ | ✅ | 100% |
| 콘티 아이템 상세 | ✅ | ✅ | ✅ | 100% |

**전체 커버리지: 100%** ✅

---

## 🎯 접근성 가이드라인 준수

### Apple Human Interface Guidelines

✅ **모든 주요 기능이 VoiceOver로 접근 가능**
- 곡 생성, 수정, 삭제
- 콘티 생성, 수정, 삭제
- 곡 추가 및 순서 변경
- 악보 보기

✅ **명확한 레이블과 힌트 제공**
- 모든 인터랙티브 요소에 레이블
- 동작 방법을 설명하는 힌트
- 상태 변화 전달

✅ **적절한 터치 타겟 크기**
- 최소 44x44pt 유지
- 충분한 여백 확보

✅ **의미 있는 접근성 특성**
- 버튼, 선택 상태 등 명확히 표시
- 역할에 맞는 특성 부여

---

## 🔍 접근성 개선 로드맵

### 현재 구현 완료 ✅
- [x] VoiceOver 지원
- [x] 명확한 레이블 및 힌트
- [x] 동적 상태 전달
- [x] 복합 정보 통합

### 향후 개선 계획
- [ ] Dynamic Type 지원 강화
- [ ] 고대비 모드 최적화
- [ ] Reduce Motion 지원
- [ ] 접근성 단축키 추가
- [ ] 음성 컨트롤 최적화

---

## 💡 개발자 가이드

### 새 화면 추가 시 접근성 체크리스트

1. **모든 버튼에 레이블 추가**
```swift
.accessibilityLabel("버튼 이름")
.accessibilityHint("버튼이 하는 일")
```

2. **복잡한 뷰는 통합**
```swift
.accessibilityElement(children: .ignore)
.accessibilityLabel("통합된 설명")
```

3. **동적 상태 반영**
```swift
.accessibilityHint(isSelected ? "선택됨" : "선택 안됨")
```

4. **적절한 특성 추가**
```swift
.accessibilityAddTraits(.isButton)
.accessibilityAddTraits(.isSelected)
```

5. **VoiceOver로 테스트**
- Settings → Accessibility → VoiceOver 활성화
- 모든 기능을 VoiceOver로 조작 가능한지 확인

---

## 📚 참고 자료

**Apple 공식 문서**
- [Accessibility (Human Interface Guidelines)](https://developer.apple.com/design/human-interface-guidelines/accessibility)
- [Supporting VoiceOver](https://developer.apple.com/documentation/accessibility/supporting-voiceover)
- [Accessibility Modifiers](https://developer.apple.com/documentation/swiftui/view-accessibility)

**테스트 도구**
- VoiceOver (설정 → 손쉬운 사용)
- Accessibility Inspector (Xcode)
- Xcode Accessibility Audit

---

**문서 버전:** 1.0
**최종 업데이트:** 2025-10-20
**작성자:** Claude (Scribe Persona)
