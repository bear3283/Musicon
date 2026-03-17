//
//  TagSelectionSheet.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Sheet for selecting tags to assign to a song or setlist
//

import SwiftUI
import SwiftData

struct TagSelectionSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: [SortDescriptor(\Tag.usageCount, order: .reverse), SortDescriptor(\Tag.name)])
    private var allTags: [Tag]

    @Binding var selectedTags: [Tag]

    @State private var searchText = ""
    @State private var showingAddTag = false

    private var filteredTags: [Tag] {
        if searchText.isEmpty {
            return allTags
        }
        return allTags.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    private var frequentTags: [Tag] {
        allTags.filter { $0.usageCount > 0 }.prefix(5).map { $0 }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Selected Tags
                if !selectedTags.isEmpty {
                    selectedTagsSection
                }

                // Search
                searchBar

                // Tags List
                tagsList
            }
            .navigationTitle(LocalizedString.tagSelectTags.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.accentGold)
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddTag = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddTag) {
                AddTagView()
            }
        }
    }

    // MARK: - Selected Tags Section

    private var selectedTagsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(selectedTags) { tag in
                    TagChip(
                        tag: tag,
                        onRemove: { removeTag(tag) },
                        isSelected: true
                    )
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
        }
        .background(Color.backgroundSecondary)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.textTertiary)

            TextField(LocalizedString.tagSearchPlaceholder.localized, text: $searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.textTertiary)
                }
            }
        }
        .padding(Spacing.md)
        .background(Color.backgroundSecondary)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.sm)
    }

    // MARK: - Tags List

    private var tagsList: some View {
        List {
            if allTags.isEmpty {
                emptyState
            } else {
                // Frequently Used
                if !frequentTags.isEmpty && searchText.isEmpty {
                    Section(LocalizedString.tagFrequentlyUsed.localized) {
                        ForEach(frequentTags) { tag in
                            tagRow(tag)
                        }
                    }
                }

                // All Tags
                Section(searchText.isEmpty ? LocalizedString.tagAllTags.localized : LocalizedString.tagSearchResults.localized) {
                    if filteredTags.isEmpty {
                        Text(LocalizedString.tagSearchNoResultsText.localized)
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding()
                    } else {
                        ForEach(filteredTags) { tag in
                            tagRow(tag)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func tagRow(_ tag: Tag) -> some View {
        let isSelected = selectedTags.contains(where: { $0.id == tag.id })

        return Button {
            toggleTag(tag)
        } label: {
            TagRow(tag: tag, isSelected: isSelected)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        Section {
            VStack(spacing: Spacing.lg) {
                Image(systemName: "tag")
                    .font(.system(size: 40))
                    .foregroundStyle(Color.textTertiary)

                Text(LocalizedString.tagEmpty.localized)
                    .font(.titleSmall)
                    .foregroundStyle(Color.textPrimary)

                Button {
                    showingAddTag = true
                } label: {
                    Label(LocalizedString.tagAdd.localized, systemImage: "plus")
                }
                .buttonStyle(GoldButtonStyle())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.xl)
        }
        .listRowBackground(Color.clear)
    }

    // MARK: - Actions

    private func toggleTag(_ tag: Tag) {
        if let index = selectedTags.firstIndex(where: { $0.id == tag.id }) {
            selectedTags.remove(at: index)
        } else {
            selectedTags.append(tag)
        }
    }

    private func removeTag(_ tag: Tag) {
        selectedTags.removeAll(where: { $0.id == tag.id })
    }
}

#Preview {
    TagSelectionSheet(selectedTags: .constant([]))
        .modelContainer(for: [Tag.self], inMemory: true)
}
