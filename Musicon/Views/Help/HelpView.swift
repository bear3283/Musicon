//
//  HelpView.swift
//  Musicon
//
//  사용법 설명 (FAQ + 가이드) 메인 진입 화면. Phase 1: 카테고리 그룹 + 검색.
//

import SwiftUI

struct HelpView: View {
    @State private var searchText: String = ""

    private var filteredArticles: [HelpArticle] {
        HelpContent.search(searchText)
    }

    /// 검색 중이면 결과 평면 리스트, 아니면 카테고리별 그룹
    private var groupedSearchResults: [(category: HelpCategory, items: [HelpArticle])] {
        HelpCategory.allCases.compactMap { category in
            let items = filteredArticles.filter { $0.category == category }
            return items.isEmpty ? nil : (category, items)
        }
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            List {
                if groupedSearchResults.isEmpty {
                    emptyState
                } else {
                    ForEach(groupedSearchResults, id: \.category) { group in
                        Section {
                            ForEach(group.items) { article in
                                NavigationLink {
                                    HelpArticleDetailView(article: article)
                                } label: {
                                    articleRow(article)
                                }
                                .listRowBackground(rowBackground)
                                .listRowSeparator(.hidden)
                            }
                        } header: {
                            sectionHeader(group.category)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .contentMargins(.top, 0, for: .scrollContent)
        }
        .navigationTitle(LocalizedString.settingsHowToUse.localized)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "기능 검색")
    }

    // MARK: - Row

    @ViewBuilder
    private func articleRow(_ article: HelpArticle) -> some View {
        HStack(spacing: Spacing.md) {
            iconBadge(article.category.icon)

            VStack(alignment: .leading, spacing: 2) {
                Text(article.question)
                    .font(.cardSubtitle.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(2)
                Text(article.summary)
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }
        }
    }

    // MARK: - Section Header

    @ViewBuilder
    private func sectionHeader(_ category: HelpCategory) -> some View {
        HStack(spacing: 6) {
            Image(systemName: category.icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.brandAccent)
            Text(category.displayName)
                .font(.labelLarge)
                .foregroundStyle(Color.textSecondary)
        }
        .textCase(nil)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.textTertiary)
            Text("검색 결과가 없어요")
                .font(.cardTitle)
                .foregroundStyle(Color.textPrimary)
            Text("다른 키워드로 검색하거나 카테고리를 둘러보세요.")
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .listRowBackground(Color.clear)
    }

    // MARK: - Components

    @ViewBuilder
    private func iconBadge(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.brandAccent)
            .frame(width: 36, height: 36)
            .background(Color.brandAccent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var rowBackground: some View {
        RoundedRectangle(cornerRadius: CornerRadius.medium)
            .fill(Color.surfaceCard)
            .ambientShadow(intensity: 0.5)
            .padding(.vertical, 1)
    }
}

#Preview {
    NavigationStack {
        HelpView()
    }
}
