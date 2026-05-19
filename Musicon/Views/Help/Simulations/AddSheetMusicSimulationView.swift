//
//  AddSheetMusicSimulationView.swift
//

import SwiftUI

struct AddSheetMusicSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "악보 카드로 이동",
                description: "곡 상세 화면에서 악보 카드까지 스크롤합니다.",
                demo: { S1() }
            ),
            SimulationStep(
                title: "이미지 또는 PDF 선택",
                description: "\"이미지 추가\" 또는 \"PDF / 파일 추가\" 버튼을 탭해 사진 라이브러리 / 파일에서 가져옵니다.",
                demo: { S2() }
            ),
            SimulationStep(
                title: "추가 완료",
                description: "여러 장도 한 번에 선택할 수 있고, PDF 의 다중 페이지는 자동으로 분할됩니다.",
                demo: { S3() }
            )
        ])
    }

    private struct S1: View {
        var body: some View {
            VStack(spacing: 6) {
                Text("악보").font(.cardCaption).foregroundStyle(Color.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                ZStack {
                    StaffLinesPattern(opacity: 0.1).frame(width: 200)
                    Image(systemName: "music.note")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(Color.brandAccent.opacity(0.6))
                }
                .frame(height: 100)
                Text("악보 이미지가 없습니다").font(.cardCaption).foregroundStyle(Color.textTertiary)
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        var body: some View {
            HStack(spacing: 8) {
                button(icon: "photo", label: "이미지 추가", highlighted: true)
                button(icon: "doc", label: "PDF / 파일 추가", highlighted: false)
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }

        private func button(icon: String, label: String, highlighted: Bool) -> some View {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 12, weight: .semibold))
                Text(label).font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Color.brandAccent)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(Color.brandAccent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .if(highlighted) { $0.pulseHighlight() }
        }
    }

    private struct S3: View {
        @State private var loaded = false
        var body: some View {
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.surfaceCard)
                            .overlay(
                                Image(systemName: "music.note")
                                    .font(.system(size: 18))
                                    .foregroundStyle(Color.brandAccent.opacity(0.4))
                            )
                            .frame(width: 60, height: 80)
                            .scaleEffect(loaded ? 1 : 0.6)
                            .opacity(loaded ? 1 : 0)
                            .animation(.spring(response: 0.45, dampingFraction: 0.7).delay(Double(i) * 0.15), value: loaded)
                    }
                }
                Text("3장 추가됨").font(.cardCaption).foregroundStyle(Color.textSecondary).padding(.top, 6)
            }
            .frame(maxWidth: .infinity).frame(height: 200)
            .onAppear { loaded = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { loaded = true } }
        }
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
