//
//  StatisticsView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Updated on 2026-03-27 — 공연 캘린더 히트맵 추가 (Phase 2 인사이트 대시보드)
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

                // 공연 캘린더 히트맵
                if !setlists.isEmpty {
                    PerformanceCalendarSection(setlists: setlists)
                }

                // 콘티 통계
                if !setlists.isEmpty {
                    SetlistStatisticsSection(setlists: setlists)
                }

                // 태그 통계
                if !tags.isEmpty {
                    TagStatisticsSection(tags: tags)
                }

                // 콘티에 많이 등록된 찬양
                if !setlists.isEmpty {
                    TopSongsInSetlistsSection(setlists: setlists)
                }

                // 최근 활동
                RecentActivitySection(songs: songs, setlists: setlists)
            }
            .padding()
        }
        .navigationTitle(LocalizedString.statisticsTitle.localized)
        .background(Color.brandSurface)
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

            HStack(spacing: 0) {
                SummaryStatItem(value: "\(songCount)", label: LocalizedString.statisticsTotalSongs.localized, icon: "music.note", color: .brandAccent)
                Divider().frame(height: 40)
                SummaryStatItem(value: "\(setlistCount)", label: LocalizedString.statisticsTotalSetlists.localized, icon: "music.note.list", color: .blue)
                Divider().frame(height: 40)
                SummaryStatItem(value: "\(tagCount)", label: LocalizedString.statisticsTotalTags.localized, icon: "tag", color: .purple)
                Divider().frame(height: 40)
                SummaryStatItem(value: "\(favoriteCount)", label: LocalizedString.statisticsFavorites.localized, icon: "star.fill", color: .yellow)
            }
            .padding(.vertical, Spacing.md)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
            .shadow(color: .black.opacity(0.05), radius: 4, y: 2)
        }
    }
}

struct SummaryStatItem: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(Color.textPrimary)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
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
                            .foregroundStyle(Color.brandAccent)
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
                        .foregroundStyle(Color.brandAccent.gradient)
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
                                    .foregroundStyle(Color.brandAccent)
                                Text("\(item.count)")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(Color.surfaceSubtle)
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
                            .fill(Color(hex: tag.colorHex))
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

// MARK: - Top Songs In Setlists Section

struct TopSongsInSetlistsSection: View {
    let setlists: [Setlist]

    private var topSongs: [(title: String, count: Int)] {
        var countMap: [String: Int] = [:]
        for setlist in setlists {
            for item in (setlist.items ?? []) {
                let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { continue }
                countMap[title, default: 0] += 1
            }
        }
        return countMap
            .map { (title: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
            .prefix(10)
            .map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsTopSongsInSetlists.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            if topSongs.isEmpty {
                Text(LocalizedString.statisticsNoSongsInSetlists.localized)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(topSongs.enumerated()), id: \.element.title) { index, item in
                        HStack(spacing: Spacing.md) {
                            Text("\(index + 1)")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(index < 3 ? Color.brandAccent : Color.textTertiary)
                                .frame(width: 20, alignment: .center)

                            Text(item.title)
                                .font(.bodyMedium)
                                .foregroundStyle(Color.textPrimary)
                                .lineLimit(1)

                            Spacer()

                            HStack(spacing: 4) {
                                Image(systemName: "music.note.list")
                                    .font(.caption2)
                                    .foregroundStyle(Color.brandAccent)
                                Text(String(format: LocalizedString.statisticsUsageCount.localized, item.count))
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                        .padding(.vertical, Spacing.sm)
                        .padding(.horizontal, Spacing.md)

                        if index < topSongs.count - 1 {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            }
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
                            .foregroundStyle(Color.brandAccent)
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

// MARK: - Performance Calendar Section

struct PerformanceCalendarSection: View {
    let setlists: [Setlist]

    // 오늘부터 소급 16주(약 4개월) 범위
    private let weekCount = 16
    private let calendar = Calendar.current

    // 날짜 → 공연 수 딕셔너리
    private var countByDate: [DateComponents: Int] {
        var result: [DateComponents: Int] = [:]
        for setlist in setlists {
            guard let date = setlist.performanceDate else { continue }
            let components = calendar.dateComponents([.year, .month, .day], from: date)
            result[components, default: 0] += 1
        }
        return result
    }

    // 16주를 일요일 시작 기준 주(week) 배열로 반환
    private var weeks: [[Date?]] {
        let today = calendar.startOfDay(for: Date())
        // 현재 주의 일요일 찾기
        let weekday = calendar.component(.weekday, from: today)
        let daysToSunday = weekday - 1
        guard let lastSunday = calendar.date(byAdding: .day, value: -daysToSunday, to: today),
              let startSunday = calendar.date(byAdding: .weekOfYear, value: -(weekCount - 1), to: lastSunday)
        else { return [] }

        var result: [[Date?]] = []
        for w in 0..<weekCount {
            var week: [Date?] = []
            for d in 0..<7 {
                if let date = calendar.date(byAdding: .day, value: w * 7 + d, to: startSunday) {
                    // 미래 날짜는 nil
                    week.append(date <= today ? date : nil)
                } else {
                    week.append(nil)
                }
            }
            result.append(week)
        }
        return result
    }

    private func count(for date: Date) -> Int {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return countByDate[components] ?? 0
    }

    private func cellColor(for count: Int) -> Color {
        switch count {
        case 0: return Color.surfaceSubtle
        case 1: return Color.brandAccent.opacity(0.4)
        case 2: return Color.brandAccent.opacity(0.65)
        default: return Color.brandAccent
        }
    }

    // 월 레이블 위치 계산: 해당 주의 1일이 포함된 경우
    private func monthLabel(for weekIndex: Int) -> String? {
        guard let firstDay = weeks[weekIndex].compactMap({ $0 }).first else { return nil }
        let day = calendar.component(.day, from: firstDay)
        guard day <= 7 else { return nil }
        let formatter = DateFormatter()
        // dateFormat에 "M월"을 박아두면 어느 언어에서든 한국어 "월"이 붙는다.
        // 템플릿을 주면 로케일이 알아서 고른다 — ko "3월", en "Mar", ja "3月".
        formatter.setLocalizedDateFormatFromTemplate("MMM")
        return formatter.string(from: firstDay)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(LocalizedString.statisticsPerformanceCalendar.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            VStack(alignment: .leading, spacing: Spacing.sm) {
                // 월 레이블 행
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(0..<weekCount, id: \.self) { w in
                        Text(monthLabel(for: w) ?? "")
                            .font(.system(size: 9))
                            .foregroundStyle(Color.textTertiary)
                            .frame(width: 14)
                    }
                }

                // 히트맵 그리드 (주 × 요일)
                HStack(alignment: .top, spacing: 3) {
                    ForEach(0..<weekCount, id: \.self) { w in
                        VStack(spacing: 3) {
                            ForEach(0..<7, id: \.self) { d in
                                if let date = weeks[w][d] {
                                    let c = count(for: date)
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(cellColor(for: c))
                                        .frame(width: 14, height: 14)
                                        .accessibilityLabel(
                                            c > 0
                                                ? String(format: LocalizedString.statisticsCalendarA11yHasEvent.localized, c)
                                                : LocalizedString.statisticsCalendarA11yNoEvent.localized
                                        )
                                } else {
                                    Color.clear
                                        .frame(width: 14, height: 14)
                                }
                            }
                        }
                    }
                }

                // 범례
                HStack(spacing: Spacing.sm) {
                    Text(LocalizedString.statisticsCalendarLessLabel.localized)
                        .font(.system(size: 10))
                        .foregroundStyle(Color.textTertiary)
                    ForEach([0, 1, 2, 3], id: \.self) { level in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(cellColor(for: level))
                            .frame(width: 12, height: 12)
                    }
                    Text(LocalizedString.statisticsCalendarMoreLabel.localized)
                        .font(.system(size: 10))
                        .foregroundStyle(Color.textTertiary)
                }
                .padding(.top, 4)
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        StatisticsView()
    }
    .modelContainer(for: [Song.self, Setlist.self, Tag.self, Folder.self], inMemory: true)
}
