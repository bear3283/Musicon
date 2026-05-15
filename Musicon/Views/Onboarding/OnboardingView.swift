//
//  OnboardingView.swift
//  Musicon
//
//  V2 — brandSurface 배경, CTA 그래디언트 버튼, rounded 폰트, 햅틱/모션 통일.
//  페이지별 컬러 정체성 (gold/blue/green/purple) 은 의도적으로 유지.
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
            iconColor: Color.brandAccent,
            title: LocalizedString.onboardingPage1Title.localized,
            subtitle: LocalizedString.onboardingPage1Subtitle.localized,
            description: LocalizedString.onboardingPage1Description.localized,
            accentGradient: [Color.brandAccent.opacity(0.85), Color.brandAccent.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "music.note.list",
            iconColor: .blue,
            title: LocalizedString.onboardingPage2Title.localized,
            subtitle: LocalizedString.onboardingPage2Subtitle.localized,
            description: LocalizedString.onboardingPage2Description.localized,
            accentGradient: [Color.blue.opacity(0.85), Color.blue.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "guitars",
            iconColor: .green,
            title: LocalizedString.onboardingPage3Title.localized,
            subtitle: LocalizedString.onboardingPage3Subtitle.localized,
            description: LocalizedString.onboardingPage3Description.localized,
            accentGradient: [Color.green.opacity(0.85), Color.green.opacity(0.3)]
        ),
        OnboardingPage(
            icon: "pencil.tip",
            iconColor: .purple,
            title: LocalizedString.onboardingPage4Title.localized,
            subtitle: LocalizedString.onboardingPage4Subtitle.localized,
            description: LocalizedString.onboardingPage4Description.localized,
            accentGradient: [Color.purple.opacity(0.85), Color.purple.opacity(0.3)]
        )
    ]

    var body: some View {
        Group {
            if DeviceType.isIPad {
                iPadBody
            } else {
                iPhoneBody
            }
        }
        .sensoryFeedback(MusiconHaptic.selection, trigger: currentPage)
    }

    // MARK: - Actions

    private func advance() {
        if currentPage < pages.count - 1 {
            withAnimation(MusiconMotion.transition) {
                currentPage += 1
            }
        } else {
            finish()
        }
    }

    private func finish() {
        DemoDataProvider.createDemoData(context: modelContext)
        hasCompletedOnboarding = true
        dismiss()
    }

    // MARK: - Page Dots

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<pages.count, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? Color.brandAccent : Color.textTertiary.opacity(0.5))
                    .frame(width: index == currentPage ? 22 : 7, height: 7)
                    .animation(MusiconMotion.snap, value: currentPage)
            }
        }
    }

    // MARK: - CTA Button (V2)

    private func ctaButton(isIPad: Bool = false) -> some View {
        Button {
            advance()
        } label: {
            ZStack {
                HStack(spacing: 8) {
                    Text(LocalizedString.onboardingNext.localized)
                        .font(.cardTitle)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .opacity(currentPage < pages.count - 1 ? 1 : 0)

                Text(LocalizedString.onboardingStart.localized)
                    .font(.cardTitle)
                    .opacity(currentPage < pages.count - 1 ? 0 : 1)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: isIPad ? 56 : 52)
            .background(LinearGradient.accentGlow)
            .clipShape(Capsule())
            .ambientShadow(color: .brandAccent, intensity: 1.1)
        }
        .animation(MusiconMotion.transition, value: currentPage)
        .sensoryFeedback(MusiconHaptic.impact, trigger: hasCompletedOnboarding)
    }

    private var skipButton: some View {
        Button(LocalizedString.onboardingSkip.localized) {
            finish()
        }
        .font(.cardSubtitle)
        .foregroundStyle(Color.textSecondary)
        .frame(height: 24)
        .opacity(currentPage < pages.count - 1 ? 1 : 0)
        .animation(MusiconMotion.transition, value: currentPage)
        .disabled(currentPage >= pages.count - 1)
    }

    // MARK: - iPad Layout (2-column)

    private var iPadBody: some View {
        HStack(spacing: 0) {
            // Left panel — gradient + large icon
            ZStack {
                LinearGradient(
                    colors: pages[currentPage].accentGradient,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                .animation(MusiconMotion.transition, value: currentPage)

                VStack(spacing: 32) {
                    Image(systemName: pages[currentPage].icon)
                        .font(.system(size: 120, weight: .regular))
                        .foregroundStyle(.white)
                        .symbolRenderingMode(.hierarchical)
                        .animation(MusiconMotion.transition, value: currentPage)

                    Text("Musicon")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Right panel
            ZStack {
                Color.brandSurface.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    Spacer()

                    TabView(selection: $currentPage) {
                        ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                            iPadPageContent(page: page)
                                .tag(index)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .animation(MusiconMotion.transition, value: currentPage)
                    .frame(maxHeight: 320)

                    Spacer()

                    VStack(spacing: 20) {
                        pageDots
                        ctaButton(isIPad: true)
                        skipButton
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
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(page.iconColor)

            Text(page.title)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)

            Text(page.description)
                .font(.title3)
                .foregroundStyle(Color.textSecondary)
                .lineSpacing(6)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - iPhone Layout

    private var iPhoneBody: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPageView(page: page)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(MusiconMotion.transition, value: currentPage)

                VStack(spacing: 20) {
                    pageDots
                    ctaButton()
                    skipButton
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

// MARK: - Single Page View (iPhone, V2)

struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Icon circle — 보표 ghost + radial gradient + 아이콘
            ZStack {
                StaffLinesPattern(opacity: 0.06)
                    .frame(width: 240)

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
                    .shadow(color: page.iconColor.opacity(0.3), radius: 20, x: 0, y: 8)

                Image(systemName: page.icon)
                    .font(.system(size: 56, weight: .regular))
                    .foregroundStyle(.white)
                    .symbolRenderingMode(.hierarchical)
            }
            .padding(.bottom, Spacing.xl)

            Text(page.subtitle)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(page.iconColor)
                .padding(.bottom, Spacing.sm)

            Text(page.title)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.bottom, Spacing.lg)

            Text(page.description)
                .font(.body)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, Spacing.xl)

            Spacer()
        }
    }
}

#Preview {
    OnboardingView()
}
