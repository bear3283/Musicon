# App Store Connect — 데이터 안전성 (v1.17.0)

> App Store Connect → 앱 → 개인정보 보호 섹션에 입력할 내용

---

## 1. 데이터 수집 여부

**앱이 데이터를 수집합니까?** → **아니오**

Musicon은 사용자 기기 및 iCloud에만 데이터를 저장합니다.
서버로 개인 데이터를 전송하거나 수집하지 않습니다.

---

## 2. iCloud 연동 데이터 범주

App Store Connect 개인정보 보호 질문에서 "iCloud" 항목을 설정할 때 참고:

| 데이터 종류 | 저장 위치 | 용도 |
|---|---|---|
| 곡 정보 (제목, 키, BPM, 박자, 구조) | iCloud (SwiftData + CloudKit) | 앱 기능 |
| 셋리스트 및 셋리스트 아이템 | iCloud (SwiftData + CloudKit) | 앱 기능 |
| 악보 이미지 | iCloud (SwiftData + CloudKit) | 앱 기능 |
| 핀 (위치, 라벨, 색상) | iCloud (SwiftData + CloudKit) | 앱 기능 |
| 필기 어노테이션 (PKDrawing 데이터) | iCloud (SwiftData + CloudKit) | 앱 기능 |
| 태그, 폴더 | iCloud (SwiftData + CloudKit) | 앱 기능 |
| 앱 설정 (AppStorage) | 기기 로컬 (UserDefaults) | 앱 기능 |

- 모든 iCloud 데이터는 **사용자 본인의 iCloud 계정**에만 저장됩니다.
- Apple 외 제3자 서버로는 어떠한 데이터도 전송되지 않습니다.
- 광고, 분석, 추적 SDK 없음.

---

## 3. App Store Connect 입력 가이드

### 개인정보 보호 유형 선택
- **수집하는 데이터 유형**: 없음 (제3자 수집 없음)
- **사용자 데이터 추적**: 아니오
- **개인정보 보호 링크**: 필요시 GitHub Pages 또는 별도 페이지 등록

### 앱 개인정보 보호 관행 (Privacy Nutrition Label)
앱이 수집하는 데이터 없음 → "데이터가 수집되지 않습니다" 표시

---

## 4. 개인정보 처리방침 URL (선택사항)

앱 내에서 iCloud를 통해 사용자 데이터를 동기화하므로,
App Store Connect에서 Privacy Policy URL 등록을 권장합니다.
간단한 내용으로 GitHub Pages나 Notion 페이지를 만들어 등록하세요.

예시 내용:
> Musicon collects no personal data. All user data (songs, setlists, pins, handwriting) is stored exclusively in the user's own iCloud account and never transmitted to any third-party server.

---

*작성일: 2026-03-24 | 버전: 1.17.0 (build 7)*
