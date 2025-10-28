//
//  SetlistListView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

struct SetlistListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]
    @State private var showingCreateSheet = false
    @State private var showingFilterSheet = false
    @State private var setlistToDelete: Setlist?
    @State private var searchText = ""

    // 필터 상태
    @State private var startDate: Date?
    @State private var endDate: Date?
    @State private var minSongCount: Int?
    @State private var maxSongCount: Int?

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    var filteredSetlists: [Setlist] {
        var result = setlists

        // 검색 필터
        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                ($0.notes?.localizedStandardContains(searchText) ?? false) ||
                ($0.performanceDate != nil && formatDate($0.performanceDate!).localizedStandardContains(searchText))
            }
        }

        // 날짜 필터
        if let startDate = startDate {
            result = result.filter { setlist in
                guard let performanceDate = setlist.performanceDate else { return false }
                return performanceDate >= startDate
            }
        }

        if let endDate = endDate {
            result = result.filter { setlist in
                guard let performanceDate = setlist.performanceDate else { return false }
                return performanceDate <= endDate
            }
        }

        // 곡 수 필터
        if let minSongCount = minSongCount {
            result = result.filter { ($0.items ?? []).count >= minSongCount }
        }

        if let maxSongCount = maxSongCount {
            result = result.filter { ($0.items ?? []).count <= maxSongCount }
        }

        return result
    }

    var hasActiveFilters: Bool {
        startDate != nil || endDate != nil || minSongCount != nil || maxSongCount != nil
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredSetlists.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 60))
                            .foregroundStyle(Color.accentGold)

                        VStack(spacing: 8) {
                            Text(LocalizedString.setlistsEmpty.localized)
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.setlistsEmptyDescription.localized)
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                } else {
                    List {
                        ForEach(filteredSetlists) { setlist in
                            NavigationLink(value: setlist) {
                                SetlistRowView(setlist: setlist)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    setlistToDelete = setlist
                                } label: {
                                    Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                                }
                            }
                            .transition(.opacity.combined(with: .move(edge: .trailing)))
                        }
                    }
                    .animation(.easeInOut(duration: 0.3), value: filteredSetlists.count)
                }
            }
            .navigationTitle(LocalizedString.setlistsTitle.localized)
            .searchable(text: $searchText, prompt: LocalizedString.setlistsSearch.localized)
            .tint(Color.accentGold)
            .navigationDestination(for: Setlist.self) { setlist in
                SetlistDetailView(setlist: setlist)
            }
            .navigationDestination(for: Song.self) { song in
                SongDetailView(song: song)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingFilterSheet = true
                    } label: {
                        Image(systemName: hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(Color.accentGold)
                    }
                    .accessibilityLabel(LocalizedString.a11yFilter.localized)
                    .accessibilityHint(hasActiveFilters ? LocalizedString.a11yFilterSetlistActive.localized : LocalizedString.a11yFilterSetlistInactive.localized)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCreateSheet = true
                    } label: {
                        Image(systemName: "plus.circle")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                    }
                    .accessibilityLabel(LocalizedString.a11ySetlistAdd.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistAddHint.localized)
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateSetlistView()
            }
            .sheet(isPresented: $showingFilterSheet) {
                SetlistFilterView(
                    startDate: $startDate,
                    endDate: $endDate,
                    minSongCount: $minSongCount,
                    maxSongCount: $maxSongCount,
                    onReset: {
                        startDate = nil
                        endDate = nil
                        minSongCount = nil
                        maxSongCount = nil
                    }
                )
            }
            .alert(LocalizedString.alertDeleteSetlistTitle.localized, isPresented: Binding(
                get: { setlistToDelete != nil },
                set: { if !$0 { setlistToDelete = nil } }
            )) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) {
                    setlistToDelete = nil
                }
                Button(LocalizedString.actionDelete.localized, role: .destructive) {
                    if let setlist = setlistToDelete {
                        modelContext.delete(setlist)
                        setlistToDelete = nil
                    }
                }
            } message: {
                if let setlist = setlistToDelete {
                    Text(LocalizedString.alertDeleteSetlistMessage.localized(setlist.title, (setlist.items ?? []).count))
                }
            }
        }
    }
}

struct SetlistRowView: View {
    let setlist: Setlist

    var accessibilityDescription: String {
        var description = setlist.title
        let count = (setlist.items ?? []).count
        description += ", " + (count == 1 ? LocalizedString.songsCountSingular.localized(count) : LocalizedString.songsCount.localized(count))

        if let date = setlist.performanceDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            description += ", " + LocalizedString.setlistPerformanceDate.localized + " " + formatter.string(from: date)
        }

        return description
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(setlist.title)
                .font(.titleSmall)
                .foregroundStyle(Color.textPrimary)

            HStack(spacing: Spacing.md) {
                HStack(spacing: 4) {
                    Image(systemName: "music.note.list")
                        .font(.labelSmall)
                    let count = (setlist.items ?? []).count
                    Text(count == 1 ? LocalizedString.songsCountSingular.localized(count) : LocalizedString.songsCount.localized(count))
                        .font(.labelMedium)
                }
                .foregroundStyle(Color.accentGold)

                Spacer()

                if let date = setlist.performanceDate {
                    Text(date, style: .date)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        .padding(.vertical, Spacing.sm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(LocalizedString.a11ySetlistView.localized)
    }
}

struct CreateSetlistView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var performanceDate = Date()
    @State private var notes = ""

    @State private var showingValidationError = false
    @State private var validationErrorMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.musicBasicInfo.localized) {
                    TextField(LocalizedString.setlistTitlePlaceholder.localized, text: $title)
                        .accessibilityLabel(LocalizedString.a11ySetlistTitle.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistTitleHint.localized)

                    DatePicker(
                        LocalizedString.setlistPerformanceDate.localized,
                        selection: $performanceDate,
                        displayedComponents: [.date]
                    )
                    .accessibilityLabel(LocalizedString.a11ySetlistPerformanceDate.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistPerformanceDateHint.localized)
                }

                Section(LocalizedString.songNotes.localized) {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                        .accessibilityLabel(LocalizedString.a11ySetlistNotes.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistNotesHint.localized)
                }
            }
            .navigationTitle(LocalizedString.setlistsAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSetlist()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.textTertiary : Color.accentGold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityHint(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? LocalizedString.a11ySetlistItemAddDisabled.localized : LocalizedString.a11ySetlistItemAddEnabled.localized)
                }
            }
            .alert(LocalizedString.alertValidationTitle.localized, isPresented: $showingValidationError) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
            } message: {
                Text(validationErrorMessage)
            }
        }
    }

    private func addSetlist() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            validationErrorMessage = LocalizedString.alertValidationEmptyTitle.localized
            showingValidationError = true
            return
        }

        let setlist = Setlist(
            title: trimmedTitle,
            performanceDate: performanceDate,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
        )

        modelContext.insert(setlist)
        dismiss()
    }
}

struct SetlistFilterView: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var startDate: Date?
    @Binding var endDate: Date?
    @Binding var minSongCount: Int?
    @Binding var maxSongCount: Int?

    let onReset: () -> Void

    @State private var useStartDate = false
    @State private var useEndDate = false
    @State private var localStartDate = Date()
    @State private var localEndDate = Date()
    @State private var minSongCountText = ""
    @State private var maxSongCountText = ""

    var body: some View {
        NavigationStack {
            Form {
                // 날짜 필터
                Section {
                    Toggle(LocalizedString.filterStartDate.localized, isOn: $useStartDate)
                        .onChange(of: useStartDate) { _, newValue in
                            if newValue {
                                startDate = localStartDate
                            } else {
                                startDate = nil
                            }
                        }

                    if useStartDate {
                        DatePicker(
                            LocalizedString.filterStartDate.localized,
                            selection: $localStartDate,
                            displayedComponents: [.date]
                        )
                        .labelsHidden()
                        .onChange(of: localStartDate) { _, newValue in
                            startDate = newValue
                        }
                    }

                    Toggle(LocalizedString.filterEndDate.localized, isOn: $useEndDate)
                        .onChange(of: useEndDate) { _, newValue in
                            if newValue {
                                endDate = localEndDate
                            } else {
                                endDate = nil
                            }
                        }

                    if useEndDate {
                        DatePicker(
                            LocalizedString.filterEndDate.localized,
                            selection: $localEndDate,
                            displayedComponents: [.date]
                        )
                        .labelsHidden()
                        .onChange(of: localEndDate) { _, newValue in
                            endDate = newValue
                        }
                    }
                } header: {
                    Text(LocalizedString.filterPerformanceDate.localized)
                }

                // 곡 수 필터
                Section {
                    HStack {
                        Text(LocalizedString.filterTempoMin.localized)
                        TextField(LocalizedString.filterSongCount.localized, text: $minSongCountText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: minSongCountText) { _, newValue in
                                minSongCount = Int(newValue)
                            }
                    }

                    HStack {
                        Text(LocalizedString.filterTempoMax.localized)
                        TextField(LocalizedString.filterSongCount.localized, text: $maxSongCountText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: maxSongCountText) { _, newValue in
                                maxSongCount = Int(newValue)
                            }
                    }
                } header: {
                    Text(LocalizedString.filterSongCount.localized)
                }
            }
            .navigationTitle(LocalizedString.filterTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .primaryAction) {
                    Button(LocalizedString.actionReset.localized) {
                        onReset()
                        useStartDate = false
                        useEndDate = false
                        minSongCountText = ""
                        maxSongCountText = ""
                    }
                    .foregroundStyle(Color.textSecondary)
                    .disabled(startDate == nil && endDate == nil && minSongCount == nil && maxSongCount == nil)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionApply.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .onAppear {
                if let startDate = startDate {
                    useStartDate = true
                    localStartDate = startDate
                }
                if let endDate = endDate {
                    useEndDate = true
                    localEndDate = endDate
                }
                if let minSongCount = minSongCount {
                    minSongCountText = "\(minSongCount)"
                }
                if let maxSongCount = maxSongCount {
                    maxSongCountText = "\(maxSongCount)"
                }
            }
        }
    }
}

#Preview {
    SetlistListView()
        .modelContainer(for: Setlist.self, inMemory: true)
}
