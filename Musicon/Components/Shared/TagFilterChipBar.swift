//
//  TagFilterChipBar.swift
//  Musicon
//
//  리스트 상단에 상시 노출되는 가로 스크롤 태그 필터 바.
//  [전체] + 각 태그 칩. 단일 선택(칩 탭 → 해당 태그만, "전체" → 해제).
//  selectedTagIds 를 그대로 바인딩하므로 필터 시트와 상태를 공유한다.
//

import SwiftUI

struct TagFilterChipBar: View {
    let tags: [Tag]
    @Binding var selectedTagIds: Set<UUID>

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                allChip

                ForEach(tags) { tag in
                    TagChip(
                        tag: tag,
                        isSelected: selectedTagIds.contains(tag.id),
                        showRemoveButton: false
                    ) {
                        // 단일 선택 토글: 이미 그 태그만 선택돼 있으면 해제, 아니면 그 태그만 선택
                        if selectedTagIds == [tag.id] {
                            selectedTagIds.removeAll()
                        } else {
                            selectedTagIds = [tag.id]
                        }
                    }
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.xs)
        }
        .scrollClipDisabled()
    }

    private var allChip: some View {
        let isSelected = selectedTagIds.isEmpty
        return Button {
            selectedTagIds.removeAll()
        } label: {
            Text(LocalizedString.tagFilterAll.localized)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(isSelected ? Color.white : Color.textSecondary)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.brandAccent : Color.brandAccent.opacity(0.12))
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(LocalizedString.tagFilterAll.localized)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
