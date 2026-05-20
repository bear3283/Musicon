//
//  CreateSetlistSimulationView.swift
//

import SwiftUI

struct CreateSetlistSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "콘티 탭 + 버튼",
                           description: "콘티 탭에서 우하단 + 버튼으로 새 콘티를 만듭니다.",
                           demo: { S1() }),
            SimulationStep(title: "제목과 공연 날짜 입력",
                           description: "콘티 제목과 공연 예정일을 입력합니다.",
                           demo: { S2() }),
            SimulationStep(title: "곡 추가",
                           description: "생성된 콘티에서 \"곡 추가하기\" 버튼으로 라이브러리에서 곡을 선택합니다.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            ZStack {
                VStack(spacing: 6) {
                    miniCard("2026.05.18 청년부 예배", "4곡")
                    miniCard("2026.05.16 새벽기도회", "3곡")
                }
                .padding(.horizontal, Spacing.md)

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
                    }
                }
            }
            .frame(height: 200)
        }

        private func miniCard(_ date: String, _ count: String) -> some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(date).font(.system(size: 9)).foregroundStyle(Color.brandAccent)
                    Text("주일 예배").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textPrimary)
                    Text(count).font(.system(size: 9)).foregroundStyle(Color.textSecondary)
                }
                Spacer()
            }
            .padding(8).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private struct S2: View {
        @State private var typed = ""
        private let target = "주일 1부 예배"
        var body: some View {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("콘티 제목").font(.system(size: 9)).foregroundStyle(Color.textSecondary)
                HStack {
                    Text(typed.isEmpty ? "콘티 제목" : typed)
                        .font(.bodyMedium)
                        .foregroundStyle(typed.isEmpty ? Color.textTertiary : Color.textPrimary)
                    Spacer()
                    Rectangle().fill(Color.brandAccent).frame(width: 2, height: 16).opacity(0.7)
                }
                .padding(10).background(Color.surfaceSubtle).clipShape(RoundedRectangle(cornerRadius: 8))
                .pulseHighlight()

                Text("공연 날짜").font(.system(size: 9)).foregroundStyle(Color.textSecondary).padding(.top, 4)
                HStack {
                    Image(systemName: "calendar").foregroundStyle(Color.brandAccent)
                    Text("2026.05.24").font(.cardSubtitle).foregroundStyle(Color.textPrimary)
                    Spacer()
                }
                .padding(10).background(Color.surfaceSubtle).clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                typed = ""
                for (i, c) in target.enumerated() {
                    DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.12) { typed.append(c) }
                }
            }
        }
    }

    private struct S3: View {
        var body: some View {
            VStack(spacing: 8) {
                Text("곡 목록").font(.system(size: 9)).foregroundStyle(Color.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(["예수 우리 왕이여", "은혜의 강가에", "주님 가신 길"], id: \.self) { name in
                    HStack {
                        Image(systemName: "music.note").font(.system(size: 10)).foregroundStyle(Color.brandAccent)
                        Text(name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textPrimary)
                        Spacer()
                    }
                    .padding(8).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 8))
                }

                HStack(spacing: 4) {
                    Image(systemName: "plus").font(.system(size: 10, weight: .bold))
                    Text("곡 추가하기").font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(LinearGradient.accentGlow).clipShape(Capsule())
                .pulseHighlight()
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }
}
