//
//  AppReviewManager.swift
//  Musicon
//
//  Created on 2025-11-01
//  App Store review request manager with usage-based triggers
//

import StoreKit
import SwiftUI

/// Manages App Store review requests based on user engagement
@MainActor
final class AppReviewManager {

    // MARK: - Singleton

    static let shared = AppReviewManager()

    private init() {}

    // MARK: - UserDefaults Keys

    private enum Keys {
        static let pdfExportCount = "app_review_pdf_export_count"
        static let setlistCreationCount = "app_review_setlist_creation_count"
        static let hasRequestedReview = "app_review_has_requested"
        static let lastReviewRequestDate = "app_review_last_request_date"
    }

    // MARK: - Thresholds

    private let pdfExportThreshold = 5
    private let setlistCreationThreshold = 5

    // MARK: - Public Methods

    /// Call this when user exports a PDF
    func didExportPDF() {
        incrementCount(for: Keys.pdfExportCount)
        checkAndRequestReview()
    }

    /// Call this when user creates a new setlist
    func didCreateSetlist() {
        incrementCount(for: Keys.setlistCreationCount)
        checkAndRequestReview()
    }

    /// Manually request review (for testing or manual triggers)
    func requestReview() {
        print("✅ Requesting App Store review")

        if #available(iOS 18.0, *) {
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                AppStore.requestReview(in: windowScene)
            }
        } else {
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                SKStoreReviewController.requestReview(in: windowScene)
            }
        }

        markReviewAsRequested()
    }

    // MARK: - Private Methods

    private func incrementCount(for key: String) {
        let currentCount = UserDefaults.standard.integer(forKey: key)
        let newCount = currentCount + 1
        UserDefaults.standard.set(newCount, forKey: key)

        print("📊 \(key): \(newCount)")
    }

    private func checkAndRequestReview() {
        // Check if already requested
        guard !hasRequestedReview() else {
            print("ℹ️ Review already requested, skipping")
            return
        }

        // Get current counts
        let pdfCount = UserDefaults.standard.integer(forKey: Keys.pdfExportCount)
        let setlistCount = UserDefaults.standard.integer(forKey: Keys.setlistCreationCount)

        // Check if either threshold is met
        let shouldRequest = pdfCount >= pdfExportThreshold || setlistCount >= setlistCreationThreshold

        if shouldRequest {
            print("🎯 Review threshold met! PDF: \(pdfCount), Setlist: \(setlistCount)")
            requestReview()
        } else {
            print("📈 Progress - PDF: \(pdfCount)/\(pdfExportThreshold), Setlist: \(setlistCount)/\(setlistCreationThreshold)")
        }
    }

    private func hasRequestedReview() -> Bool {
        return UserDefaults.standard.bool(forKey: Keys.hasRequestedReview)
    }

    private func markReviewAsRequested() {
        UserDefaults.standard.set(true, forKey: Keys.hasRequestedReview)
        UserDefaults.standard.set(Date(), forKey: Keys.lastReviewRequestDate)
        print("✅ Marked review as requested")
    }

    // MARK: - Debug Methods

    #if DEBUG
    /// Reset all counters (for testing only)
    func resetForTesting() {
        UserDefaults.standard.removeObject(forKey: Keys.pdfExportCount)
        UserDefaults.standard.removeObject(forKey: Keys.setlistCreationCount)
        UserDefaults.standard.removeObject(forKey: Keys.hasRequestedReview)
        UserDefaults.standard.removeObject(forKey: Keys.lastReviewRequestDate)
        print("🔄 Reset all review tracking data")
    }

    /// Get current status (for testing only)
    func getCurrentStatus() -> String {
        let pdfCount = UserDefaults.standard.integer(forKey: Keys.pdfExportCount)
        let setlistCount = UserDefaults.standard.integer(forKey: Keys.setlistCreationCount)
        let hasRequested = UserDefaults.standard.bool(forKey: Keys.hasRequestedReview)

        return """
        📊 App Review Status:
        - PDF Exports: \(pdfCount)/\(pdfExportThreshold)
        - Setlists Created: \(setlistCount)/\(setlistCreationThreshold)
        - Review Requested: \(hasRequested ? "Yes" : "No")
        """
    }
    #endif
}
