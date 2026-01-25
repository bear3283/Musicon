//
//  TagChip.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Reusable tag chip component for displaying tags
//

import SwiftUI

struct TagChip: View {
    let tag: Tag
    var onRemove: (() -> Void)?
    var onTap: (() -> Void)?
    var isSelected: Bool = false
    var showRemoveButton: Bool = true

    init(tag: Tag, onRemove: (() -> Void)? = nil, isSelected: Bool = false, showRemoveButton: Bool = true, onTap: (() -> Void)? = nil) {
        self.tag = tag
        self.onRemove = onRemove
        self.isSelected = isSelected
        self.showRemoveButton = showRemoveButton
        self.onTap = onTap
    }

    var body: some View {
        let content = HStack(spacing: 4) {
            Circle()
                .fill(Color(hex: tag.colorHex) ?? Color.accentGold)
                .frame(width: 8, height: 8)

            Text(tag.name)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)

            if showRemoveButton, let onRemove = onRemove {
                Button {
                    onRemove()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill((Color(hex: tag.colorHex) ?? Color.accentGold).opacity(isSelected ? 0.3 : 0.15))
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    isSelected ? (Color(hex: tag.colorHex) ?? Color.accentGold) : Color.clear,
                    lineWidth: 1.5
                )
        )
        .accessibilityLabel("\(tag.name) 태그")
        .accessibilityHint(onTap != nil ? "탭하여 선택 변경" : (onRemove != nil ? "탭하여 태그 제거" : ""))

        if let onTap = onTap {
            Button(action: onTap) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}

// MARK: - Simple Tag Chip (for display only)

struct SimpleTagChip: View {
    let name: String
    let colorHex: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color(hex: colorHex) ?? Color.accentGold)
                .frame(width: 6, height: 6)

            Text(name)
                .font(.caption2)
                .fontWeight(.medium)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill((Color(hex: colorHex) ?? Color.accentGold).opacity(0.15))
        )
    }
}

// MARK: - Tag Row for List

struct TagRow: View {
    let tag: Tag
    var isSelected: Bool = false
    var showCount: Bool = true

    var body: some View {
        HStack(spacing: Spacing.md) {
            Circle()
                .fill(Color(hex: tag.colorHex) ?? Color.accentGold)
                .frame(width: 12, height: 12)

            Text(tag.name)
                .font(.bodyLarge)
                .foregroundStyle(Color.textPrimary)

            Spacer()

            if showCount {
                Text("\(tag.totalUsageCount)")
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
            }

            if isSelected {
                Image(systemName: "checkmark")
                    .font(.bodyMedium)
                    .foregroundStyle(Color.accentGold)
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

#Preview("TagChip") {
    VStack(spacing: 16) {
        // Basic
        TagChip(
            tag: {
                let t = Tag(name: "Gospel", colorHex: "#FF6B6B")
                return t
            }(),
            showRemoveButton: false
        )

        // With remove button
        TagChip(
            tag: Tag(name: "Worship", colorHex: "#4ECDC4"),
            onRemove: {}
        )

        // Selected
        TagChip(
            tag: Tag(name: "CCM", colorHex: "#45B7D1"),
            isSelected: true,
            showRemoveButton: false
        )

        // Simple
        SimpleTagChip(name: "Hymn", colorHex: "#96CEB4")
    }
    .padding()
}
