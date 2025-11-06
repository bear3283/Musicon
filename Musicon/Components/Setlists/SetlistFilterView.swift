//
//  SetlistFilterView.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Filter view for setlist list with date and song count filters
//

import SwiftUI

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
