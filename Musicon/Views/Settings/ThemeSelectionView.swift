//
//  ThemeSelectionView.swift
//  Musicon
//
//  6개 테마 선택 화면. 카드형 리스트 + 미리보기 스와치 + 체크마크.
//

import SwiftUI

struct ThemeSelectionView: View {
    @State private var themeManager = ThemeManager.shared

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            ScrollView {
                VStack(spacing: Spacing.md) {
                    ForEach(AppTheme.allCases) { theme in
                        themeCard(theme)
                    }
                }
                .padding(Spacing.md)
            }
        }
        .navigationTitle(LocalizedString.settingsThemeSelectTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func themeCard(_ theme: AppTheme) -> some View {
        let palette = theme.palette
        let isSelected = themeManager.current == theme

        Button {
            withAnimation(MusiconMotion.snap) {
                themeManager.current = theme
            }
        } label: {
            HStack(spacing: Spacing.md) {
                // 스와치 미리보기
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(palette.surface)
                    HStack(spacing: 4) {
                        Circle().fill(palette.accent).frame(width: 14, height: 14)
                        Circle().fill(palette.textPrimary).frame(width: 14, height: 14)
                        Circle().fill(palette.textSecondary).frame(width: 14, height: 14)
                    }
                }
                .frame(width: 64, height: 48)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.borderLight, lineWidth: 1)
                )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(theme.emoji)
                        Text(theme.displayName)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                    }
                    Text(theme.subtitle)
                        .font(.cardCaption)
                        .foregroundStyle(Color.textSecondary)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color.brandAccent)
                } else {
                    Image(systemName: "circle")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(Color.textTertiary)
                }
            }
            .padding(Spacing.md)
            .frame(maxWidth: .infinity)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .stroke(isSelected ? Color.brandAccent : Color.clear, lineWidth: 2)
            )
            .ambientShadow(intensity: 0.5)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(MusiconHaptic.selection, trigger: isSelected)
    }
}

#Preview {
    NavigationStack {
        ThemeSelectionView()
    }
}
