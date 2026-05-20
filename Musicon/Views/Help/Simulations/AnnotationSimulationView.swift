//
//  AnnotationSimulationView.swift
//

import SwiftUI

struct AnnotationSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "필기 도구 활성화",
                           description: "악보 전체 보기에서 필기 도구 아이콘을 탭하면 PencilKit 팔레트가 표시됩니다.",
                           demo: { S1() }),
            SimulationStep(title: "Apple Pencil 또는 손가락 필기",
                           description: "펜·연필·형광펜 중 원하는 도구로 악보 위에 자유롭게 필기합니다.",
                           demo: { S2() }),
            SimulationStep(title: "자동 저장 + iCloud 동기화",
                           description: "보기 모드를 닫으면 필기가 자동 저장되고 다른 기기와 동기화됩니다.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            HStack(spacing: 10) {
                ForEach(["pencil.tip", "highlighter", "scribble", "eraser"], id: \.self) { tool in
                    Image(systemName: tool)
                        .font(.system(size: 16))
                        .foregroundStyle(tool == "pencil.tip" ? .white : Color.brandAccent)
                        .frame(width: 40, height: 40)
                        .background(tool == "pencil.tip" ? AnyShapeStyle(LinearGradient.accentGlow) : AnyShapeStyle(Color.brandAccent.opacity(0.12)))
                        .clipShape(Circle())
                        .if(tool == "pencil.tip") { $0.pulseHighlight() }
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        @State private var progress: CGFloat = 0
        var body: some View {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(Color.surfaceCard)
                    .overlay(StaffLinesPattern(opacity: 0.25).frame(width: 200))

                // 가짜 필기 — 손글씨 같은 path
                Path { p in
                    p.move(to: CGPoint(x: 40, y: 90))
                    p.addCurve(to: CGPoint(x: 100, y: 100),
                               control1: CGPoint(x: 60, y: 70),
                               control2: CGPoint(x: 80, y: 110))
                    p.addCurve(to: CGPoint(x: 170, y: 80),
                               control1: CGPoint(x: 130, y: 95),
                               control2: CGPoint(x: 150, y: 70))
                }
                .trim(from: 0, to: progress)
                .stroke(Color.brandAccent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
            .frame(height: 200)
            .padding(.horizontal, Spacing.md)
            .onAppear {
                progress = 0
                withAnimation(.easeInOut(duration: 1.5)) { progress = 1.0 }
            }
        }
    }

    private struct S3: View {
        @State private var rotate = 0.0
        var body: some View {
            VStack(spacing: Spacing.md) {
                Image(systemName: "icloud.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(Color.brandAccent)
                    .overlay(
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .rotationEffect(.degrees(rotate))
                            .offset(x: 10, y: 8)
                    )
                Text("필기가 iCloud 에 자동 저장됨").font(.cardSubtitle.weight(.semibold)).foregroundStyle(Color.textPrimary)
                Text("다른 기기에서도 동일하게 보입니다").font(.cardCaption).foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity).frame(height: 200)
            .onAppear {
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                    rotate = 360
                }
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
