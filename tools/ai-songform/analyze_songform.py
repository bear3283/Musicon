"""
콘티곰 송폼 분석 테스트 스크립트
- 유튜브 링크를 Gemini API에 그대로 넣어 송폼 JSON을 받고
- 실제 사용 토큰으로 1곡당 비용을 계산합니다.

준비:
  pip install google-genai
  export GEMINI_API_KEY="발급받은 키"   # https://aistudio.google.com 에서 발급

사용 예:
  python analyze_songform.py "https://www.youtube.com/watch?v=XXXX"
  python analyze_songform.py URL --model gemini-3.5-flash-lite --res default
  python analyze_songform.py URL1 URL2 URL3      # 여러 곡 한 번에 비교

결과는 results/ 폴더에 영상 ID별 JSON으로 저장됩니다.
(앱에서도 같은 방식으로 '영상 ID → 결과' 캐시를 만들면 됩니다.)
"""

import argparse
import json
import os
import re
import sys
import time
from pathlib import Path

from google import genai
from google.genai import types

HERE = Path(__file__).parent

# 100만 토큰당 USD — 2026-12 기준 Gemini API 공개 가격. 바뀌면 여기만 고치세요.
PRICES = {
    "gemini-3.5-flash": {"input": 0.75, "output": 4.50},
    "gemini-3.5-flash-lite": {"input": 0.30, "output": 2.50},
}
KRW_PER_USD = 1400  # 대략적인 환율 가정

RESOLUTIONS = {
    "low": types.MediaResolution.MEDIA_RESOLUTION_LOW,
    "default": types.MediaResolution.MEDIA_RESOLUTION_MEDIUM,
}


def load_prompt() -> tuple[str, str]:
    """(prompt_version, prompt_text)"""
    text = (HERE / "songform_prompt.md").read_text(encoding="utf-8")
    m = re.search(r"prompt_version:\s*(\S+)", text)
    version = m.group(1) if m else "v0"
    return version, text.split("## PROMPT", 1)[1].strip()


def fmt_time(sec) -> str:
    if sec is None:
        return "  ?  "
    sec = int(sec)
    return f"{sec // 60}:{sec % 60:02d}"


def video_id(url: str) -> str:
    m = re.search(r"(?:v=|youtu\.be/|shorts/|live/)([\w-]{11})", url)
    return m.group(1) if m else re.sub(r"\W", "_", url)[-20:]


def analyze(client, url: str, model: str, res: str, prompt: str, prompt_version: str) -> dict:
    t0 = time.time()
    resp = client.models.generate_content(
        model=model,
        contents=types.Content(
            parts=[
                types.Part(file_data=types.FileData(file_uri=url)),
                types.Part(text=prompt),
            ]
        ),
        config=types.GenerateContentConfig(
            response_mime_type="application/json",
            media_resolution=RESOLUTIONS[res],
            temperature=0.2,
        ),
    )
    elapsed = time.time() - t0

    u = resp.usage_metadata
    input_tok = u.prompt_token_count or 0
    output_tok = (u.candidates_token_count or 0) + (u.thoughts_token_count or 0)

    price = PRICES.get(model)
    cost_usd = None
    if price:
        cost_usd = input_tok / 1e6 * price["input"] + output_tok / 1e6 * price["output"]

    try:
        result = json.loads(resp.text)
    except json.JSONDecodeError:
        result = {"raw_text": resp.text}

    duration = result.get("video_duration_sec") if isinstance(result, dict) else None
    tok_per_sec = round(input_tok / duration, 1) if duration else None

    return {
        "url": url,
        "video_id": video_id(url),
        "prompt_version": prompt_version,
        "model": model,
        "media_resolution": res,
        "elapsed_sec": round(elapsed, 1),
        "usage": {
            "input_tokens": input_tok,
            "output_tokens_incl_thinking": output_tok,
            "input_tokens_per_video_sec": tok_per_sec,  # cost_simulator.py 보정용
        },
        "cost": {
            "usd": round(cost_usd, 5) if cost_usd is not None else None,
            "krw": round(cost_usd * KRW_PER_USD, 1) if cost_usd is not None else None,
        },
        "result": result,
    }


def print_summary(r: dict) -> None:
    print("=" * 60)
    print(r["url"])
    res = r["result"]
    for s in res.get("songs", []) if isinstance(res, dict) else []:
        print(f"  ♪ {s.get('title')}  key={s.get('key')} bpm={s.get('bpm')}  신뢰도={s.get('confidence')}")
        print(f"    송폼: {s.get('song_form')}")
        if s.get("arrangement_summary"):
            print(f"    흐름: {s['arrangement_summary']}")
        for sec in s.get("sections", []):
            rep = f" x{sec.get('repeat')}" if (sec.get("repeat") or 1) > 1 else ""
            dyn = sec.get("dynamics")
            bar = ("■" * dyn + "□" * (5 - dyn)) if isinstance(dyn, int) and 1 <= dyn <= 5 else "     "
            span = f"{fmt_time(sec.get('start_sec'))}~{fmt_time(sec.get('end_sec'))}"
            print(f"    {span:>11} {sec.get('label')+rep:<8} {bar} "
                  f"{sec.get('dynamics_note') or ''}  | {sec.get('first_lyric') or ''}")
            for inst, note in (sec.get("session_notes") or {}).items():
                print(f"{'':>26}- {inst}: {note}")
    u, c = r["usage"], r["cost"]
    print(f"  토큰: 입력 {u['input_tokens']:,} / 출력 {u['output_tokens_incl_thinking']:,}"
          f"  (영상 1초당 입력 {u['input_tokens_per_video_sec']})")
    print(f"  비용: ${c['usd']}  ≈ {c['krw']}원   소요 {r['elapsed_sec']}초")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("urls", nargs="+")
    ap.add_argument("--model", default="gemini-3.5-flash")
    ap.add_argument("--res", choices=RESOLUTIONS, default="low")
    args = ap.parse_args()

    if not os.environ.get("GEMINI_API_KEY"):
        sys.exit("GEMINI_API_KEY 환경변수를 먼저 설정하세요.")

    client = genai.Client()
    prompt_version, prompt = load_prompt()
    out_dir = HERE / "results"
    out_dir.mkdir(exist_ok=True)
    print(f"프롬프트 {prompt_version} / 모델 {args.model} / 해상도 {args.res}")

    total_krw = 0.0
    for url in args.urls:
        # 캐시 키 = 영상 ID + 프롬프트 버전 + 모델 (+ 해상도: 테스트 비교용)
        cache = out_dir / f"{video_id(url)}_{prompt_version}_{args.model}_{args.res}.json"
        if cache.exists():
            r = json.loads(cache.read_text(encoding="utf-8"))
            print(f"[캐시 사용 — API 호출 없음] {cache.name}")
        else:
            r = analyze(client, url, args.model, args.res, prompt, prompt_version)
            cache.write_text(json.dumps(r, ensure_ascii=False, indent=2), encoding="utf-8")
            total_krw += r["cost"]["krw"] or 0
        print_summary(r)

    print("=" * 60)
    print(f"이번 실행 총 비용 ≈ {total_krw:.0f}원")


if __name__ == "__main__":
    main()
