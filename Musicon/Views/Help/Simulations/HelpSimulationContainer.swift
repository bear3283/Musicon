//
//  HelpSimulationContainer.swift
//  Musicon
//
//  헬프 시뮬레이션 공통 셸. step indicator + 데모 영역 + 컨트롤.
//  각 시뮬레이션은 SimulationStep 배열을 제공하고 step 별로 다른 데모 콘텐츠를 표시.
//

import SwiftUI

// MARK: - Step Model

struct SimulationStep {
    let title: String
    let description: String
    let demo: () -> AnyView

    init<V: View>(title: String, description: String, @ViewBuilder demo: @escaping () -> V) {
        self.title = title
        self.description = description
        self.demo = { AnyView(demo()) }
    }
}

// MARK: - Container

struct HelpSimulationContainer: View {
    let steps: [SimulationStep]

    @State private var currentStep: Int = 0

    var body: some View {
        VStack(spacing: Spacing.md) {
            // Step indicator (1 / N)
            stepIndicator

            // Demo area
            steps[currentStep].demo()
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.lg)
                .background(Color.surfaceSubtle)
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))

            // Step text
            VStack(spacing: 6) {
                Text(steps[currentStep].title)
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                Text(steps[currentStep].description)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, Spacing.md)
            .frame(maxWidth: .infinity, alignment: .center)

            // Controls
            controls
        }
        .padding(Spacing.md)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
        .ambientShadow(intensity: 0.5)
    }

    // MARK: - Pieces

    private var stepIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<steps.count, id: \.self) { i in
                Capsule()
                    .fill(i == currentStep ? Color.brandAccent : Color.borderLight)
                    .frame(width: i == currentStep ? 22 : 7, height: 7)
                    .animation(MusiconMotion.snap, value: currentStep)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: Spacing.md) {
            // 처음으로
            Button {
                withAnimation(MusiconMotion.transition) { currentStep = 0 }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 36, height: 36)
                    .background(Color.surfaceSubtle)
                    .clipShape(Circle())
            }
            .disabled(currentStep == 0)
            .opacity(currentStep == 0 ? 0.4 : 1)

            Spacer()

            // 이전
            Button {
                withAnimation(MusiconMotion.transition) {
                    if currentStep > 0 { currentStep -= 1 }
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.brandAccent)
                    .frame(width: 36, height: 36)
                    .background(Color.brandAccent.opacity(0.12))
                    .clipShape(Circle())
            }
            .disabled(currentStep == 0)
            .opacity(currentStep == 0 ? 0.4 : 1)

            // 다음
            Button {
                withAnimation(MusiconMotion.transition) {
                    if currentStep < steps.count - 1 { currentStep += 1 }
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                HStack(spacing: 4) {
                    Text(currentStep == steps.count - 1 ? "완료" : "다음")
                        .font(.cardSubtitle.weight(.semibold))
                    if currentStep < steps.count - 1 {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(
                    currentStep == steps.count - 1
                        ? AnyShapeStyle(Color.textTertiary)
                        : AnyShapeStyle(LinearGradient.accentGlow)
                )
                .clipShape(Capsule())
            }
            .disabled(currentStep == steps.count - 1)
        }
    }
}

// MARK: - Demo Helpers

/// 강조 펄스 — 시뮬레이션 중 사용자가 주목해야 할 요소 표시
struct PulseHighlight: ViewModifier {
    @State private var pulsing = false
    func body(content: Content) -> some View {
        content
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.brandAccent, lineWidth: 3)
                    .scaleEffect(pulsing ? 1.15 : 1.0)
                    .opacity(pulsing ? 0 : 0.85)
                    .animation(
                        .easeOut(duration: 1.0).repeatForever(autoreverses: false),
                        value: pulsing
                    )
            )
            .onAppear { pulsing = true }
    }
}

extension View {
    /// 시뮬레이션 중 강조할 영역에 부착
    func pulseHighlight() -> some View {
        modifier(PulseHighlight())
    }
}
