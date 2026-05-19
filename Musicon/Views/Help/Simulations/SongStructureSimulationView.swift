//
//  SongStructureSimulationView.swift
//

import SwiftUI

struct SongStructureSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "섹션 칩 탭",
                description: "구조 카드 상단의 섹션 칩(V·C·P·B·I·O 등)을 탭하면 곡 구조에 추가됩니다.",
                demo: { S1() }
            ),
            SimulationStep(
                title: "다이어그램 자동 생성",
                description: "탭한 순서대로 화살표 다이어그램이 만들어집니다.",
                demo: { S2() }
            ),
            SimulationStep(
                title: "순서 변경",
                description: "우상단 ↕ 버튼으로 순서 변경 모드를 켜고 드래그합니다.",
                demo: { S3() }
            )
        ])
    }

    private struct S1: View {
        var body: some View {
            HStack(spacing: 6) {
                ForEach(["V", "C", "P", "B", "I", "O"], id: \.self) { name in
                    chip(name, highlighted: name == "V")
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }

        private func chip(_ name: String, highlighted: Bool) -> some View {
            Text(name)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(highlighted ? .white : Color.brandAccent)
                .frame(width: 32, height: 32)
                .background(highlighted ? AnyShapeStyle(LinearGradient.accentGlow) : AnyShapeStyle(Color.brandAccent.opacity(0.15)))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .if(highlighted) { $0.pulseHighlight() }
        }
    }

    private struct S2: View {
        @State private var visible = 0
        private let items = ["I", "V1", "C", "V2", "C", "B", "C"]

        var body: some View {
            VStack {
                FlowDiagram(items: Array(items.prefix(visible)))
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                visible = 0
                for i in 0...items.count {
                    DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.25) {
                        withAnimation(MusiconMotion.snap) { visible = i }
                    }
                }
            }
        }
    }

    private struct S3: View {
        @State private var ordered = ["I", "V1", "C", "V2", "B", "C"]
        @State private var swapped = false

        var body: some View {
            VStack(spacing: 8) {
                HStack {
                    Spacer()
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.brandAccent)
                        .frame(width: 26, height: 26)
                        .background(Color.brandAccent.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .pulseHighlight()
                }

                FlowDiagram(items: ordered)
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                ordered = ["I", "V1", "C", "V2", "B", "C"]
                swapped = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                        ordered.swapAt(3, 4)
                        swapped = true
                    }
                }
            }
        }
    }

    private struct FlowDiagram: View {
        let items: [String]
        var body: some View {
            FlowLayout(spacing: 4) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, name in
                    HStack(spacing: 2) {
                        Text(name)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.brandAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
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
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
