//
//  OnboardingView.swift
//  Musicon
//
//  Created by Claude Code on 2026-03-16.
//  First-launch onboarding flow (3 steps) — adaptive iPhone/iPad layouts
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
            title: LocalizedString.onboardingPage1Title.localized,
            subtitle: LocalizedString.onboardingPage1Subtitle.localized,
            description: LocalizedString.onboardingPage1Description.localized,
            accentGradient: [Color.accentGold.opacity(0.8), Color.accentGold.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "music.note.list",
            iconColor: .blue,
            title: LocalizedString.onboardingPage2Title.localized,
            subtitle: LocalizedString.onboardingPage2Subtitle.localized,
            description: LocalizedString.onboardingPage2Description.localized,
            accentGradient: [Color.blue.opacity(0.8), Color.blue.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "guitars",
            iconColor: .green,
            title: LocalizedString.onboardingPage3Title.localized,
            subtitle: LocalizedString.onboardingPage3Subtitle.localized,
            description: LocalizedString.onboardingPage3Description.localized,
            accentGradient: [Color.green.opacity(0.8), Color.green.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "pencil.tip",
            iconColor: .purple,
            title: LocalizedString.onboardingPage4Title.localized,
            subtitle: LocalizedString.onboardingPage4Subtitle.localized,
            description: LocalizedString.onboardingPage4Description.localized,
            accentGradient: [Color.purple.opacity(0.8), Color.purple.opacity(0.3)]
        )
    ]

    var body: some View {
        if DeviceType.isIPad {
            iPadBody
        } else {
            iPhoneBody
        }
    }

    // MARK: - iPad Layout (2-column)

    private var iPadBody: some View {
        HStack(spacing: 0) {
            // Left panel — animated gradient + large icon
            ZStack {
                LinearGradient(
                    colors: pages[currentPage].accentGradient,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.4), value: currentPage)

                VStack(spacing: 32) {
                    Image(systemName: pages[currentPage].icon)
                        .font(.system(size: 120, weight: .regular))
                        .foregroundStyle(.white)
                        .symbolRenderingMode(.hierarchical)
                        .animation(.easeInOut(duration: 0.4), value: currentPage)

                    Text("Musicon")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Right panel — content + controls
            ZStack {
                Color.backgroundPrimary
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    Spacer()

                    // Page content (tab-switched)
                    TabView(selection: $currentPage) {
                        ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                            iPadPageContent(page: page)
                                .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .animation(.easeInOut, value: currentPage)
                    .frame(maxHeight: 320)

                    Spacer()

                    // Controls
                    VStack(spacing: 20) {
                        // Page dots
                        HStack(spacing: 8) {
                            ForEach(0..<pages.count, id: \.self) { index in
                                Circle()
                                    .fill(index == currentPage ? Color.accentGold : Color.textTertiary)
                                    .frame(width: index == currentPage ? 10 : 7,
                                           height: index == currentPage ? 10 : 7)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                            }
                        }

                        // Action button
                        Button {
                            if currentPage < pages.count - 1 {
                                withAnimation(.easeInOut(duration: 0.4)) {
                                    currentPage += 1
                                }
                            } else {
                                DemoDataProvider.createDemoData(context: modelContext)
                                hasCompletedOnboarding = true
                                dismiss()
                            }
                        } label: {
                            ZStack {
                                HStack(spacing: 8) {
                                    Text(LocalizedString.onboardingNext.localized).font(.headline)
                                    Image(systemName: "chevron.right").font(.subheadline.weight(.semibold))
                                }
                                .opacity(currentPage < pages.count - 1 ? 1 : 0)

                                Text(LocalizedString.onboardingStart.localized).font(.headline)
                                    .opacity(currentPage < pages.count - 1 ? 0 : 1)
                            }
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.accentGold)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .animation(.easeInOut(duration: 0.3), value: currentPage)

                        // Skip button
                        Button(LocalizedString.onboardingSkip.localized) {
                            DemoDataProvider.createDemoData(context: modelContext)
                            hasCompletedOnboarding = true
                            dismiss()
                        }
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                        .frame(height: 24)
                        .opacity(currentPage < pages.count - 1 ? 1 : 0)
                        .animation(.easeInOut(duration: 0.3), value: currentPage)
                        .disabled(currentPage >= pages.count - 1)
                    }
                    .padding(.bottom, 56)
                }
                .padding(.horizontal, 56)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func iPadPageContent(page: OnboardingPage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(page.subtitle)
                .font(.title3)
                .foregroundStyle(page.iconColor)
                .fontWeight(.semibold)

            Text(page.title)
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(Color.textPrimary)

            Text(page.description)
                .font(.title3)
                .foregroundStyle(Color.textSecondary)
                .lineSpacing(6)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - iPhone Layout (single column with page TabView)

    private var iPhoneBody: some View {
        ZStack {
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

                    // Action button — always present, label animates between 다음 / 시작하기
                    Button {
                        if currentPage < pages.count - 1 {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                currentPage += 1
                            }
                        } else {
                            DemoDataProvider.createDemoData(context: modelContext)
                            hasCompletedOnboarding = true
                            dismiss()
                        }
                    } label: {
                        ZStack {
                            HStack(spacing: 8) {
                                Text(LocalizedString.onboardingNext.localized)
                                    .font(.headline)
                                Image(systemName: "chevron.right")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .opacity(currentPage < pages.count - 1 ? 1 : 0)

                            Text(LocalizedString.onboardingStart.localized)
                                .font(.headline)
                                .opacity(currentPage < pages.count - 1 ? 0 : 1)
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color.accentGold)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .animation(.easeInOut(duration: 0.3), value: currentPage)

                    // Skip button — always present, fades out on last page
                    Button(LocalizedString.onboardingSkip.localized) {
                        DemoDataProvider.createDemoData(context: modelContext)
                        hasCompletedOnboarding = true
                        dismiss()
                    }
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                    .frame(height: 20)
                    .opacity(currentPage < pages.count - 1 ? 1 : 0)
                    .animation(.easeInOut(duration: 0.3), value: currentPage)
                    .disabled(currentPage >= pages.count - 1)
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

// MARK: - Single Page View (iPhone)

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
