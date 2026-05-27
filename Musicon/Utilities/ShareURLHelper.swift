//
//  ShareURLHelper.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-12.
//  Helper utilities for generating and parsing human-readable share URLs
//

import Foundation

/// Helper for creating and parsing human-readable share URLs
struct ShareURLHelper {

    // MARK: - Constants

    private static let shortIDLength = 6
    private static let maxURLLength = 200  // Reasonable URL length limit

    /// 콘티곰 App Store URL — 앱이 없는 수신자를 App Store로 안내할 때 사용
    static let appStoreURL = "https://apps.apple.com/app/id6754223184"

    // MARK: - Short ID Generation

    /// Generate a random 6-character alphanumeric ID for uniqueness
    /// - Returns: 6-character string (e.g., "a1b2c3")
    static func generateShortID() -> String {
        let characters = "abcdefghijklmnopqrstuvwxyz0123456789"
        return String((0..<shortIDLength).compactMap { _ in characters.randomElement() })
    }

    // MARK: - URL-Safe String Conversion

    /// Convert a string to URL-safe format
    /// - Removes or replaces special characters
    /// - Handles Korean and other Unicode characters
    /// - Limits length to prevent overly long URLs
    /// - Parameter skipEncoding: If true, returns raw string without percent encoding (for custom URL schemes)
    static func makeURLSafe(_ string: String, maxLength: Int = 50, skipEncoding: Bool = false) -> String {
        // Remove leading/trailing whitespace
        var cleaned = string.trimmingCharacters(in: .whitespacesAndNewlines)

        // Replace spaces with hyphens
        cleaned = cleaned.replacingOccurrences(of: " ", with: "-")

        // Remove multiple consecutive hyphens
        while cleaned.contains("--") {
            cleaned = cleaned.replacingOccurrences(of: "--", with: "-")
        }

        // Remove special characters that could cause issues in URLs
        let allowedCharacters = CharacterSet.alphanumerics
            .union(CharacterSet(charactersIn: "-_"))
            .union(CharacterSet(charactersIn: "가-힣")) // Korean characters

        cleaned = cleaned.unicodeScalars
            .filter { allowedCharacters.contains($0) }
            .map { String($0) }
            .joined()

        // Limit length
        if cleaned.count > maxLength {
            cleaned = String(cleaned.prefix(maxLength))
        }

        // Remove trailing hyphens
        cleaned = cleaned.trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        // Skip URL encoding for custom URL schemes (iOS handles Korean natively)
        if skipEncoding {
            return cleaned
        }

        // URL encode for web URLs (https://)
        return cleaned.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? cleaned
    }

    // MARK: - Song Share URL Generation

    /// Generate a human-readable share URL for a song
    /// Format: musicon://share/{url-safe-title}-{shortID}
    /// Example: musicon://share/벚꽃엔딩-a1b2c3
    static func generateSongShareURL(title: String) -> (url: String, slug: String) {
        let shortID = generateShortID()
        let urlSafeTitle = makeURLSafe(title, skipEncoding: true)  // Skip encoding for custom URL scheme
        let slug = "\(urlSafeTitle)-\(shortID)"
        let url = "musicon://share/\(slug)"

        return (url: url, slug: slug)
    }

    // MARK: - Setlist Share URL Generation

    /// Generate a human-readable share URL for a setlist
    /// Format: musicon://share/{setlist-title}/{song1}-{song2}-{song3}-{shortID}
    /// Example: musicon://share/크리스마스공연/벚꽃엔딩-좋은날-봄날-a1b2c3
    static func generateSetlistShareURL(setlistTitle: String, songTitles: [String]) -> (url: String, slug: String) {
        let shortID = generateShortID()
        let urlSafeSetlistTitle = makeURLSafe(setlistTitle, skipEncoding: true)  // Skip encoding for custom URL scheme

        // Build song titles path component
        // Limit individual song title length to prevent overly long URLs
        let urlSafeSongTitles = songTitles.map { makeURLSafe($0, maxLength: 20, skipEncoding: true) }  // Skip encoding

        // Join song titles with hyphens
        var songsPath = urlSafeSongTitles.joined(separator: "-")

        // If the combined path is too long, truncate and add "더보기"
        let setlistPart = "\(urlSafeSetlistTitle)/"
        let idPart = "-\(shortID)"
        let availableLength = maxURLLength - "musicon://share/".count - setlistPart.count - idPart.count

        if songsPath.count > availableLength {
            let truncatedLength = max(20, availableLength - 10) // Keep at least 20 chars
            songsPath = String(songsPath.prefix(truncatedLength))
            // Remove partial last song title (everything after last hyphen)
            if let lastHyphenIndex = songsPath.lastIndex(of: "-") {
                songsPath = String(songsPath[..<lastHyphenIndex])
            }
            songsPath += "-더보기"  // Now using raw Korean text instead of percent-encoded
        }

        let slug = "\(urlSafeSetlistTitle)/\(songsPath)-\(shortID)"
        let url = "musicon://share/\(slug)"

        return (url: url, slug: slug)
    }

    // MARK: - URL Parsing

    /// Parse a share URL and extract the slug
    /// Supports both custom URL scheme (musicon://) and universal links (https://)
    /// Supports both new format (title-based) and legacy format (UUID)
    /// - Parameter url: The share URL to parse
    /// - Returns: Tuple with slug and whether it's a legacy format
    static func parseShareURL(_ url: URL) -> (slug: String?, isLegacy: Bool) {
        // Handle Custom URL Scheme (musicon://share/...)
        if url.scheme == "musicon" {
            // Host should be "share"
            guard url.host == "share" else {
                return (slug: nil, isLegacy: false)
            }

            // Get path components (excluding leading "/")
            let pathComponents = url.pathComponents.filter { $0 != "/" }
            guard !pathComponents.isEmpty else {
                return (slug: nil, isLegacy: false)
            }

            // Join with "/" to form slug
            let slug = pathComponents.joined(separator: "/")
            let isLegacy = isUUID(slug)

            return (slug: slug, isLegacy: isLegacy)
        }

        // Handle Universal Link or other schemes (https://example.com/share/...)
        // Extract path components after "share/"
        let pathComponents = url.pathComponents

        // Find "share" component index
        guard let shareIndex = pathComponents.firstIndex(of: "share"),
              shareIndex + 1 < pathComponents.count else {
            return (slug: nil, isLegacy: false)
        }

        // Get everything after "share/"
        let slugComponents = Array(pathComponents[(shareIndex + 1)...])
        let slug = slugComponents.joined(separator: "/")

        // Check if it's a legacy UUID format
        let isLegacy = isUUID(slug)

        return (slug: slug, isLegacy: isLegacy)
    }

    /// Check if a string is a valid UUID
    private static func isUUID(_ string: String) -> Bool {
        return UUID(uuidString: string) != nil
    }

    // MARK: - Slug Validation

    /// Validate that a slug is in the expected format
    /// - Parameter slug: The slug to validate
    /// - Returns: True if valid, false otherwise
    static func isValidSlug(_ slug: String) -> Bool {
        // Legacy UUID format
        if isUUID(slug) {
            return true
        }

        // New format: should contain at least one hyphen and end with short ID
        let components = slug.split(separator: "-")
        guard let lastComponent = components.last,
              lastComponent.count == shortIDLength else {
            return false
        }

        // Check that last component is alphanumeric
        let shortIDCharacterSet = CharacterSet.alphanumerics
        return lastComponent.unicodeScalars.allSatisfy { shortIDCharacterSet.contains($0) }
    }

    // MARK: - URL Decoding

    /// Decode URL-encoded string back to readable format
    /// Useful for displaying share URL in UI
    static func decodeURLString(_ urlString: String) -> String {
        return urlString.removingPercentEncoding ?? urlString
    }

    // MARK: - Song Bundle Share URL Generation

    /// Generate a human-readable share URL for multiple songs (bundle)
    /// Format: musicon://share/bundle/{song1}-{song2}-{song3}-{shortID}
    /// Example: musicon://share/bundle/벚꽃엔딩-좋은날-봄날-a1b2c3
    static func generateSongBundleShareURL(songTitles: [String]) -> (url: String, slug: String) {
        let shortID = generateShortID()

        // Build song titles path component
        // Limit individual song title length to prevent overly long URLs
        let urlSafeSongTitles = songTitles.map { makeURLSafe($0, maxLength: 15, skipEncoding: true) }

        // Join song titles with hyphens
        var songsPath = urlSafeSongTitles.joined(separator: "-")

        // Calculate available length
        let prefixPart = "bundle/"
        let idPart = "-\(shortID)"
        let availableLength = maxURLLength - "musicon://share/".count - prefixPart.count - idPart.count

        if songsPath.count > availableLength {
            let truncatedLength = max(20, availableLength - 10)
            songsPath = String(songsPath.prefix(truncatedLength))
            // Remove partial last song title
            if let lastHyphenIndex = songsPath.lastIndex(of: "-") {
                songsPath = String(songsPath[..<lastHyphenIndex])
            }
            songsPath += "-외\(songTitles.count)곡"
        }

        let slug = "bundle/\(songsPath)-\(shortID)"
        let url = "musicon://share/\(slug)"

        return (url: url, slug: slug)
    }

    /// Check if a slug is a bundle share
    static func isBundleSlug(_ slug: String) -> Bool {
        return slug.hasPrefix("bundle/")
    }

    // MARK: - Setlist Bundle Share URL Generation

    /// 여러 콘티(번들) 공유 URL
    /// Format: musicon://share/setbundle/{setlist1}-{setlist2}-{shortID}
    static func generateSetlistBundleShareURL(setlistTitles: [String]) -> (url: String, slug: String) {
        let shortID = generateShortID()
        let urlSafeTitles = setlistTitles.map { makeURLSafe($0, maxLength: 15, skipEncoding: true) }
        var path = urlSafeTitles.joined(separator: "-")

        let prefixPart = "setbundle/"
        let idPart = "-\(shortID)"
        let availableLength = maxURLLength - "musicon://share/".count - prefixPart.count - idPart.count
        if path.count > availableLength {
            let truncated = max(20, availableLength - 10)
            path = String(path.prefix(truncated))
            if let lastHyphen = path.lastIndex(of: "-") { path = String(path[..<lastHyphen]) }
            path += "-외\(setlistTitles.count)개"
        }

        let slug = "setbundle/\(path)-\(shortID)"
        return (url: "musicon://share/\(slug)", slug: slug)
    }

    /// 콘티 번들 슬러그인지 확인
    static func isSetlistBundleSlug(_ slug: String) -> Bool {
        return slug.hasPrefix("setbundle/")
    }

    /// Extract the actual slug from a bundle slug (removes "bundle/" prefix)
    static func extractBundleSlug(_ slug: String) -> String {
        if slug.hasPrefix("bundle/") {
            return String(slug.dropFirst("bundle/".count))
        }
        return slug
    }

    // MARK: - Debug Helpers

    /// Extract readable title from slug for debugging/display
    /// - Parameter slug: The slug to extract from
    /// - Returns: Human-readable title (without short ID)
    static func extractTitleFromSlug(_ slug: String) -> String? {
        // Handle legacy UUID format
        if isUUID(slug) {
            return nil
        }

        // Remove short ID suffix
        let components = slug.split(separator: "-")
        guard components.count >= 2 else {
            return nil
        }

        // Join all components except the last one (short ID)
        let titleComponents = components.dropLast()
        let urlEncodedTitle = titleComponents.joined(separator: "-")

        // Decode URL encoding
        return decodeURLString(urlEncodedTitle)
    }
}
