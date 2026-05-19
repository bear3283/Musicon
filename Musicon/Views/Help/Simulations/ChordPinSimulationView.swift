//
//  ChordPinSimulationView.swift
//

import SwiftUI

struct ChordPinSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "악보 전체 보기 + 핀 편집 모드",
                           description: "악보를 탭해 전체 보기로 진입한 뒤 \"코드 핀\" 편집 아이콘을 활성화합니다.",
                           demo: { S1() }),
            SimulationStep(title: "악보 위 위치 탭 → 코드 선택",
                           description: "원하는 위치를 탭하면 코드 선택 시트가 떠 있어 코드를 고를 수 있습니다.",
                           demo: { S2() }),
            SimulationStep(title: "핀 배치 완료",
                           description: "핀이 그 위치에 고정됩니다. 드래그로 위치 미세 조정도 가능해요.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(Color.surfaceCard)
                    .overlay(StaffLinesPattern(opacity: 0.2).frame(width: 200))

                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: "pin.fill")
                            .font(.system(size: 14)).foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(LinearGradient.accentGlow)
                            .clipShape(Circle())
                            .pulseHighlight()
                    }
                    Spacer()
                }
                .padding(8)
            }
            .frame(height: 200)
            .padding(.horizontal, Spacing.md)
        }
    }

    private struct S2: View {
        var body: some View {
            VStack(spacing: 8) {
                Text("코드 선택").font(.cardCaption).foregroundStyle(Color.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 6) {
                    ForEach(["G", "Am", "C", "D", "Em"], id: \.self) { name in
                        Text(name)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(name == "G" ? .white : Color.brandAccent)
                            .frame(width: 38, height: 38)
                            .background(name == "G" ? AnyShapeStyle(LinearGradient.accentGlow) : AnyShapeStyle(Color.brandAccent.opacity(0.12)))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .if(name == "G") { $0.pulseHighlight() }
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S3: View {
        @State private var placed = false
        var body: some View {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(Color.surfaceCard)
                    .overlay(StaffLinesPattern(opacity: 0.25).frame(width: 200))

                if placed {
                    Text("G")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(LinearGradient(colors: [Color.brandAccent, Color.brandAccent.opacity(0.85)], startPoint: .top, endPoint: .bottom))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .shadow(color: Color.brandAccent.opacity(0.45), radius: 4, y: 2)
                        .scaleEffect(placed ? 1 : 0.4)
                        .opacity(placed ? 1 : 0)
                        .offset(x: -30, y: -10)
                        .animation(.spring(response: 0.4, dampingFraction: 0.65), value: placed)
                }
            }
            .frame(height: 200)
            .padding(.horizontal, Spacing.md)
            .onAppear { placed = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { placed = true } }
        }
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
