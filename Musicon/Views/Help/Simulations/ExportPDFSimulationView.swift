//
//  ExportPDFSimulationView.swift
//

import SwiftUI

struct ExportPDFSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "📄 PDF 메뉴 탭",
                           description: "콘티 상세 우상단의 PDF 아이콘을 탭하면 레이아웃 메뉴가 표시됩니다.",
                           demo: { S1() }),
            SimulationStep(title: "레이아웃 선택",
                           description: "가로 2단 또는 세로 1단 중 원하는 레이아웃을 선택합니다.",
                           demo: { S2() }),
            SimulationStep(title: "PDF 생성 + 공유 시트",
                           description: "PDF 생성 후 공유 시트가 떠 미리보기·저장·전송이 가능합니다.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: "pianokeys").font(.system(size: 14)).foregroundStyle(Color.brandAccent.opacity(0.4))
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: "doc").font(.system(size: 16))
                    Text("PDF").font(.system(size: 6, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 2).padding(.vertical, 1)
                        .background(Color.brandAccent, in: RoundedRectangle(cornerRadius: 2))
                        .offset(x: 3, y: 2)
                }
                .foregroundStyle(Color.brandAccent)
                .frame(width: 32, height: 32)
                .pulseHighlight()
                Image(systemName: "square.and.arrow.up").font(.system(size: 14)).foregroundStyle(Color.brandAccent.opacity(0.4))
                Image(systemName: "pencil").font(.system(size: 14)).foregroundStyle(Color.brandAccent.opacity(0.4))
                Spacer()
            }
            .padding(.horizontal, Spacing.md).padding(.vertical, Spacing.sm)
            .background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        var body: some View {
            HStack(spacing: 10) {
                layoutCard(icon: "rectangle.split.2x1", label: "가로 2단", highlighted: true)
                layoutCard(icon: "rectangle.portrait", label: "세로 1단", highlighted: false)
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }

        private func layoutCard(icon: String, label: String, highlighted: Bool) -> some View {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 36, weight: .light))
                Text(label).font(.cardSubtitle.weight(.semibold))
            }
            .foregroundStyle(Color.brandAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color.brandAccent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .if(highlighted) { $0.pulseHighlight() }
        }
    }

    private struct S3: View {
        @State private var loaded = false
        var body: some View {
            VStack(spacing: 8) {
                if !loaded {
                    ProgressView().tint(Color.brandAccent).scaleEffect(1.2)
                    Text("PDF 생성 중...").font(.cardCaption).foregroundStyle(Color.textSecondary)
                } else {
                    HStack(spacing: 6) {
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "doc.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(Color.brandAccent)
                            Text("PDF").font(.system(size: 7, weight: .bold)).foregroundStyle(.white)
                                .padding(.horizontal, 2).padding(.vertical, 1)
                                .background(Color.brandAccent, in: RoundedRectangle(cornerRadius: 2))
                                .offset(x: 5, y: 3)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("주일예배_20260524.pdf").font(.cardSubtitle.weight(.semibold)).foregroundStyle(Color.textPrimary)
                            Text("3 페이지 · 248KB").font(.system(size: 9)).foregroundStyle(Color.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(8).background(Color.surfaceSubtle).clipShape(RoundedRectangle(cornerRadius: 10))

                    HStack(spacing: 12) {
                        actionIcon("eye.fill", "미리보기")
                        actionIcon("square.and.arrow.down", "저장")
                        actionIcon("envelope.fill", "공유")
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                loaded = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    withAnimation(MusiconMotion.transition) { loaded = true }
                }
            }
        }

        private func actionIcon(_ icon: String, _ label: String) -> some View {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 16)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.brandAccent).clipShape(RoundedRectangle(cornerRadius: 10))
                Text(label).font(.system(size: 9)).foregroundStyle(Color.textSecondary)
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
