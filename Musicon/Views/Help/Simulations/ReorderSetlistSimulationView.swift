//
//  ReorderSetlistSimulationView.swift
//

import SwiftUI

struct ReorderSetlistSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "✏️ 편집 모드 진입",
                           description: "콘티 상세 우상단의 펜슬 아이콘을 탭해 편집 모드로 들어갑니다.",
                           demo: { S1() }),
            SimulationStep(title: "≡ 핸들 드래그",
                           description: "곡 좌측의 ≡ 핸들을 길게 누른 채 위/아래로 드래그해 순서를 바꿉니다.",
                           demo: { S2() }),
            SimulationStep(title: "\"완료\" 탭",
                           description: "우상단 \"완료\"를 누르면 새 순서가 저장됩니다.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: "chevron.left").foregroundStyle(Color.brandAccent)
                Text("주일 예배").font(.cardTitle).foregroundStyle(Color.textPrimary)
                Spacer()
                Image(systemName: "pencil")
                    .font(.system(size: 14)).foregroundStyle(Color.brandAccent)
                    .frame(width: 32, height: 32)
                    .background(Color.brandAccent.opacity(0.12)).clipShape(Circle())
                    .pulseHighlight()
            }
            .padding(.horizontal, Spacing.md).padding(.vertical, Spacing.sm)
            .background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        @State private var items = ["예수 우리 왕이여", "주의 임재", "은혜의 강가에"]
        @State private var swapped = false

        var body: some View {
            VStack(spacing: 6) {
                ForEach(Array(items.enumerated()), id: \.element) { idx, name in
                    HStack(spacing: 8) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.textTertiary)
                            .if(idx == 1) { $0.pulseHighlight() }
                        Text("\(idx + 1).").font(.system(size: 11)).foregroundStyle(Color.textSecondary)
                        Text(name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textPrimary)
                        Spacer()
                    }
                    .padding(8).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                items = ["예수 우리 왕이여", "주의 임재", "은혜의 강가에"]
                swapped = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                        items.swapAt(1, 2)
                        swapped = true
                    }
                }
            }
        }
    }

    private struct S3: View {
        @State private var scale: CGFloat = 0.7
        var body: some View {
            VStack(spacing: Spacing.md) {
                ZStack {
                    Circle().fill(Color.brandAccent.opacity(0.18)).frame(width: 76, height: 76)
                    Image(systemName: "checkmark").font(.system(size: 30, weight: .bold)).foregroundStyle(Color.brandAccent)
                }
                .scaleEffect(scale)
                Text("순서가 저장되었어요").font(.cardTitle).foregroundStyle(Color.textPrimary)
            }
            .frame(maxWidth: .infinity).frame(height: 200)
            .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { scale = 1.0 } }
        }
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
