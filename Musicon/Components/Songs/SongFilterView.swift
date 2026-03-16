//
//  SongFilterView.swift
//  Musicon
//
//  Extracted from SongListView.swift
//  Filter sheet for song list
//

import SwiftUI
import SwiftData

struct SongFilterView: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedKeys: Set<String>
    @Binding var minTempo: Int?
    @Binding var maxTempo: Int?
    @Binding var selectedTimeSignatures: Set<String>

    // 태그 필터 (Phase 1)
    @Binding var selectedTagIds: Set<UUID>
    @Binding var tagFilterMode: TagFilterMode
    @Query(sort: [SortDescriptor(\Tag.usageCount, order: .reverse), SortDescriptor(\Tag.name)])
    private var allTags: [Tag]

    let availableKeys: [String]
    let availableTimeSignatures: [String]
    let onReset: () -> Void

    @State private var minTempoText = ""
    @State private var maxTempoText = ""

    var body: some View {
        NavigationStack {
            Form {
                // 코드 필터
                if !availableKeys.isEmpty {
                    Section {
                        ForEach(availableKeys, id: \.self) { key in
                            Toggle(isOn: Binding(
                                get: { selectedKeys.contains(key) },
                                set: { isSelected in
                                    if isSelected {
                                        selectedKeys.insert(key)
                                    } else {
                                        selectedKeys.remove(key)
                                    }
                                }
                            )) {
                                HStack {
                                    Text(key)
                                        .font(.body)
                                    Spacer()
                                    Text(key)
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.codeBlue.opacity(0.2))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    } header: {
                        Text(LocalizedString.musicKey.localized)
                    }
                }

                // 템포 필터
                Section {
                    HStack {
                        Text(LocalizedString.filterTempoMin.localized)
                        TextField("BPM", text: $minTempoText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: minTempoText) { _, newValue in
                                minTempo = Int(newValue)
                            }
                    }

                    HStack {
                        Text(LocalizedString.filterTempoMax.localized)
                        TextField("BPM", text: $maxTempoText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .onChange(of: maxTempoText) { _, newValue in
                                maxTempo = Int(newValue)
                            }
                    }
                } header: {
                    Text(LocalizedString.filterTempo.localized)
                }

                // 박자 필터
                if !availableTimeSignatures.isEmpty {
                    Section {
                        ForEach(availableTimeSignatures, id: \.self) { signature in
                            Toggle(isOn: Binding(
                                get: { selectedTimeSignatures.contains(signature) },
                                set: { isSelected in
                                    if isSelected {
                                        selectedTimeSignatures.insert(signature)
                                    } else {
                                        selectedTimeSignatures.remove(signature)
                                    }
                                }
                            )) {
                                HStack {
                                    Text(signature)
                                        .font(.body)
                                    Spacer()
                                    Text(signature)
                                        .font(.caption)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.signatureOrange.opacity(0.2))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                    } header: {
                        Text(LocalizedString.musicTimeSignature.localized)
                    }
                }

                // 태그 필터 섹션 (Phase 1)
                if !allTags.isEmpty {
                    Section {
                        // 필터 모드
                        Picker(LocalizedString.tagFilterMode.localized, selection: $tagFilterMode) {
                            ForEach(TagFilterMode.allCases, id: \.self) { mode in
                                Text(mode.displayName).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        // 태그 목록
                        ForEach(allTags) { tag in
                            Toggle(isOn: Binding(
                                get: { selectedTagIds.contains(tag.id) },
                                set: { isSelected in
                                    if isSelected {
                                        selectedTagIds.insert(tag.id)
                                    } else {
                                        selectedTagIds.remove(tag.id)
                                    }
                                }
                            )) {
                                HStack {
                                    Circle()
                                        .fill(Color(hex: tag.colorHex) ?? Color.accentGold)
                                        .frame(width: 12, height: 12)
                                    Text(tag.name)
                                        .font(.body)
                                    Spacer()
                                    Text("\(tag.totalUsageCount)")
                                        .font(.caption)
                                        .foregroundStyle(Color.textSecondary)
                                }
                            }
                        }
                    } header: {
                        Text(LocalizedString.tagSelectTags.localized)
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
                        minTempoText = ""
                        maxTempoText = ""
                    }
                    .foregroundStyle(Color.textSecondary)
                    .disabled(selectedKeys.isEmpty && minTempo == nil && maxTempo == nil && selectedTimeSignatures.isEmpty && selectedTagIds.isEmpty)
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
                if let minTempo = minTempo {
                    minTempoText = "\(minTempo)"
                }
                if let maxTempo = maxTempo {
                    maxTempoText = "\(maxTempo)"
                }
            }
        }
    }
}
