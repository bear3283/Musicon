//
//  ChordPreviewSimulationView.swift
//  Musicon
//
//  "코드 미리듣기" 4 step 시뮬레이션.
//

import SwiftUI

struct ChordPreviewSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "🎹 버튼 탭",
                description: "곡/콘티 상세 화면 우상단의 피아노 키 아이콘을 탭하세요.",
                demo: { Step1Demo() }
            ),
            SimulationStep(
                title: "PiP 카드 등장",
                description: "코드 미리듣기 카드가 떠 있고, 헤더의 빈 영역을 드래그해서 위치를 옮길 수 있습니다.",
                demo: { Step2Demo() }
            ),
            SimulationStep(
                title: "루트 · 품질 선택",
                description: "좌측 picker 로 루트(C, D, E...) 를, 우측 picker 로 품질(Major, m7, sus4...) 을 선택합니다.",
                demo: { Step3Demo() }
            ),
            SimulationStep(
                title: "재생 또는 진행에 추가",
                description: "▶ 버튼으로 단일 재생, \"+ 진행\" 으로 진행 빌더에 추가합니다. 하단 \"전체\" 버튼은 진행 전체 재생.",
                demo: { Step4Demo() }
            )
        ])
    }
}

// MARK: - Step 1: toolbar 🎹

private struct Step1Demo: View {
    var body: some View {
        VStack(spacing: Spacing.sm) {
            // 가짜 toolbar
            HStack(spacing: 12) {
                Image(systemName: "chevron.left")
                    .foregroundStyle(Color.brandAccent)
                Text("예수 우리 왕이여")
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Image(systemName: "pianokeys")
                    .font(.system(size: 18))
                    .foregroundStyle(Color.brandAccent)
                    .frame(width: 36, height: 36)
                    .pulseHighlight()
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.brandAccent.opacity(0.4))
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Spacer()
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
    }
}

// MARK: - Step 2: PiP 카드 등장

private struct Step2Demo: View {
    @State private var dragOffset: CGSize = .zero
    @State private var animate = false

    var body: some View {
        ZStack {
            // PiP mockup
            VStack(spacing: 0) {
                // header
                HStack(spacing: 6) {
                    Capsule()
                        .fill(Color.textTertiary.opacity(0.5))
                        .frame(width: 28, height: 4)
                    Spacer()
                    Text("코드 미리 듣기")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(.horizontal, 12)
                .frame(height: 32)
                .pulseHighlight()

                // body (간단 요약)
                HStack(spacing: 6) {
                    pickerBox("코드", "C")
                    pickerBox("품질", "M")
                    playBtn
                }
                .padding(8)
            }
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .ambientShadow(intensity: 0.8)
            .frame(width: 220)
            .offset(dragOffset)
        }
        .frame(height: 200)
        .onAppear {
            // 자동 흔들림
            withAnimation(.easeInOut(duration: 0.6)) {
                dragOffset = CGSize(width: 12, height: -6)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                    dragOffset = .zero
                }
            }
        }
    }

    private func pickerBox(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.system(size: 8)).foregroundStyle(Color.textTertiary)
            Text(value).font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .frame(width: 36, height: 36)
                .background(Color.surfaceSubtle)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }

    private var playBtn: some View {
        Image(systemName: "play.fill")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(LinearGradient.accentGlow)
            .clipShape(Circle())
    }
}

// MARK: - Step 3: picker 선택

private struct Step3Demo: View {
    @State private var rootIndex = 0
    private let roots = ["C", "D", "E", "F", "G"]
    private let qualities = ["Major", "m", "7", "maj7"]

    var body: some View {
        HStack(spacing: Spacing.md) {
            pickerColumn("코드", values: roots, selected: rootIndex)
            pickerColumn("품질", values: qualities, selected: 0)
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
        .onAppear {
            // 루트 picker 가 천천히 스크롤되는 듯한 애니메이션
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeInOut(duration: 0.8)) { rootIndex = 2 }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation(.easeInOut(duration: 0.6)) { rootIndex = 4 }
            }
        }
    }

    private func pickerColumn(_ label: String, values: [String], selected: Int) -> some View {
        VStack(spacing: 6) {
            Text(label)
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)

            VStack(spacing: 4) {
                ForEach(0..<values.count, id: \.self) { i in
                    Text(values[i])
                        .font(.system(size: 15, design: .rounded))
                        .fontWeight(i == selected ? .bold : .regular)
                        .foregroundStyle(i == selected ? Color.brandAccent : Color.textTertiary)
                        .opacity(abs(i - selected) > 1 ? 0.3 : (i == selected ? 1 : 0.6))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.sm)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

// MARK: - Step 4: 진행에 추가 + 전체 재생

private struct Step4Demo: View {
    var body: some View {
        VStack(spacing: Spacing.md) {
            // + 진행 버튼 강조
            HStack(spacing: 4) {
                Image(systemName: "plus").font(.system(size: 13, weight: .bold))
                Text("진행").font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Color.brandAccent)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color.brandAccent.opacity(0.18))
            .clipShape(Capsule())
            .pulseHighlight()

            // 진행 칩 4개
            HStack(spacing: 6) {
                ForEach(["G", "Am7", "C", "D"], id: \.self) { name in
                    HStack(spacing: 4) {
                        Text(name)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.textPrimary)
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.textSecondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.surfaceSubtle)
                    .clipShape(Capsule())
                }
            }

            // 전체 재생 (단일 재생과 동일한 외관)
            VStack(spacing: 1) {
                Image(systemName: "play.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text("전체")
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: 45, height: 45)
            .background(LinearGradient.accentGlow)
            .clipShape(Circle())
            .ambientShadow(color: .brandAccent, intensity: 1.2)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
    }
}

#Preview {
    ChordPreviewSimulationView()
        .padding()
}
