//
//  FolderChip.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Reusable folder chip component for displaying folders (Phase 2)
//

import SwiftUI

struct FolderChip: View {
    let folder: Folder
    var isSelected: Bool = false
    var showRemoveButton: Bool = false
    var onRemove: (() -> Void)?
    var onTap: (() -> Void)?

    var body: some View {
        let content = HStack(spacing: 4) {
            Image(systemName: folder.iconName)
                .font(.caption)
                .foregroundStyle(Color(hex: folder.colorHex) ?? Color.accentGold)

            Text(folder.name)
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
                .fill((Color(hex: folder.colorHex) ?? Color.accentGold).opacity(isSelected ? 0.3 : 0.15))
        )
        .overlay(
            Capsule()
                .strokeBorder(
                    isSelected ? (Color(hex: folder.colorHex) ?? Color.accentGold) : Color.clear,
                    lineWidth: 1.5
                )
        )
        .accessibilityLabel("\(folder.name) 폴더")
        .accessibilityHint(onTap != nil ? "탭하여 선택 변경" : (onRemove != nil ? "탭하여 폴더 제거" : ""))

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

// MARK: - Simple Folder Chip (for display only)

struct SimpleFolderChip: View {
    let name: String
    let iconName: String
    let colorHex: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .font(.caption2)
                .foregroundStyle(Color(hex: colorHex) ?? Color.accentGold)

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

// MARK: - Folder Row for List

struct FolderRow: View {
    let folder: Folder
    var isSelected: Bool = false
    var showCount: Bool = true
    var indentLevel: Int = 0

    var body: some View {
        HStack(spacing: Spacing.md) {
            // Indentation for nested folders
            if indentLevel > 0 {
                ForEach(0..<indentLevel, id: \.self) { _ in
                    Rectangle()
                        .fill(Color.clear)
                        .frame(width: 20)
                }
            }

            Image(systemName: folder.iconName)
                .font(.title3)
                .foregroundStyle(Color(hex: folder.colorHex) ?? Color.accentGold)
                .frame(width: 24)

            Text(folder.name)
                .font(.bodyLarge)
                .foregroundStyle(Color.textPrimary)

            Spacer()

            if showCount {
                Text("\(folder.totalItemCount)")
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

#Preview("FolderChip") {
    VStack(spacing: 16) {
        // Basic
        FolderChip(
            folder: Folder(name: "주일예배", iconName: "music.note", colorHex: "#FF6B6B"),
            isSelected: false
        )

        // Selected
        FolderChip(
            folder: Folder(name: "수요예배", iconName: "guitars.fill", colorHex: "#4ECDC4"),
            isSelected: true
        )

        // With remove button
        FolderChip(
            folder: Folder(name: "특별집회", iconName: "star.fill", colorHex: "#45B7D1"),
            showRemoveButton: true,
            onRemove: {}
        )

        // Simple
        SimpleFolderChip(name: "CCM", iconName: "folder.fill", colorHex: "#96CEB4")

        // Row
        FolderRow(
            folder: Folder(name: "Gospel", iconName: "mic.fill", colorHex: "#F39C12"),
            isSelected: true
        )
    }
    .padding()
}
