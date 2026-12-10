# 콘티곰 AI·서버 작업 — Claude Code 안내

이 폴더는 콘티곰(찬양팀 콘티 앱, iOS SwiftUI + Android)에 AI 기능과 서버 저장소를 넣기 위한 계획·도구 모음이다.
사용자(Bear)와 한국어로 소통한다.

## 개발 순서 (확정)
```
1단계 AI 송폼 분석  →  2단계 데이터 이전(서버 저장소)  →  3단계 이후 AI 기능
```
- 전체 개요: `docs/ROADMAP.md` ← 가장 먼저 읽을 것
- 1단계: `docs/AI_SONGFORM_PLAN.md` — 유튜브 링크 → Gemini → 송폼·키·BPM·다이나믹스·세션 메모·구간 시간 자동 입력.
  서버는 Functions + 송폼 캐시 + 익명 인증만. 앱 데이터는 기존 저장소(iOS CloudKit / Android 로컬) 유지.
- 2단계: `docs/SERVER_MIGRATION_PLAN.md` — Apple/Google 로그인(익명 계정 link), 곡·콘티·팀·악보를 Firestore/Storage로 이전.
- 3단계: `docs/AI_ROADMAP.md` — 악보 코드 인식·전조, 콘티 추천, 곡 연결 제안, 인도자 멘트.

**현재 진행: 0단계(2.9.0 `.musicon` 파일 교환) 마무리 + 1단계 실측 준비.** 다음 단계 작업은 사용자가 요청할 때 시작한다.
- 이 폴더는 iOS 앱 저장소의 `tools/ai-songform/`에 있다(2026-12-10 이동). 원본은 iCloud 다운로드 폴더.

## 앱 저장소
- iOS: `github.com/bear3283/Musicon` (SwiftUI + SwiftData, 개인 CloudKit 자동 동기화 + 찬양팀 자체 CloudKit 동기화)
- Android: `github.com/bear3283/-` (Compose + Room v5, 팀 기능 없음)
- 앱 코드명은 Musicon, 서비스명은 콘티곰. iOS 스키마 변경 시 앱 코드의 경고 주석(새 옵셔널 속성 추가만 안전)을 반드시 따른다.

## 문서 읽는 법
- "결정" = 사용자와 합의됨 → 바꾸기 전에 먼저 물어볼 것.
- "제안" / "결정 필요" = 착수 전에 사용자에게 확인할 것.

## 파일
- `songform_prompt.md` — Gemini 송폼 분석 프롬프트 (`prompt_version` 포함, 라벨은 앱 블록 I·V1~V4·P·C·B·Inst·O + custom).
- `analyze_songform.py` — 유튜브 링크로 분석 테스트, 실제 토큰·비용 출력, results/에 캐시.
  `pip install google-genai`, 환경변수 `GEMINI_API_KEY` 필요.
- `cost_simulator.py` — 사용자 수별 월 AI 비용·구독 손익 시뮬레이션.

## 작업 원칙
- API 키는 앱에 넣지 않는다. 항상 Cloud Functions를 거친다.
- 프롬프트를 바꾸면 `prompt_version`을 올린다 (캐시 키에 포함).
- 가사·악보·코드 차트는 팀 내부 전용(저작권). 팀 간 공유 캐시는 송폼 정보만.
- 가격·모델명은 바뀔 수 있으니 비용 관련 코드를 수정할 때 최신 공식 가격을 확인한다.
- 앱 본체 저장소에 합칠 때는 이 폴더를 `tools/ai-songform/` 같은 하위 폴더로 넣고,
  앱 루트 CLAUDE.md에 "AI·서버 작업은 tools/ai-songform/CLAUDE.md 참고" 한 줄을 추가한다.
