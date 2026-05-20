//
//  ShareSongSimulationView.swift
//  Musicon
//
//  "곡을 다른 사람에게 어떻게 공유하나요?" 3 step 시뮬레이션.
//

import SwiftUI

struct ShareSongSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "📤 공유 버튼 탭",
                description: "곡 상세 화면 우상단의 공유 아이콘을 탭하세요.",
                demo: { Step1Demo() }
            ),
            SimulationStep(
                title: "공유 URL 생성",
                description: "CloudKit 에 곡 정보가 업로드되어 공유 URL 이 만들어집니다 (몇 초 정도 소요).",
                demo: { Step2Demo() }
            ),
            SimulationStep(
                title: "공유 시트",
                description: "메시지·메일·링크 복사 등 원하는 방법으로 받는 사람에게 전달합니다.",
                demo: { Step3Demo() }
            )
        ])
    }
}

// MARK: - Step 1: toolbar 📤

private struct Step1Demo: View {
    var body: some View {
        VStack(spacing: Spacing.sm) {
            HStack(spacing: 12) {
                Image(systemName: "chevron.left")
                    .foregroundStyle(Color.brandAccent)
                Text("예수 우리 왕이여")
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Image(systemName: "pianokeys")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.brandAccent.opacity(0.4))
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.brandAccent)
                    .frame(width: 36, height: 36)
                    .pulseHighlight()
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

// MARK: - Step 2: 진행 중 → URL 생성

private struct Step2Demo: View {
    @State private var loading = true
    @State private var urlVisible = false

    var body: some View {
        VStack(spacing: Spacing.md) {
            if loading {
                ProgressView()
                    .scaleEffect(1.3)
                    .tint(Color.brandAccent)
                Text("공유 URL 생성 중...")
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
            }

            if urlVisible {
                VStack(spacing: Spacing.sm) {
                    Image(systemName: "link")
                        .font(.system(size: 28))
                        .foregroundStyle(Color.brandAccent)
                    Text("musicon.app/share/예수우리왕이여")
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Color.textPrimary)
                        .padding(8)
                        .background(Color.surfaceSubtle)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .pulseHighlight()
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation(MusiconMotion.transition) {
                    loading = false
                    urlVisible = true
                }
            }
        }
    }
}

// MARK: - Step 3: 공유 시트 mockup

private struct Step3Demo: View {
    var body: some View {
        VStack(spacing: Spacing.sm) {
            // 상단: 공유 콘텐츠 미리보기
            HStack(spacing: 8) {
                Image(systemName: "music.note")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(LinearGradient.accentGlow)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 1) {
                    Text("예수 우리 왕이여")
                        .font(.cardSubtitle.weight(.semibold))
                        .foregroundStyle(Color.textPrimary)
                    Text("Musicon에서 공유됨")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.textSecondary)
                }
                Spacer()
            }
            .padding(Spacing.sm)
            .background(Color.surfaceSubtle)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            // 액션 아이콘 행
            HStack(spacing: Spacing.md) {
                actionIcon("message.fill", color: .green, label: "메시지")
                actionIcon("envelope.fill", color: .blue, label: "메일")
                actionIcon("link", color: Color.brandAccent, label: "링크 복사")
                actionIcon("square.and.arrow.up", color: .secondary, label: "기타")
            }
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
    }

    private func actionIcon(_ systemName: String, color: Color, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemName)
                .font(.system(size: 18))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
        }
    }
}

#Preview {
    ShareSongSimulationView().padding()
}
