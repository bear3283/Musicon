//
//  TapTempoControl.swift
//  Musicon
//
//  드럼 패드형 탭 템포 컨트롤 (둥근 사각형 네모 패드).
//  리듬에 맞춰 패드를 두드리면 탭 간격으로 BPM을 측정해 패드 위에 라이브 표시하고,
//  탭을 멈추면(1.8초 무입력) 측정값을 바인딩된 bpm 에 자동 반영한다.
//

import SwiftUI
import UIKit

struct TapTempoControl: View {
    @Binding var bpm: Int
    var range: ClosedRange<Int> = 40...200
    var size: CGFloat = 56

    /// 마지막 탭 후 이 시간(초)이 지나면 측정을 리셋하고 새로 시작
    private let resetGap: TimeInterval = 2.0
    /// 탭을 멈춘 뒤 자동 반영까지 대기 시간(초)
    private let commitDelay: TimeInterval = 1.8

    @State private var tapTimes: [TimeInterval] = []
    @State private var liveBPM: Int?
    @State private var pressed = false
    @State private var tapCount = 0
    @State private var commitTask: Task<Void, Never>?
    @State private var hapticTask: Task<Void, Never>?

    private var corner: CGFloat { size * 0.28 }

    var body: some View {
        Button(action: registerTap) {
            ZStack {
                // 드럼 패드 표면 — 방사형 그라데이션 + 외곽 림 + 내부 인셋 링으로 두께감
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [Color.brandAccent, Color.brandAccent.opacity(0.55)],
                            center: .init(x: 0.5, y: 0.42),
                            startRadius: 1,
                            endRadius: size * 0.7
                        )
                    )
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 1.5)
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .inset(by: 6)
                    .stroke(Color.white.opacity(0.30), lineWidth: 1)

                Image(systemName: "hand.tap.fill")
                    .font(.system(size: size * 0.32, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: size, height: size)
            .shadow(color: Color.brandAccent.opacity(pressed ? 0.15 : 0.45),
                    radius: pressed ? 2 : 6, y: pressed ? 1 : 3)
            .scaleEffect(pressed ? 0.86 : 1)
        }
        .buttonStyle(.plain)
        .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay(alignment: .top) {
            if let liveBPM {
                Text("\(liveBPM)")
                    .font(.headline)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.brandAccent, in: Capsule())
                    .shadow(color: .black.opacity(0.22), radius: 4, y: 2)
                    .fixedSize()
                    .offset(y: -(size * 0.5 + 22))
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .sensoryFeedback(MusiconHaptic.lightImpact, trigger: tapCount)
        .accessibilityLabel(LocalizedString.tapTempoA11y.localized)
        .accessibilityHint(LocalizedString.tapTempoHint.localized)
    }

    private func registerTap() {
        let now = ProcessInfo.processInfo.systemUptime

        // 너무 오래 쉬었으면 새 측정
        if let last = tapTimes.last, now - last > resetGap {
            tapTimes.removeAll()
        }
        tapTimes.append(now)
        if tapTimes.count > 8 {
            tapTimes.removeFirst(tapTimes.count - 8)
        }

        // 2회 이상이면 최근 간격 평균으로 BPM 계산
        if tapTimes.count >= 2 {
            let intervals = zip(tapTimes.dropFirst(), tapTimes).map { $0 - $1 }
            let avg = intervals.reduce(0, +) / Double(intervals.count)
            if avg > 0 {
                let computed = Int((60.0 / avg).rounded())
                let clamped = min(max(computed, range.lowerBound), range.upperBound)
                withAnimation(MusiconMotion.tap) { liveBPM = clamped }
            }
        }

        // 탭 펄스 + 햅틱
        tapCount += 1
        withAnimation(.easeIn(duration: 0.05)) { pressed = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            withAnimation(MusiconMotion.tap) { pressed = false }
        }

        // 새 측정이 시작되면 이전 확정 햅틱 버스트 중단
        hapticTask?.cancel()

        // 탭을 멈추면 자동 반영
        commitTask?.cancel()
        commitTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(commitDelay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            if let value = liveBPM {
                bpm = value
                playTempoHaptic(bpm: value)
            }
            withAnimation(.easeOut(duration: 0.4)) { liveBPM = nil }
            tapTimes.removeAll()
        }
    }

    /// 확정된 BPM 간격으로 4박 햅틱을 재생해 템포를 촉각으로 느끼게 한다.
    /// 1박은 강하게(accent), 2~4박은 약하게.
    private func playTempoHaptic(bpm: Int) {
        let safeBPM = min(max(bpm, range.lowerBound), range.upperBound)
        let interval = 60.0 / Double(safeBPM)
        let beats = 4

        hapticTask?.cancel()
        hapticTask = Task { @MainActor in
            let accent = UIImpactFeedbackGenerator(style: .heavy)
            let soft = UIImpactFeedbackGenerator(style: .light)
            accent.prepare()
            soft.prepare()

            for beat in 0..<beats {
                guard !Task.isCancelled else { return }
                if beat == 0 {
                    accent.impactOccurred(intensity: 1.0)
                    accent.prepare()
                } else {
                    soft.impactOccurred(intensity: 0.6)
                    soft.prepare()
                }
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            }
        }
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State private var bpm = 120
        var body: some View {
            VStack(spacing: 24) {
                Text("\(bpm) BPM").font(.title)
                TapTempoControl(bpm: $bpm)
            }
            .padding(60)
        }
    }
    return PreviewWrapper()
}
