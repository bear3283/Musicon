//
//  Folder.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-25.
//  Folder model for organizing songs and setlists (Phase 2)
//

import Foundation
import SwiftData

@Model
final class Folder {
    // MARK: - Properties

    var id: UUID = UUID()
    var name: String = ""
    var iconName: String = "folder.fill"
    var colorHex: String = "#D9A521"
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var sortOrder: Int = 0

    // MARK: - Relationships

    /// Parent folder (for nested folders, max 2 levels)
    @Relationship(deleteRule: .nullify)
    var parent: Folder?

    /// Child folders
    @Relationship(deleteRule: .cascade, inverse: \Folder.parent)
    var children: [Folder]?

    /// Songs in this folder
    @Relationship(inverse: \Song.folder)
    var songs: [Song]?

    /// Setlists in this folder
    @Relationship(inverse: \Setlist.folder)
    var setlists: [Setlist]?

    // MARK: - Computed Properties

    /// Depth level (0 = root, 1 = first level, 2 = second level)
    var depth: Int {
        var level = 0
        var current = parent
        while current != nil && level < 3 {
            level += 1
            current = current?.parent
        }
        return level
    }

    /// Check if folder can have children (max 2 levels)
    var canHaveChildren: Bool {
        depth < 2
    }

    /// Total count of songs in this folder
    var songCount: Int {
        songs?.count ?? 0
    }

    /// Total count of setlists in this folder
    var setlistCount: Int {
        setlists?.count ?? 0
    }

    /// Total items count (songs + setlists)
    var totalItemCount: Int {
        songCount + setlistCount
    }

    /// Breadcrumb path (e.g., "Root > Subfolder")
    var breadcrumbPath: String {
        var path: [String] = [name]
        var current = parent
        while let folder = current {
            path.insert(folder.name, at: 0)
            current = folder.parent
        }
        return path.joined(separator: " > ")
    }

    // MARK: - Initialization

    init(
        name: String,
        iconName: String = "folder.fill",
        colorHex: String = "#D9A521",
        parent: Folder? = nil
    ) {
        self.name = name
        self.iconName = iconName
        self.colorHex = colorHex
        self.parent = parent
    }

    // MARK: - Predefined Icons

    static let predefinedIcons: [String] = [
        "folder.fill",
        "music.note",
        "music.note.list",
        "guitars.fill",
        "pianokeys.inverse",
        "mic.fill",
        "star.fill",
        "heart.fill",
        "bookmark.fill",
        "tag.fill",
        "flag.fill",
        "bolt.fill"
    ]

    // MARK: - Predefined Colors

    static let predefinedColors: [String] = [
        "#D9A521", // Gold (default)
        "#FF6B6B", // Red
        "#4ECDC4", // Teal
        "#45B7D1", // Blue
        "#96CEB4", // Green
        "#FFEAA7", // Yellow
        "#DDA0DD", // Plum
        "#F39C12", // Orange
        "#9B59B6", // Purple
        "#1ABC9C", // Turquoise
        "#E74C3C", // Crimson
        "#3498DB"  // Sky Blue
    ]

    // MARK: - Validation

    /// Validate folder name
    static func validateName(_ name: String) -> ValidationError? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return .emptyFolderName
        }
        if trimmed.count > 30 {
            return .folderNameTooLong
        }
        return nil
    }

    /// Check if moving to target folder would create circular reference
    func wouldCreateCircularReference(movingTo target: Folder?) -> Bool {
        guard let target = target else { return false }

        // Check if target is self
        if target.id == self.id { return true }

        // Check if target is a descendant of self
        var current: Folder? = target
        while let folder = current {
            if folder.id == self.id { return true }
            current = folder.parent
        }

        return false
    }

    /// Check if can add as child (depth check)
    func canAddChild() -> Bool {
        return depth < 2
    }
}
