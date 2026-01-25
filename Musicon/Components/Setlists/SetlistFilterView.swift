//
//  SetlistFilterView.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Filter view for setlist list with date and song count filters
//

import SwiftUI
import SwiftData

struct SetlistFilterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.usageCount, order: .reverse) private var allTags: [Tag]

    @Binding var startDate: Date?
    @Binding var endDate: Date?
    @Binding var minSongCount: Int?
    @Binding var maxSongCount: Int?

    // 태그 필터 (Phase 1)
    @Binding var selectedTagIds: Set<UUID>
    @Binding var tagFilterMode: TagFilterMode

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

                // 태그 필터 섹션 (Phase 1)
                if !allTags.isEmpty {
                    Section {
                        // 필터 모드 선택
                        Picker(LocalizedString.tagFilterMode.localized, selection: $tagFilterMode) {
                            Text(LocalizedString.tagFilterModeAny.localized).tag(TagFilterMode.any)
                            Text(LocalizedString.tagFilterModeAll.localized).tag(TagFilterMode.all)
                        }
                        .pickerStyle(.segmented)

                        // 태그 목록
                        FlowLayout(spacing: 8) {
                            ForEach(allTags) { tag in
                                TagChip(
                                    tag: tag,
                                    isSelected: selectedTagIds.contains(tag.id),
                                    showRemoveButton: false
                                ) {
                                    if selectedTagIds.contains(tag.id) {
                                        selectedTagIds.remove(tag.id)
                                    } else {
                                        selectedTagIds.insert(tag.id)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, Spacing.sm)
                    } header: {
                        HStack {
                            Text(LocalizedString.tagSelectTags.localized)
                            Spacer()
                            if !selectedTagIds.isEmpty {
                                Text("\(selectedTagIds.count)")
                                    .font(.caption)
                                    .foregroundStyle(Color.accentGold)
                            }
                        }
                    }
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
                        selectedTagIds = []
                        tagFilterMode = .any
                    }
                    .foregroundStyle(Color.textSecondary)
                    .disabled(startDate == nil && endDate == nil && minSongCount == nil && maxSongCount == nil && selectedTagIds.isEmpty)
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
