//
//  HelpArticleDetailView.swift
//  Musicon
//
//  사용법 설명 상세 화면. Phase 1: 텍스트 단계별 가이드 + 팁.
//  Phase 2 에서 시뮬레이션 자리 (simulationPlaceholder) 를 실제 SwiftUI 데모로 교체 예정.
//

import SwiftUI

struct HelpArticleDetailView: View {
    let article: HelpArticle

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    questionHeader
                    bodyCard
                    simulationContent
                    if !article.tips.isEmpty {
                        tipsCard
                    }
                }
                .padding(Spacing.md)
            }
        }
        .navigationTitle(article.category.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Header

    private var questionHeader: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // 카테고리 배지
            HStack(spacing: 6) {
                Image(systemName: article.category.icon)
                    .font(.system(size: 11, weight: .semibold))
                Text(article.category.displayName)
                    .font(.cardCaption)
            }
            .foregroundStyle(Color.brandAccent)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, 4)
            .background(Color.brandAccent.opacity(0.12))
            .clipShape(Capsule())

            Text(article.question)
                .font(.sectionTitle)
                .foregroundStyle(Color.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(article.summary)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Body Card (단계별 가이드)

    private var bodyCard: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            ForEach(Array(article.body.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
        .ambientShadow(intensity: 0.5)
    }

    // MARK: - Simulation Routing

    @ViewBuilder
    private var simulationContent: some View {
        switch article.simulationKey {
        case "add-song":          AddSongSimulationView()
        case "edit-song-info":    EditSongInfoSimulationView()
        case "add-sheet-music":   AddSheetMusicSimulationView()
        case "song-structure":    SongStructureSimulationView()
        case "structure-grouping": StructureGroupingSimulationView()
        case "create-setlist":    CreateSetlistSimulationView()
        case "reorder-setlist":   ReorderSetlistSimulationView()
        case "export-pdf":        ExportPDFSimulationView()
        case "chord-preview":     ChordPreviewSimulationView()
        case "chord-pin":         ChordPinSimulationView()
        case "annotation":        AnnotationSimulationView()
        case "share-song":        ShareSongSimulationView()
        case "icloud-sync":       iCloudSyncSimulationView()
        case "receive-share":     ReceiveShareSimulationView()
        case "tag-management":    TagManagementSimulationView()
        case "folder-organize":   FolderOrganizeSimulationView()
        default:
            simulationPlaceholder
        }
    }

    // MARK: - Simulation Placeholder (Phase 2 미구현 시나리오용)

    private var simulationPlaceholder: some View {
        VStack(spacing: Spacing.sm) {
            ZStack {
                StaffLinesPattern(opacity: 0.06)
                    .frame(width: 220)
                Image(systemName: "play.rectangle.fill")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(Color.brandAccent.opacity(0.7))
            }
            .frame(height: 64)

            Text("시뮬레이션 준비 중")
                .font(.cardTitle)
                .foregroundStyle(Color.textPrimary)

            Text("이 기능의 단계별 인터랙티브 데모는 다음 업데이트에서 제공됩니다.")
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.md)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
        .background(Color.surfaceSubtle)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
        .overlay(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .stroke(Color.borderLight, style: StrokeStyle(lineWidth: 1, dash: [4]))
        )
    }

    // MARK: - Tips Card

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 13, weight: .semibold))
                Text("팁")
                    .font(.cardTitle)
            }
            .foregroundStyle(Color.brandAccent)

            ForEach(Array(article.tips.enumerated()), id: \.offset) { _, tip in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundStyle(Color.brandAccent)
                    Text(tip)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brandAccent.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
    }
}

#Preview {
    NavigationStack {
        HelpArticleDetailView(article: HelpContent.articles[0])
    }
}
