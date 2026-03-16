# App Store 배포 가이드 — Musicon v1.15.0

> 작성일: 2026-03-17 | 버전: 1.15.0 (Build 5)

---

## 변경 요약

| 항목 | 내용 |
|------|------|
| 버전 | 1.14.x → **1.15.0** |
| 빌드 번호 | 4 → **5** |
| 신규 기능 | 스페인어/포르투갈어 지원, 퍼포먼스 다크 모드, 화면 켜짐 유지, 온보딩 |
| 지원 언어 | ko, en → **ko, en, es, pt-BR** |

---

## 배포 체크리스트

### 1. Xcode 빌드
- [ ] `MARKETING_VERSION` = `1.15.0` 확인 (project.pbxproj 양쪽 config)
- [ ] `CURRENT_PROJECT_VERSION` = `5` 확인
- [ ] Archive → Validate → Distribute to App Store Connect
- [ ] 기기 테스트: iPhone (실기기) + iPad (실기기 또는 시뮬레이터)

### 2. 언어/현지화 확인
- [ ] 스페인어로 기기 변경 후 앱 실행 → UI 전체 스페인어 표시 확인
- [ ] 포르투갈어(브라질)로 변경 후 확인
- [ ] 온보딩 3페이지 각 언어별 텍스트 확인
- [ ] 악보 뷰어 섹션 배지 언어 확인

### 3. 퍼포먼스 기능 확인
- [ ] 악보 뷰어 진입 시 화면 꺼짐 방지 활성화 확인
- [ ] 악보 뷰어 종료 시 화면 꺼짐 방지 해제 확인
- [ ] 달(moon) 버튼 탭 → 순수 검정 배경 전환 확인
- [ ] 다크 모드 상태 앱 재시작 후에도 유지 확인

### 4. App Store Connect 메타데이터

#### 업로드할 파일 (fastlane/metadata/)
```
en-US/
  name.txt           ✅ "Musicon - Setlist & Sheet Music"
  subtitle.txt       ✅ "Setlist Maker for Musicians"
  description.txt    ✅ 영어 앱 설명
  keywords.txt       ✅ setlist maker, sheet music, band, worship, gig planner...
  promotional_text.txt ✅ 신기능 프로모션
  release_notes.txt  ✅ v1.15.0 업데이트 내역

ko/
  name.txt           ✅ "Musicon - 셋리스트 & 악보"
  subtitle.txt       ✅ "뮤지션을 위한 셋리스트 메이커"
  description.txt    ✅ 한국어 앱 설명
  keywords.txt       ✅ 찬양콘티, 악보앱, 셋리스트...
  promotional_text.txt ✅ 신기능 프로모션
  release_notes.txt  ✅ v1.15.0 업데이트 내역

es-ES/
  name.txt           ✅ "Musicon - Setlist y Partituras"
  subtitle.txt       ✅ "Creador de Setlists para Músicos"
  description.txt    ✅ 스페인어 앱 설명
  keywords.txt       ✅ lista de canciones, hoja de música...
  promotional_text.txt ✅ 신기능 프로모션
  release_notes.txt  ✅ v1.15.0 업데이트 내역

pt-BR/
  name.txt           ✅ "Musicon - Setlist e Partituras"
  subtitle.txt       ✅ "Criador de Setlists para Músicos"
  description.txt    ✅ 포르투갈어 앱 설명
  keywords.txt       ✅ lista de músicas, app de louvor...
  promotional_text.txt ✅ 신기능 프로모션
  release_notes.txt  ✅ v1.15.0 업데이트 내역
```

#### fastlane으로 메타데이터 업로드
```bash
cd /path/to/Musicon
bundle exec fastlane upload_metadata
```

### 5. 스크린샷

#### 필수 스크린샷 크기
| 기기 | 크기 | 비고 |
|------|------|------|
| iPhone 6.9" (16 Pro Max) | 1320×2868 px | **필수** |
| iPhone 6.5" (14 Plus 등) | 1242×2688 px | 선택 (6.9"로 대체 가능) |
| iPad Pro 13" | 2064×2752 px | **필수** |
| iPad Pro 12.9" | 2048×2732 px | 선택 |

#### 촬영 계획 (5장 × 4개 언어)
| 번호 | 화면 | 설명 |
|------|------|------|
| 01 | 곡 라이브러리 | 곡 목록 (샘플 곡 있는 상태) |
| 02 | 셋리스트 목록 | 셋리스트 카드 목록 |
| 03 | 셋리스트 상세 | 곡 목록 + 키/템포 정보 |
| 04 | 악보 뷰어 | 악보 전체화면 (공연 모드) |
| 05 | 퍼포먼스 다크 모드 | 순수 검정 배경 야간 모드 |

#### fastlane snapshot 실행 (자동 촬영)
```bash
# MusiconUITests 타겟을 Xcode에 추가 후 실행:
bundle exec fastlane screenshots

# 개별 실행:
bundle exec fastlane snapshot
```

> ⚠️ **수동 선행 작업**: Xcode에서 `MusiconUITests` UI Test 타겟을 추가하고
> `MusiconUITests/MusiconScreenshots.swift`, `SnapshotHelper.swift` 를 타겟에 포함시켜야 합니다.

#### 수동 스크린샷 (fastlane 없이)
1. iPhone 16 Pro Max 시뮬레이터 실행
2. 각 화면으로 이동 후 `Cmd+S` (시뮬레이터 스크린샷)
3. `~/Desktop`에 저장됨
4. `fastlane/screenshots/en-US/iPhone16ProMax/` 등으로 이동

### 6. App Review 정보

| 항목 | 내용 |
|------|------|
| 로그인 필요 | 아니오 (iCloud만 사용) |
| 특별 설정 | 없음 |
| 데모 계정 | 불필요 |
| Notes | "앱은 iCloud 동기화를 사용합니다. 인터넷 연결 없어도 기본 기능 사용 가능합니다." |

---

## ASO 키워드 전략 (v1.15.0)

### 영어 (en-US) — 글로벌 공략
```
setlist maker, sheet music, band, worship, gig planner,
band sheet music, worship song manager, song list, music notes, performance
```
**포커스**: Setlist Maker + Worship + Band — 검색량 높은 키워드 중심

### 한국어 (ko) — 현재 주력 시장
```
찬양콘티, 악보앱, 셋리스트, 밴드세트리스트, 찬양팀,
코드차트, 악보관리, 콘티, 음악앱, 공연관리
```
**포커스**: 찬양콘티 + 악보앱 — 한국 예배/찬양 씬 특화

### 스페인어 (es-ES) — 스페인어권 예배 시장
```
lista de canciones, hoja de música, setlist, banda, alabanza,
acordes, música para banda, canciones, actuación, partituras
```

### 포르투갈어 (pt-BR) — 브라질 최대 교회 시장
```
lista de músicas, app de louvor, setlist, banda, louvor,
cifras, músicas para banda, partituras, performance, adoração
```

---

## 스크린샷 언어별 촬영 설명 텍스트 (오버레이용)

스크린샷에 설명 텍스트를 오버레이할 경우 아래 카피 사용:

### 영어
1. **Your Song Library** — Organize every song with key, tempo & structure
2. **Build Setlists Fast** — Tap songs from your library, done in seconds
3. **Per-Song Snapshot** — Change key or tempo without touching the original
4. **Full-Screen Performance** — Swipe through sheet music on stage
5. **Night Performance Mode** — Pure black background. Screen stays on.

### 한국어
1. **모든 곡을 한 곳에** — 키, 템포, 구조까지 완벽 정리
2. **빠른 셋리스트 제작** — 곡 선택만으로 순식간에 완성
3. **공연별 독립 편집** — 원본 건드리지 않고 키/템포 자유 변경
4. **전체화면 악보 보기** — 무대에서 스와이프로 넘기는 악보
5. **야간 공연 다크 모드** — 순수 검정 배경, 화면 꺼짐 방지

### 스페인어
1. **Tu biblioteca musical** — Organiza canciones con tonalidad, tempo y estructura
2. **Crea setlists rápido** — Solo toca canciones de tu biblioteca
3. **Edición independiente** — Cambia tono sin afectar el original
4. **Actuación en pantalla completa** — Desliza partituras en el escenario
5. **Modo nocturno** — Fondo negro puro. La pantalla no se apaga.

### 포르투갈어
1. **Sua biblioteca musical** — Organize músicas com tom, andamento e estrutura
2. **Crie setlists rápido** — Toque músicas da sua biblioteca
3. **Edição independente** — Mude o tom sem afetar o original
4. **Performance em tela cheia** — Deslize partituras no palco
5. **Modo noturno** — Fundo preto puro. A tela não apaga.

---

## fastlane 명령어 요약

```bash
# 메타데이터만 업로드
bundle exec fastlane upload_metadata

# 스크린샷 자동 촬영
bundle exec fastlane screenshots

# 스크린샷 + 메타데이터 업로드
bundle exec fastlane screenshots_and_upload

# TestFlight 배포
bundle exec fastlane beta

# App Store 정식 배포
bundle exec fastlane release
```

---

## 배포 후 확인

- [ ] App Store Connect에서 "준비 중" → "검토 대기" 상태 확인
- [ ] 스크린샷 4개 언어 모두 정상 표시 확인
- [ ] 검토 완료 후 "판매 중" 상태 확인
- [ ] 한국/미국/스페인/브라질 App Store에서 앱 직접 검색 확인
