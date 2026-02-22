//
//  StatisticsView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Statistics dashboard for songs and setlists (Phase 4)
//

import SwiftUI
import SwiftData
import Charts

struct StatisticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var songs: [Song]
    @Query private var setlists: [Setlist]
    @Query private var tags: [Tag]
    @Query private var folders: [Folder]

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                // 요약 카드
                SummaryCardsSection(
                    songCount: songs.count,
                    setlistCount: setlists.count,
                    tagCount: tags.count,
                    folderCount: folders.count,
                    favoriteCount: songs.filter { $0.isFavorite }.count + setlists.filter { $0.isFavorite }.count
                )

                // 곡 통계
                if !songs.isEmpty {
                    SongStatisticsSection(songs: songs)
                }

                // 콘티 통계
                if !setlists.isEmpty {
                    SetlistStatisticsSection(setlists: setlists)
                }

                // 태그 통계
                if !tags.isEmpty {
                    TagStatisticsSection(tags: tags)
                }

                // 최근 활동
                RecentActivitySection(songs: songs, setlists: setlists)
            }
            .padding()
        }
        .navigationTitle(LocalizedString.statisticsTitle.localized)
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - Summary Cards Section

struct SummaryCardsSection: View {
    let songCount: Int
    let setlistCount: Int
    let tagCount: Int
    let folderCount: Int
    let favoriteCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsOverview.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.md) {
                StatCard(title: LocalizedString.statisticsTotalSongs.localized, value: "\(songCount)", icon: "music.note", color: .accentGold)
                StatCard(title: LocalizedString.statisticsTotalSetlists.localized, value: "\(setlistCount)", icon: "music.note.list", color: .blue)
                StatCard(title: LocalizedString.statisticsTotalTags.localized, value: "\(tagCount)", icon: "tag", color: .purple)
                StatCard(title: LocalizedString.statisticsFavorites.localized, value: "\(favoriteCount)", icon: "star.fill", color: .yellow)
            }
        }
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                Spacer()
            }

            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)

            Text(title)
                .font(.labelMedium)
                .foregroundStyle(Color.textSecondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
        .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
    }
}

// MARK: - Song Statistics Section

struct SongStatisticsSection: View {
    let songs: [Song]

    private var keyDistribution: [(key: String, count: Int)] {
        let keyed = songs.compactMap { $0.key.map { (key: $0, song: ()) } }
        let grouped = Dictionary(grouping: keyed) { $0.key }
        return grouped.map { (key: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
            .prefix(8)
            .map { $0 }
    }

    private var tempoStats: (min: Int, max: Int, avg: Int) {
        let tempos = songs.compactMap { $0.tempo }
        guard !tempos.isEmpty else { return (0, 0, 0) }
        let min = tempos.min() ?? 0
        let max = tempos.max() ?? 0
        let avg = tempos.reduce(0, +) / tempos.count
        return (min, max, avg)
    }

    private var timeSignatureDistribution: [(signature: String, count: Int)] {
        let signatures = songs.compactMap { $0.timeSignature.map { (sig: $0, song: ()) } }
        let grouped = Dictionary(grouping: signatures) { $0.sig }
        return grouped.map { (signature: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsSongAnalysis.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            // 템포 통계
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text(LocalizedString.statisticsTempoRange.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                HStack(spacing: Spacing.lg) {
                    VStack {
                        Text("\(tempoStats.min)")
                            .font(.titleLarge)
                            .foregroundStyle(Color.textPrimary)
                        Text("Min BPM")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }

                    VStack {
                        Text("\(tempoStats.avg)")
                            .font(.titleLarge)
                            .foregroundStyle(Color.accentGold)
                        Text("Avg BPM")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }

                    VStack {
                        Text("\(tempoStats.max)")
                            .font(.titleLarge)
                            .foregroundStyle(Color.textPrimary)
                        Text("Max BPM")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))

            // 코드별 분포
            if !keyDistribution.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.statisticsKeyDistribution.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    Chart(keyDistribution, id: \.key) { item in
                        BarMark(
                            x: .value("Key", item.key),
                            y: .value("Count", item.count)
                        )
                        .foregroundStyle(Color.accentGold.gradient)
                        .cornerRadius(4)
                    }
                    .frame(height: 150)
                    .chartXAxis {
                        AxisMarks(values: .automatic) { _ in
                            AxisValueLabel()
                        }
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            }

            // 박자별 분포
            if !timeSignatureDistribution.isEmpty {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.statisticsTimeSignature.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    HStack(spacing: Spacing.md) {
                        ForEach(timeSignatureDistribution, id: \.signature) { item in
                            VStack {
                                Text(item.signature)
                                    .font(.titleSmall)
                                    .foregroundStyle(Color.accentGold)
                                Text("\(item.count)")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                        }
                    }
                }
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            }
        }
    }
}

// MARK: - Setlist Statistics Section

struct SetlistStatisticsSection: View {
    let setlists: [Setlist]

    private var avgSongsPerSetlist: Double {
        guard !setlists.isEmpty else { return 0 }
        let totalSongs = setlists.reduce(0) { $0 + ($1.items ?? []).count }
        return Double(totalSongs) / Double(setlists.count)
    }

    private var upcomingSetlists: Int {
        let now = Date()
        return setlists.filter { ($0.performanceDate ?? .distantPast) > now }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsSetlistAnalysis.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            HStack(spacing: Spacing.md) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(LocalizedString.statisticsAvgSongs.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                    Text(String(format: "%.1f", avgSongsPerSetlist))
                        .font(.titleLarge)
                        .foregroundStyle(Color.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(LocalizedString.statisticsUpcoming.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                    Text("\(upcomingSetlists)")
                        .font(.titleLarge)
                        .foregroundStyle(Color.blue)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            }
        }
    }
}

// MARK: - Tag Statistics Section

struct TagStatisticsSection: View {
    let tags: [Tag]

    private var topTags: [Tag] {
        tags.sorted { $0.totalUsageCount > $1.totalUsageCount }.prefix(5).map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsTopTags.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            VStack(spacing: Spacing.sm) {
                ForEach(topTags) { tag in
                    HStack {
                        Circle()
                            .fill(Color(hex: tag.colorHex) ?? Color.accentGold)
                            .frame(width: 12, height: 12)

                        Text(tag.name)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textPrimary)

                        Spacer()

                        Text("\(tag.totalUsageCount)")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)
                    }
                    .padding(.vertical, Spacing.xs)
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
    }
}

// MARK: - Recent Activity Section

struct RecentActivitySection: View {
    let songs: [Song]
    let setlists: [Setlist]

    private var recentSongs: [Song] {
        songs.sorted { $0.updatedAt > $1.updatedAt }.prefix(3).map { $0 }
    }

    private var recentSetlists: [Setlist] {
        setlists.sorted { $0.updatedAt > $1.updatedAt }.prefix(3).map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsRecentActivity.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            VStack(spacing: Spacing.sm) {
                ForEach(recentSongs) { song in
                    HStack {
                        Image(systemName: "music.note")
                            .font(.caption)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 20)

                        Text(song.title)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        Text(song.updatedAt, style: .relative)
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                }

                Divider()

                ForEach(recentSetlists) { setlist in
                    HStack {
                        Image(systemName: "music.note.list")
                            .font(.caption)
                            .foregroundStyle(.blue)
                            .frame(width: 20)

                        Text(setlist.title)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        Text(setlist.updatedAt, style: .relative)
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        StatisticsView()
    }
    .modelContainer(for: [Song.self, Setlist.self, Tag.self, Folder.self], inMemory: true)
}
