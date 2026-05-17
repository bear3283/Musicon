# CloudKit 변경 워크플로

> **⚠️ 절대 규칙**: 이 문서의 워크플로를 거치지 않은 CloudKit 영향 변경은 production 에 silent failure 를 일으킨다. 2026-05-17 에 `PublicSharedSong.notes` / `PublicSharedSetlist.notes` 가 production schema 에 누락되어 공유받은 사용자가 메모를 못 보는 문제가 있었음.

---

## 영향 변화 정의 (이 워크플로 발동 대상)

다음 변경은 **즉시** 워크플로 발동:

1. **SwiftData @Model**
   - 클래스 추가 / 삭제 / 이름 변경
   - stored property 추가 / 삭제 / 이름 변경 / 타입 변경 / 기본값 변경
   - `@Relationship` 추가 / 삭제 / `inverse` / `deleteRule` 변경
   - `@Attribute` modifier 변경

2. **Public DB Record Type** (`Musicon/Services/CloudKitSharingService+*Sharing.swift`)
   - `CKRecord(recordType: "...")` 새 record type 추가
   - `record["fieldName"] = ...` 새 필드 set 또는 기존 필드 이름 변경
   - 필드 타입 변경 (String → Bytes 등)

3. **Container / Entitlements**
   - Container ID 변경 (현재 `iCloud.com.bear3745.Musicon.v2`)
   - `Musicon.entitlements` 의 iCloud / aps-environment 변경

---

## 필수 워크플로

### 1️⃣ 변경 시작 전 — 사용자 명시 확인

```
"이 변경은 CloudKit 스키마에 영향을 줍니다.
변경 사항:
- Song 에 newField: String 추가
- PublicSharedSong 에 newField 필드 export 추가

영향:
- 기존 사용자 데이터: <안전 / 마이그레이션 필요>
- Production 배포 전까지 동기화 불가
- 배포 후엔 필드 삭제 불가

진행할까요?"
```

→ **사용자 승인 없이는 절대 코드 변경 금지.**

### 2️⃣ 코드 변경 + Development import

```bash
# Baseline 백업
xcrun cktool export-schema \
  --team-id 36CPZWS26C \
  --container-id iCloud.com.bear3745.Musicon.v2 \
  --environment production \
  --output-file /tmp/musicon_prod_baseline.ckdb

# 변경 후 빌드 검증
xcodebuild -scheme Musicon ... build

# Schema 갱신 (방법 1: 코드 첫 실행으로 dev schema 자동 update)
# 방법 2: schema 파일 수정 후 import
xcrun cktool validate-schema \
  --team-id 36CPZWS26C \
  --container-id iCloud.com.bear3745.Musicon.v2 \
  --environment development \
  --file /tmp/musicon_new_schema.ckdb

xcrun cktool import-schema \
  --team-id 36CPZWS26C \
  --container-id iCloud.com.bear3745.Musicon.v2 \
  --environment development \
  --file /tmp/musicon_new_schema.ckdb
```

### 3️⃣ 사용자에게 Production 배포 안내

cktool 은 dev → prod **자동 promote 불가**. 사용자 작업 필수:

1. https://icloud.developer.apple.com/dashboard/ 접속
2. `iCloud.com.bear3745.Musicon.v2` 컨테이너 → **Schema** 메뉴
3. 우측 상단 **"Deploy Schema Changes…"** 버튼 클릭 (활성 상태)
4. 변경 요약 다이얼로그에서 확인
5. **Deploy** 클릭

### 4️⃣ 배포 완료 확인 + 자동 검증

사용자 "배포 완료" 보고 받으면:

```bash
xcrun cktool export-schema \
  --team-id 36CPZWS26C \
  --container-id iCloud.com.bear3745.Musicon.v2 \
  --environment production \
  --output-file /tmp/musicon_prod_after.ckdb

# 변경 사항 적용 확인
diff /tmp/musicon_prod_baseline.ckdb /tmp/musicon_prod_after.ckdb
```

차이가 의도한 변경과 일치하면 ✅ 완료. 불일치 발견 시 즉시 사용자에게 보고.

---

## 금지 사항

| ❌ 금지 행동 | 이유 |
|------------|------|
| 사용자 모르게 `@Model` / `@Relationship` 변경 | Silent production failure 위험 |
| Production 배포 누락된 채 "완료" 보고 | 사용자 데이터가 dev/prod 간 불일치 |
| "나중에 배포하세요" 책임 떠넘기기 | 이미 코드는 prod 가정으로 동작 |
| Production schema validation 없이 다음 작업 진행 | 변경 누락 누적됨 |

---

## 사고 사례 (Lesson Learned)

### 2026-05-17 — `notes` 필드 누락 사고

**증상**: PublicSharedSong / PublicSharedSetlist 에 `notes` 필드를 코드는 사용하는데 production schema 에 없음. 공유받은 사용자가 메모를 받지 못함.

**원인**: 과거 어느 시점에 코드는 추가됐지만 schema deploy 가 빠짐. 사용자 확인 절차도 deploy 검증도 없었음.

**해결**: 이 워크플로 도입 + cktool 검증 자동화.

**예방**: 모든 @Model / record["..."] 변경 시 위 워크플로 4단계 모두 강제.

---

## 참고

- Team ID: `36CPZWS26C`
- Container: `iCloud.com.bear3745.Musicon.v2`
- cktool management token: macOS Keychain 에 저장됨
- Dashboard: https://icloud.developer.apple.com/dashboard/
- DB Migration Guide: `claudedocs/DATABASE_MIGRATION_GUIDE.md`
