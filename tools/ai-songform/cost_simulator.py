"""
콘티곰 AI 송폼 분석 — 월 비용 & 구독 손익 시뮬레이터 (외부 패키지 없음)

  python cost_simulator.py
  python cost_simulator.py --tok-per-sec 95 --songs 12      # 실측값으로 보정

--tok-per-sec 값은 analyze_songform.py 결과의
"input_tokens_per_video_sec"를 넣으면 정확해집니다.
"""

import argparse

KRW_PER_USD = 1400

MODELS = {  # USD / 100만 토큰
    "3.5 Flash": (0.75, 4.50),
    "3.5 Flash-Lite": (0.30, 2.50),
    "Flash 표준가(2027~ 최악)": (1.50, 7.50),
}


def cost_per_song(model, video_sec, tok_per_sec, prompt_tok=1300, out_tok=2500):
    # v0.2 프롬프트(다이나믹스·세션 메모 포함) 기준. 실측 후 조정.
    pin, pout = MODELS[model]
    input_tok = video_sec * tok_per_sec + prompt_tok
    return (input_tok / 1e6 * pin + out_tok / 1e6 * pout) * KRW_PER_USD


def cache_rate(mau):
    """사용자가 많을수록 같은 찬양 영상을 공유할 확률이 커진다는 가정."""
    if mau < 50:
        return 0.2
    if mau < 500:
        return 0.4
    if mau < 5000:
        return 0.6
    return 0.75


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--video-sec", type=int, default=360, help="평균 영상 길이(초)")
    ap.add_argument("--tok-per-sec", type=float, default=100, help="저해상도 ≈100, 기본 ≈300 (추정)")
    ap.add_argument("--songs", type=int, default=20, help="활성 사용자 1명이 한 달에 분석하는 곡 수")
    ap.add_argument("--price", type=int, default=3900, help="월 구독료(원)")
    ap.add_argument("--apple-fee", type=float, default=0.15, help="Small Business Program 15%")
    ap.add_argument("--paid-ratio", type=float, default=0.05, help="MAU 중 유료 전환 비율")
    ap.add_argument("--free-quota", type=int, default=5, help="무료 사용자 월 분석 횟수")
    args = ap.parse_args()

    print(f"\n[1곡당 비용]  영상 {args.video_sec}초, 1초당 {args.tok_per_sec}토큰 가정")
    for m in MODELS:
        print(f"  {m:<26} {cost_per_song(m, args.video_sec, args.tok_per_sec):6.1f}원")

    model = "3.5 Flash"
    unit = cost_per_song(model, args.video_sec, args.tok_per_sec)
    net_price = args.price * (1 - args.apple_fee)

    print(f"\n[월 시뮬레이션]  모델={model}, 구독 {args.price:,}원 (수수료 뗀 순수익 {net_price:,.0f}원)")
    print(f"  유료 전환 {args.paid_ratio:.0%}, 유료 {args.songs}곡/월, 무료 {args.free_quota}곡/월")
    head = f"  {'MAU':>6} {'캐시':>5} {'분석건':>7} {'API비용':>10} {'구독수익':>11} {'차액':>11}"
    print(head)
    for mau in (20, 100, 500, 1000, 5000, 10000):
        paid = mau * args.paid_ratio
        free = mau - paid
        requests = paid * args.songs + free * min(args.free_quota, args.songs)
        calls = requests * (1 - cache_rate(mau))
        api = calls * unit
        revenue = paid * net_price
        print(f"  {mau:>6} {cache_rate(mau):>5.0%} {calls:>7,.0f} {api:>9,.0f}원 "
              f"{revenue:>10,.0f}원 {revenue - api:>+10,.0f}원")

    worst = cost_per_song("Flash 표준가(2027~ 최악)", args.video_sec, 300)
    print(f"\n[손익분기]  유료 1명이 기본 해상도+최악 가격으로 {args.songs}곡 분석해도 "
          f"{worst * args.songs:,.0f}원 → 구독 순수익 {net_price:,.0f}원 대비 "
          f"{worst * args.songs / net_price:.0%}")


if __name__ == "__main__":
    main()
