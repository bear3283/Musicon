# 찬양팀 TestFlight 검증 가이드

> 빌드 24 / 2.1.10 · TestFlight = Production CloudKit 환경
> 전제: Production 스키마 배포 완료(7종 + cloudkit.share). TeamEditRequest는 미배포(수정요청 테스트 시 추가배포 필요).

---

## 1. 아카이브 & 업로드 (사용자 수동)

1. **Xcode → 기기 타겟을 "Any iOS Device"** 로 변경 (시뮬레이터 아님)
2. **Product → Archive**
3. Organizer 창 → **Distribute App → TestFlight (& App Store) → Upload**
4. 자동 서명/심사 옵션 그대로 → Upload
5. App Store Connect → TestFlight 탭에서 빌드 24 처리(processing) 완료 대기(수 분~수십 분)
6. 본인(내부 테스터)로 TestFlight 앱에서 빌드 24 설치

> ⚠️ 빌드 24가 App Store Connect에 안 보이면: 처리 중이거나, 수출 규정(encryption) 질문 답변 필요. ITSAppUsesNonExemptEncryption 관련 안내가 뜨면 답변.

---

## 2. 검증 순서 (Production 환경)

### 2-1. 단일 기기 — 기본 동작 + C1·C3
- 찬양팀 탭 → 팀 생성 → 곡/콘티/폴더 추가 → 곡 수정(인라인 연필)
- ✅ 곡/콘티가 개인 화면과 동일 UI로 보이는지
- ✅ 곡/콘티 탭(세그먼트) 분리되어 보이는지
- ✅ 곡 삭제 후 새로고침 시 안 되살아나는지(C3)
- CloudKit Console(**Production**) → team-<UUID> 존에 레코드 생성 확인

### 2-2. 2계정 — 초대·수락·권한 (핵심)
> 본인 + 다른 Apple ID 2대(또는 가족 계정). 둘 다 빌드 24 설치 + iCloud 로그인.

- 기기A(팀장): 팀 상세 "팀원 초대하기" 또는 팀원관리 "공유 관리" → 메시지/메일로 기기B에 전달
- 기기B: 링크 수락 → "Musicon으로 열기"
  - ✅ 수락 후 "찬양팀에 참여했습니다" 알럿(S5)
  - ✅ 기기B 찬양팀 탭에 팀 표시 + "○○님이 공유한 팀"(S8)
  - ✅ 기기B 팀원관리에 본인이 팀원으로(C2), 기기A 팀원목록에 기기B 표시
- 권한(I1/I2): 기기B(팀원)는 곡에서 "수정 요청"만, 기기A가 부팀장 승격 후 편집 가능
- 나가기(S2): 기기B 메뉴 "팀 나가기" → 팀 사라짐
- 위임(S6): 기기A 팀원관리 → 기기B에게 "팀장 위임"

### 2-3. 실시간 푸시 (I4, 실기기 2대)
- 두 기기 모두 팀 화면 열어둠 → 기기A 곡 수정 → ✅ 기기B 자동 반영(새로고침 없이, 1~2분 여유)

### 2-4. 수정 요청 (S13 — TeamEditRequest 배포 후)
> 이 기능 테스트 전, Production에 TeamEditRequest 배포 필요(아래 3번).
- 기기B(팀원) 곡 → "수정 요청" 작성 → 기기A(팀장) "수정 요청" 수신함에서 승인/반려

---

## 3. TeamEditRequest 추가 배포 (수정요청 기능용)

> 수정요청(2-4)을 테스트하려면 이 타입이 Production에 있어야 함.

1. **Debug 빌드**(Xcode 직접 실행)에서 팀 상세 메뉴 → **[DEBUG] 수정요청 스키마 시딩**
   - 더미 TeamEditRequest 1건 생성 → CloudKit Dev에 타입 시딩
2. CloudKit Console(Development) → TeamEditRequest 타입 생성 확인
3. Deploy Schema Changes → Production (추가 전용, 기존 무영향)
4. (선택) 시딩한 더미 요청은 배포 후 삭제 가능

> ⚠️ 이 디버그 메뉴는 Release(TestFlight/App Store) 빌드엔 **없음**(#if DEBUG, 바이너리 0회 확인됨).

---

## 4. 문제 발생 시
- 로그: `[TeamSync]` `[TeamUser]` `[TeamPush]` `[TeamShare]`
- "production schema" 에러 → 해당 타입 미배포(특히 TeamEditRequest)
- 수락 후 팀 안 보임 → `share accepted` 로그 + CKSharingSupported(이미 설정) 확인
- 푸시 안 옴 → 실기기인지, registerForRemoteNotifications 성공인지
- 무료 계정이면 푸시(aps) 프로비저닝 안 됨 → 유료 계정 필요

검증 중 막히면 로그를 캡처해 알려주세요.
