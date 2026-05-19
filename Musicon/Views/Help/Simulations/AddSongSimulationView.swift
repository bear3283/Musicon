//
//  AddSongSimulationView.swift
//  Musicon
//
//  "곡 추가하기" 4 step 인터랙티브 시뮬레이션.
//

import SwiftUI

struct AddSongSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            // Step 1 — 곡 목록 + FAB 강조
            SimulationStep(
                title: "곡 목록 화면 열기",
                description: "하단 \"곡\" 탭에서 우하단의 + 버튼을 탭하세요.",
                demo: { Step1Demo() }
            ),
            // Step 2 — 시트 열림 / 제목 입력
            SimulationStep(
                title: "곡 제목 입력",
                description: "원하는 곡 제목을 입력합니다.",
                demo: { Step2Demo() }
            ),
            // Step 3 — Key / Tempo / 박자 설정
            SimulationStep(
                title: "키 · 템포 · 박자 선택",
                description: "Picker 로 곡의 키, BPM, 박자를 지정합니다. 비워두고 나중에 채워도 됩니다.",
                demo: { Step3Demo() }
            ),
            // Step 4 — 저장
            SimulationStep(
                title: "저장 완료",
                description: "우측 상단 \"저장\"을 탭하면 곡 목록에 추가됩니다.",
                demo: { Step4Demo() }
            )
        ])
    }
}

// MARK: - Step 1: 곡 목록 + FAB 강조

private struct Step1Demo: View {
    var body: some View {
        ZStack {
            // Mini 곡 목록
            VStack(spacing: 6) {
                miniCard(title: "예수 우리 왕이여", meta: "G · 130 BPM · 4/4")
                miniCard(title: "주의 임재 앞에", meta: "A · 110 BPM · 3/4")
                miniCard(title: "은혜로다", meta: "F · 85 BPM · 4/4")
            }
            .padding(.horizontal, Spacing.md)

            // FAB (강조 표시)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(LinearGradient.accentGlow)
                        .clipShape(Circle())
                        .pulseHighlight()
                        .padding(.trailing, Spacing.md)
                        .padding(.bottom, Spacing.sm)
                }
            }
        }
        .frame(height: 200)
    }

    private func miniCard(title: String, meta: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.cardCaption).fontWeight(.semibold).foregroundStyle(Color.textPrimary)
                Text(meta).font(.system(size: 9)).foregroundStyle(Color.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(Color.textTertiary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Step 2: 제목 입력

private struct Step2Demo: View {
    @State private var typedTitle = ""
    private let target = "새 찬양"

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("제목")
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)

            HStack {
                Text(typedTitle.isEmpty ? "곡 제목" : typedTitle)
                    .font(.bodyMedium)
                    .foregroundStyle(typedTitle.isEmpty ? Color.textTertiary : Color.textPrimary)
                Spacer()
                // 타이핑 caret
                Rectangle()
                    .fill(Color.brandAccent)
                    .frame(width: 2, height: 18)
                    .opacity(0.7)
            }
            .padding(Spacing.md)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(Color.brandAccent, lineWidth: 1.5)
            )
            .pulseHighlight()
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
        .onAppear {
            // 자동 타이핑 애니메이션
            typedTitle = ""
            for (i, c) in target.enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.18) {
                    typedTitle.append(c)
                }
            }
        }
    }
}

// MARK: - Step 3: Key / Tempo / 박자

private struct Step3Demo: View {
    var body: some View {
        HStack(spacing: Spacing.sm) {
            field(label: "키", value: "C")
            field(label: "BPM", value: "120")
            field(label: "박자", value: "4/4")
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
    }

    private func field(label: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color.brandAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.md)
                .background(Color.brandAccent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
    }
}

// MARK: - Step 4: 저장 완료

private struct Step4Demo: View {
    @State private var scale: CGFloat = 0.7

    var body: some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(Color.brandAccent.opacity(0.18))
                    .frame(width: 88, height: 88)
                Image(systemName: "checkmark")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(Color.brandAccent)
            }
            .scaleEffect(scale)

            Text("\"새 찬양\" 곡이 추가됐어요")
                .font(.cardTitle)
                .foregroundStyle(Color.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
                scale = 1.0
            }
        }
    }
}

#Preview {
    AddSongSimulationView()
        .padding()
}
