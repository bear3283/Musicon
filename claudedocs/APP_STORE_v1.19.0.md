# App Store 배포 가이드 — Musicon v1.19.0

> 작성일: 2026-04-18 | 버전: 1.19.0 (Build 10)

---

## 변경 요약

| 항목 | 내용 |
|------|------|
| 버전 | 1.18.0 (build 9) → **1.19.0 (build 10)** |
| 핵심 변경 | iCloud 동기화 안정성, 코드 핀 UX, PDF 메모 개선 |
| 데이터 위험도 | **없음** — Schema 변경 없음 |

---

## 포함된 변경사항 (v1.18.0 이후)

| 커밋 | 내용 | 사용자 영향 |
|------|------|------------|
| `e42b19d` | 코드 핀 교차 가시성 + 썸네일 표시 + 배지 탭 다이어그램 | 중 |
| `0c1b6ce` | iCloud 공유 안정성 + PDF 곡 메모 fallback | 높음 |
| `cdfbea3` | 코드 탭 제거 + 공유 타입 추출 | 낮음 (내부 리팩터) |
| 현재 세션 | iCloud 동기화 오류 감지 + 설정 UI 표시 | 높음 |

---

## 배포 전 필수 조치 (코드 외)

### ⚠️ 1순위: CloudKit Production 스키마 배포

**이 단계 없이 배포하면 사용자 iCloud 동기화 오류 지속됩니다.**

```
1. https://icloud.developer.apple.com/dashboard 접속
2. iCloud.com.bear3745.Musicon.v2 컨테이너 선택
3. Schema 탭 → Record Types 확인
4. 아래 레코드 타입이 Production에 있는지 확인:
   - CD_Song ✓
   - CD_SongSection ✓
   - CD_Setlist ✓
   - CD_SetlistItem ✓
   - CD_SetlistItemSection ✓
   - CD_ShareMetadata ✓
   - CD_Tag → 확인 필요
   - CD_Folder → 확인 필요
   - CD_SavedChord → 확인 필요 ⚠️ (동기화 실패 주 원인)
   - CD_CustomSectionType → 확인 필요
   - CD_SectionDefault → 확인 필요
   - CD_SectionTemplate → 확인 필요
   - CD_TemplateSectionItem → 확인 필요
5. "Deploy Schema Changes to Production" 버튼 클릭
```

> 스키마 배포는 앱 재배포 없이 즉시 적용됩니다. 기존 v1.18.0 사용자도 바로 동기화 복구됩니다.

---

## 배포 체크리스트

### 1. 버전 확인
- [x] `MARKETING_VERSION` = `1.19.0` (project.pbxproj 업데이트 완료)
- [x] `CURRENT_PROJECT_VERSION` = `10` (업데이트 완료)

### 2. 코드 변경 커밋
- [ ] 현재 세션 변경사항 커밋 (iCloud 동기화 상태 표시 관련)
  ```bash
  git add Musicon/MusiconApp.swift \
          Musicon/Utilities/CloudKitManager.swift \
          Musicon/Views/Settings/SettingsView.swift \
          Musicon/Views/iPad/IPadSettingsView.swift \
          Musicon/Components/Shared/SetlistPDFRenderer.swift \
          Musicon/Models/SetlistItem.swift \
          Musicon.xcodeproj/project.pbxproj
  git commit -m "chore: v1.19.0 (build 10) — iCloud 동기화 안정성 + 배포 준비"
  ```

### 3. Xcode 빌드 및 Archive
- [ ] `Product → Archive` (Destination: Any iOS Device, Configuration: Release)
- [ ] Archive 성공 확인
- [ ] `Distribute App → App Store Connect → Upload`
- [ ] App Store Connect 처리 완료 대기 (10~30분)

### 4. 데이터 안정성 검증
- [x] SwiftData Schema 변경 없음 — 마이그레이션 불필요
- [x] `@Attribute(.externalStorage)` 유지
- [x] CloudKit Container ID 변경 없음

### 5. App Store Connect 메타데이터

fastlane으로 업로드:
```bash
cd "/Users/bear/Library/Mobile Documents/com~apple~CloudDocs/AppleAcademy/Xcode/Musicon"
bundle exec fastlane upload_metadata
```

또는 App Store Connect에서 직접 입력 (아래 내용 참조).

---

## App Store 텍스트 (4개 언어)

### 한국어 (ko)

**업데이트 노트:**
```
v1.19.0

• 개선: iCloud 동기화 상태를 설정 화면에서 실시간으로 확인할 수 있습니다 — 동기화 오류 발생 시 즉시 안내합니다.
• 개선: 콘티에 곡을 추가할 때 원본 곡의 메모가 자동으로 함께 포함됩니다.
• 개선: PDF 내보내기 시 콘티 메모가 없어도 원본 곡 메모가 자동으로 표시됩니다.
• 개선: 악보 위 코드 핀 배지를 탭하면 기타·피아노 다이어그램을 바로 확인할 수 있습니다.
• 개선: 악보 썸네일에 코드 핀 위치가 함께 표시됩니다.
• 개선: iCloud 공유 네트워크 오류 감지 및 재시도 로직을 강화했습니다.
• 개선: 앱 전반의 안정성 향상.
```

**프로모션 텍스트:**
```
iCloud 동기화 상태 실시간 확인 · 코드 핀 배지 탭으로 다이어그램 즉시 확인 · PDF에 원본 곡 메모 자동 포함. 악보·셋리스트·콘티 공유. iPhone · iPad · 4개국어 지원.
```

---

### 영어 (en-US)

**업데이트 노트:**
```
v1.19.0

• Improved: iCloud sync status is now shown in real time in Settings — you'll be notified immediately if sync encounters an error.
• Improved: When adding a song to a setlist, the original song's notes are now automatically included.
• Improved: PDF exports now show original song notes as a fallback when setlist notes are empty.
• Improved: Tap a chord pin badge on sheet music to instantly view the guitar/piano diagram.
• Improved: Chord pin positions are now visible on sheet music thumbnails.
• Improved: Enhanced network error detection and retry logic for iCloud sharing.
• Improved: General stability improvements.
```

**프로모션 텍스트:**
```
Real-time iCloud sync status · Tap chord pin badges for instant guitar/piano diagrams · Original song notes auto-included in PDF. Share sheet music, setlists & songs. iPhone · iPad · 4 languages.
```

---

### 스페인어 (es-ES)

**업데이트 노트:**
```
v1.19.0

• Mejora: El estado de sincronización de iCloud ahora se muestra en tiempo real en Ajustes — recibirás una notificación inmediata si hay un error de sincronización.
• Mejora: Al añadir una canción a un setlist, las notas de la canción original se incluyen automáticamente.
• Mejora: Las exportaciones PDF ahora muestran las notas originales de la canción como alternativa cuando las notas del setlist están vacías.
• Mejora: Toca un indicador de acorde en la partitura para ver al instante el diagrama de guitarra/piano.
• Mejora: Las posiciones de los acordes ahora son visibles en las miniaturas de partituras.
• Mejora: Mejor detección de errores de red y lógica de reintento para compartir en iCloud.
• Mejora: Mejoras generales de estabilidad.
```

**프로모션 텍스트:**
```
Estado de iCloud en tiempo real · Toca los acordes para ver diagramas de guitarra/piano · Notas originales incluidas en PDF. Comparte partituras, setlists y canciones. iPhone · iPad · 4 idiomas.
```

---

### 포르투갈어 (pt-BR)

**업데이트 노트:**
```
v1.19.0

• Melhoria: O status de sincronização do iCloud agora é exibido em tempo real nas Configurações — você será notificado imediatamente se houver um erro de sincronização.
• Melhoria: Ao adicionar uma música a uma setlist, as anotações da música original são incluídas automaticamente.
• Melhoria: As exportações em PDF agora mostram as anotações originais da música como alternativa quando as anotações da setlist estão vazias.
• Melhoria: Toque em um marcador de acorde na partitura para ver instantaneamente o diagrama de guitarra/piano.
• Melhoria: As posições dos acordes agora são visíveis nas miniaturas das partituras.
• Melhoria: Melhor detecção de erros de rede e lógica de nova tentativa para compartilhamento no iCloud.
• Melhoria: Melhorias gerais de estabilidade.
```

**프로모션 텍스트:**
```
Status do iCloud em tempo real · Toque nos acordes para ver diagramas de guitarra/piano · Notas originais incluídas no PDF. Compartilhe partituras, setlists e músicas. iPhone · iPad · 4 idiomas.
```

---

## App Review 정보

| 항목 | 내용 |
|------|------|
| 로그인 필요 | 아니오 |
| 특별 설정 | 없음 |
| 데모 계정 | 불필요 |
| Notes | "iCloud 동기화 상태 표시 개선. 설정 > iCloud에서 실시간 동기화 상태 확인 가능. 인터넷 연결 없어도 로컬 기능 정상 작동." |

---

## 배포 후 확인

- [ ] CloudKit Dashboard → Production Record Types 모두 정상
- [ ] 기존 사용자 동기화 복구 확인 (설정 > iCloud에서 "사용 가능" 표시)
- [ ] App Store Connect "판매 중" 상태 확인
- [ ] 4개 언어 App Store 페이지 정상 표시
