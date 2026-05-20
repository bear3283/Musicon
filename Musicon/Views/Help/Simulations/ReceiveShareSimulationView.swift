//
//  ReceiveShareSimulationView.swift
//

import SwiftUI

struct ReceiveShareSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "받은 URL 탭",
                           description: "메시지·메일 등에서 받은 공유 URL 을 탭하세요.",
                           demo: { S1() }),
            SimulationStep(title: "앱 자동 열림",
                           description: "Musicon 앱이 자동으로 열리고 가져오기 확인 다이얼로그가 표시됩니다.",
                           demo: { S2() }),
            SimulationStep(title: "라이브러리에 추가 완료",
                           description: "확인 후 곡/콘티가 본인 라이브러리에 추가됩니다.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            VStack(spacing: 4) {
                Text("Message").font(.system(size: 9)).foregroundStyle(Color.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                HStack {
                    Image(systemName: "person.circle.fill").font(.system(size: 22)).foregroundStyle(Color.textTertiary)
                    Text("이 곡 공유드려요").font(.cardCaption).foregroundStyle(Color.textPrimary)
                    Spacer()
                }
                Text("musicon.app/share/예수우리왕이여")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(Color.brandAccent)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.brandAccent.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .pulseHighlight()
            }
            .padding(10).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        var body: some View {
            VStack(spacing: 8) {
                Image(systemName: "music.note")
                    .font(.system(size: 28)).foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(LinearGradient.accentGlow)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Text("\"예수 우리 왕이여\"").font(.cardTitle).foregroundStyle(Color.textPrimary)
                Text("이 곡을 라이브러리로 가져올까요?").font(.cardCaption).foregroundStyle(Color.textSecondary)

                HStack(spacing: 12) {
                    Text("취소").font(.cardSubtitle).foregroundStyle(Color.textSecondary)
                        .padding(.horizontal, 18).padding(.vertical, 8)
                        .background(Color.surfaceSubtle).clipShape(Capsule())
                    Text("가져오기").font(.cardSubtitle.weight(.semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 8)
                        .background(LinearGradient.accentGlow).clipShape(Capsule())
                        .pulseHighlight()
                }
            }
            .frame(maxWidth: .infinity).frame(height: 200)
        }
    }

    private struct S3: View {
        @State private var scale: CGFloat = 0.6
        var body: some View {
            VStack(spacing: Spacing.md) {
                ZStack {
                    Circle().fill(Color.brandAccent.opacity(0.18)).frame(width: 76, height: 76)
                    Image(systemName: "checkmark").font(.system(size: 30, weight: .bold)).foregroundStyle(Color.brandAccent)
                }
                .scaleEffect(scale)
                Text("라이브러리에 추가됨").font(.cardTitle).foregroundStyle(Color.textPrimary)
                Text("이제 자유롭게 편집·수정할 수 있어요").font(.cardCaption).foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity).frame(height: 200)
            .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { scale = 1.0 } }
        }
    }
}
