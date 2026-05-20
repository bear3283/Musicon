//
//  StructureGroupingSimulationView.swift
//  Musicon
//
//  연속 동일 섹션 묶음 표기(V ×2) 사용법 시뮬레이션.
//

import SwiftUI

struct StructureGroupingSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "연속 추가 → 자동 묶음",
                description: "같은 섹션을 연달아 추가하면 자동으로 \"V ×2\" 형태로 묶여 보입니다.",
                demo: { S1() }
            ),
            SimulationStep(
                title: "보기 모드 vs 편집 모드",
                description: "보기 모드는 묶음(V ×2), 순서 변경 모드는 개별로 펼쳐집니다.",
                demo: { S2() }
            ),
            SimulationStep(
                title: "개별 수정·삭제",
                description: "순서 변경 모드에서 각 섹션을 따로 이름수정·이동·삭제할 수 있어요.",
                demo: { S3() }
            )
        ])
    }

    // MARK: - Step 1: 자동 묶음 애니메이션

    private struct S1: View {
        @State private var stage = 0
        // V V C C V C C 가 → V×2 C×2 V C×2 로 변하는 과정
        private let raw: [String] = ["V", "V", "C", "C", "V", "C", "C"]
        private let grouped: [(String, Int)] = [("V", 2), ("C", 2), ("V", 1), ("C", 2)]

        var body: some View {
            VStack(spacing: 14) {
                Text(stage == 0 ? "원본" : "묶음 표시")
                    .font(.cardCaption)
                    .foregroundStyle(Color.textTertiary)

                if stage == 0 {
                    chipFlow(items: raw.map { ($0, 1) })
                        .transition(.opacity)
                } else {
                    chipFlow(items: grouped)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                stage = 0
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    withAnimation(MusiconMotion.snap) { stage = 1 }
                }
            }
        }
    }

    // MARK: - Step 2: 보기 / 편집 토글

    private struct S2: View {
        @State private var editing = false
        private let raw: [String] = ["V", "V", "C", "C", "V"]
        private let grouped: [(String, Int)] = [("V", 2), ("C", 2), ("V", 1)]

        var body: some View {
            VStack(spacing: 12) {
                HStack {
                    Spacer()
                    Image(systemName: editing ? "checkmark" : "arrow.up.arrow.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(editing ? Color.brandAccent : Color.textSecondary)
                        .frame(width: 26, height: 26)
                        .background((editing ? Color.brandAccent : Color.textSecondary).opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .pulseHighlight()
                }

                if editing {
                    chipFlow(items: raw.map { ($0, 1) })
                } else {
                    chipFlow(items: grouped)
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                editing = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    withAnimation(MusiconMotion.snap) { editing.toggle() }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                    withAnimation(MusiconMotion.snap) { editing.toggle() }
                }
            }
        }
    }

    // MARK: - Step 3: 개별 수정

    private struct S3: View {
        @State private var highlight = -1
        private let items: [String] = ["V", "V", "C", "C", "V"]

        var body: some View {
            VStack(spacing: 10) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.brandAccent)

                FlowLayout(spacing: 4) {
                    ForEach(Array(items.enumerated()), id: \.offset) { idx, name in
                        HStack(spacing: 2) {
                            Text(name)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(highlight == idx ? .white : Color.brandAccent)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(highlight == idx
                                    ? AnyShapeStyle(LinearGradient.accentGlow)
                                    : AnyShapeStyle(Color.brandAccent.opacity(0.15)))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .scaleEffect(highlight == idx ? 1.15 : 1.0)

                            if idx < items.count - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 9))
                                    .foregroundStyle(Color.textTertiary)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                runSequence()
            }
        }

        private func runSequence() {
            highlight = -1
            for (i, idx) in [1, 3, 4].enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6 + Double(i) * 0.9) {
                    withAnimation(MusiconMotion.snap) { highlight = idx }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6 + 3 * 0.9) {
                withAnimation(MusiconMotion.snap) { highlight = -1 }
            }
        }
    }
}

// MARK: - Shared chip flow

private func chipFlow(items: [(String, Int)]) -> some View {
    FlowLayout(spacing: 5) {
        ForEach(Array(items.enumerated()), id: \.offset) { idx, pair in
            HStack(spacing: 2) {
                Text(pair.1 > 1 ? "\(pair.0) ×\(pair.1)" : pair.0)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.brandAccent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Color.brandAccent.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                if idx < items.count - 1 {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.textTertiary)
                }
            }
        }
    }
}
