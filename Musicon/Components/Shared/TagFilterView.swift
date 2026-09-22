//
//  TagFilterView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Filter view for filtering by tags with AND/OR logic
//

import SwiftUI
import SwiftData

enum TagFilterMode: String, CaseIterable {
    case any = "any"  // OR - 하나라도 포함
    case all = "all"  // AND - 모든 태그 포함

    var displayName: String {
        switch self {
        case .any: return LocalizedString.tagFilterModeAny.localized
        case .all: return LocalizedString.tagFilterModeAll.localized
        }
    }
}

struct TagFilterView: View {
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [SortDescriptor(\Tag.name)])  // 가나다 순
    private var allTags: [Tag]

    @Binding var selectedTagIds: Set<UUID>
    @Binding var filterMode: TagFilterMode

    var body: some View {
        NavigationStack {
            Form {
                // Filter Mode
                Section {
                    Picker(LocalizedString.tagFilterMode.localized, selection: $filterMode) {
                        ForEach(TagFilterMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text(filterMode == .any
                         ? LocalizedString.tagFilterAnyDesc.localized
                         : LocalizedString.tagFilterAllDesc.localized)
                }

                // Tags Selection
                Section(LocalizedString.tagSelectTags.localized) {
                    if allTags.isEmpty {
                        Text(LocalizedString.tagEmpty.localized)
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding()
                    } else {
                        ForEach(allTags) { tag in
                            tagFilterRow(tag)
                        }
                    }
                }
            }
            .navigationTitle(LocalizedString.tagFilterTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionReset.localized) {
                        selectedTagIds.removeAll()
                    }
                    .disabled(selectedTagIds.isEmpty)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionApply.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.accentGold)
                }
            }
        }
    }

    // MARK: - Tag Row

    private func tagFilterRow(_ tag: Tag) -> some View {
        let isSelected = selectedTagIds.contains(tag.id)

        return Button {
            if isSelected {
                selectedTagIds.remove(tag.id)
            } else {
                selectedTagIds.insert(tag.id)
            }
        } label: {
            HStack(spacing: Spacing.md) {
                Circle()
                    .fill(Color(hex: tag.colorHex))
                    .frame(width: 12, height: 12)

                Text(tag.name)
                    .font(.bodyLarge)
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                Text("\(tag.totalUsageCount)")
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentGold : Color.textTertiary)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tag Filter Helper

struct TagFilterHelper {
    /// Filter songs by selected tags
    static func filterSongs(_ songs: [Song], byTagIds tagIds: Set<UUID>, mode: TagFilterMode) -> [Song] {
        guard !tagIds.isEmpty else { return songs }

        return songs.filter { song in
            let songTagIds = Set((song.tags ?? []).map { $0.id })

            switch mode {
            case .any:
                // OR: 하나라도 포함
                return !tagIds.isDisjoint(with: songTagIds)
            case .all:
                // AND: 모든 태그 포함
                return tagIds.isSubset(of: songTagIds)
            }
        }
    }

    /// Filter setlists by selected tags
    static func filterSetlists(_ setlists: [Setlist], byTagIds tagIds: Set<UUID>, mode: TagFilterMode) -> [Setlist] {
        guard !tagIds.isEmpty else { return setlists }

        return setlists.filter { setlist in
            let setlistTagIds = Set((setlist.tags ?? []).map { $0.id })

            switch mode {
            case .any:
                return !tagIds.isDisjoint(with: setlistTagIds)
            case .all:
                return tagIds.isSubset(of: setlistTagIds)
            }
        }
    }
}

#Preview {
    TagFilterView(
        selectedTagIds: .constant([]),
        filterMode: .constant(.any)
    )
    .modelContainer(for: Tag.self, inMemory: true)
}
