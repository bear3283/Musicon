//
//  OnboardingView.swift
//  Musicon
//
//  Created by Claude Code on 2026-03-16.
//  First-launch onboarding flow (3 steps)
//

import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var currentPage: Int = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "music.note",
            iconColor: Color.accentGold,
            title: "곡 추가하기",
            subtitle: "나만의 곡 라이브러리를",
            description: "제목, 코드, 템포, 박자, 구조를 기록하고\n악보 이미지도 함께 저장하세요.\n핀으로 중요한 구간을 표시할 수 있어요.",
            accentGradient: [Color.accentGold.opacity(0.8), Color.accentGold.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "music.note.list",
            iconColor: .blue,
            title: "콘티 만들기",
            subtitle: "공연을 완벽하게 준비하세요",
            description: "곡들을 원하는 순서로 모아 콘티를 만드세요.\n날짜, 메모를 기록하고 PDF로 내보내\n팀원들과 공유할 수 있어요.",
            accentGradient: [Color.blue.opacity(0.8), Color.blue.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "guitars",
            iconColor: .green,
            title: "악보 보기 모드",
            subtitle: "무대 위에서 집중하세요",
            description: "공연 중 악보를 탭하면 전체화면으로 볼 수 있어요.\n핀 배지로 섹션을 한눈에 파악하고\n두 손가락으로 확대·축소도 가능해요.",
            accentGradient: [Color.green.opacity(0.8), Color.green.opacity(0.3)]
        )
    ]

    var body: some View {
        ZStack {
            // Background
            Color.backgroundPrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Page TabView
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPageView(page: page)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: currentPage)

                // Bottom controls
                VStack(spacing: 20) {
                    // Page indicator dots
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Circle()
                                .fill(index == currentPage ? Color.accentGold : Color.textTertiary)
                                .frame(width: index == currentPage ? 10 : 7, height: index == currentPage ? 10 : 7)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                        }
                    }

                    // Action button
                    if currentPage < pages.count - 1 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                currentPage += 1
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Text("다음")
                                    .font(.headline)
                                Image(systemName: "chevron.right")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.accentGold)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    } else {
                        Button {
                            DemoDataProvider.createDemoData(context: modelContext)
                            hasCompletedOnboarding = true
                            dismiss()
                        } label: {
                            Text("시작하기")
                                .font(.headline)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.accentGold)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }

                    // Skip button (only on first two pages)
                    if currentPage < pages.count - 1 {
                        Button("건너뛰기") {
                            DemoDataProvider.createDemoData(context: modelContext)
                            hasCompletedOnboarding = true
                            dismiss()
                        }
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                    } else {
                        Color.clear.frame(height: 20)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 40)
                .padding(.top, 16)
            }
        }
    }
}

// MARK: - OnboardingPage Data Model

struct OnboardingPage {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let description: String
    let accentGradient: [Color]
}

// MARK: - Single Page View

struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Icon circle
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: page.accentGradient,
                            center: .center,
                            startRadius: 20,
                            endRadius: 80
                        )
                    )
                    .frame(width: 140, height: 140)

                Image(systemName: page.icon)
                    .font(.system(size: 56, weight: .regular))
                    .foregroundStyle(.white)
                    .symbolRenderingMode(.hierarchical)
            }
            .padding(.bottom, 40)

            // Subtitle
            Text(page.subtitle)
                .font(.subheadline)
                .foregroundStyle(page.iconColor)
                .fontWeight(.semibold)
                .padding(.bottom, 8)

            // Title
            Text(page.title)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.bottom, 20)

            // Description
            Text(page.description)
                .font(.body)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 28)

            Spacer()
        }
    }
}

#Preview {
    OnboardingView()
}
