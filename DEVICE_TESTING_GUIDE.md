# 실제 기기 테스트 가이드

## PhotosPicker 정상 동작 확인

### ⚠️ 중요: PhotosPicker는 권한 요청이 없습니다!

iOS 16+ PhotosPicker의 특징:
- **권한 팝업이 나타나지 않는 것이 정상**입니다
- 시스템 프로세스에서 실행되어 앱이 직접 사진에 접근하지 않음
- 사용자가 선택한 사진만 앱에 전달됨
- 개인정보 보호가 기본 내장되어 있음

## 실제 기기에서 앱 재설치 방법

### 1단계: 기기에서 앱 완전 삭제

**iPhone/iPad에서:**
1. 홈 화면에서 **Musicon** 앱 아이콘을 **길게 누르기**
2. **"앱 제거"** 선택
3. **"앱 삭제"** 선택 (중요: "홈 화면에서 제거"가 아님!)
4. 삭제 확인

### 2단계: Xcode에서 Clean Build

**Mac에서:**
```
1. Xcode 메뉴 → Product → Clean Build Folder
   (단축키: Shift + Command + K)
2. 빌드 완료까지 대기
```

### 3단계: 기기 다시 연결 및 빌드

**Mac에서:**
```
1. iPhone/iPad를 USB로 연결
2. Xcode 상단에서 연결된 기기 선택
3. Product → Run (Command + R)
4. 앱이 기기에 설치되고 자동 실행됨
```

### 4단계: PhotosPicker 테스트

**기기에서:**
1. 곡 추가 또는 기존 곡 선택
2. 악보 섹션으로 스크롤
3. **"사진"** 버튼 클릭
4. 확인 사항:
   - ✅ 바로 시스템 사진 선택 화면이 나타나야 함
   - ✅ "사진 라이브러리" 제목의 시스템 UI
   - ✅ 사진을 선택하면 바로 앱에 추가됨
   - ❌ 앱의 커스텀 모달이 나타나면 안 됨

## PhotosPicker 정상 동작 화면

**정상 동작:**
```
사진 버튼 클릭
    ↓
iOS 시스템 PhotosPicker UI 표시
    ↓
사진 선택 (최대 10장)
    ↓
선택 완료
    ↓
악보에 바로 추가
```

**PhotosPicker 시스템 UI 특징:**
- 상단에 "사진 라이브러리" 또는 "사진" 제목
- 최근 항목, 앨범 등 시스템 UI
- 사진 선택 체크마크
- 완료 버튼

## NSKeyedUnarchiveFromData 경고 해결

이 경고는 SwiftData 관련 경고이며, 앱 동작에는 영향을 주지 않습니다.

**경고 메시지:**
```
'NSKeyedUnarchiveFromData' should not be used for un-archiving
and will be removed in a future release
```

**원인:**
- SwiftData의 내부 구현에서 발생
- iOS/SwiftData 프레임워크 레벨의 경고
- 앱 코드 문제가 아님

**해결:**
- 현재는 무시해도 됨
- Apple이 향후 SwiftData 업데이트에서 수정할 예정

## 문제 해결 체크리스트

### PhotosPicker가 작동하지 않는 경우:

- [ ] 앱을 기기에서 완전히 삭제했는가?
- [ ] Xcode에서 Clean Build를 했는가?
- [ ] 기기를 다시 연결하고 빌드했는가?
- [ ] iOS 16 이상 버전인가? (설정 → 일반 → 정보)
- [ ] 기기가 신뢰되었는가? (잠금 해제 후 "신뢰" 선택)

### 여전히 커스텀 모달이 나타나는 경우:

1. **Xcode에서 기기 앱 삭제:**
   ```
   Window → Devices and Simulators
   → 연결된 기기 선택
   → Installed Apps에서 Musicon 찾기
   → "-" 버튼으로 삭제
   ```

2. **기기 재시작:**
   ```
   전원 버튼 + 볼륨 버튼 길게 누르기
   → 슬라이드하여 전원 끄기
   → 10초 대기
   → 전원 버튼으로 다시 켜기
   ```

3. **Xcode 재시작 및 다시 빌드**

## 정상 동작 확인

PhotosPicker가 정상적으로 작동하면:

✅ 권한 요청 팝업이 **나타나지 않음** (정상)
✅ "사진" 버튼 클릭 시 바로 시스템 UI 표시
✅ 사진 선택 후 즉시 악보에 추가
✅ 매끄러운 사용자 경험

## 참고 사항

- PhotosPicker는 iOS 16+에서만 사용 가능
- 기기 iOS 버전 확인: 설정 → 일반 → 정보 → iOS 버전
- 최소 요구사항: iOS 16.0 이상
