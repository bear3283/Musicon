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
        UserDefaults.standard.set(currentCount + 1, forKey: key)
    }

    private func checkAndRequestReview() {
        guard !hasRequestedReview() else { return }

        let pdfCount = UserDefaults.standard.integer(forKey: Keys.pdfExportCount)
        let setlistCount = UserDefaults.standard.integer(forKey: Keys.setlistCreationCount)

        if pdfCount >= pdfExportThreshold || setlistCount >= setlistCreationThreshold {
            requestReview()
        }
    }

    private func hasRequestedReview() -> Bool {
        return UserDefaults.standard.bool(forKey: Keys.hasRequestedReview)
    }

    private func markReviewAsRequested() {
        UserDefaults.standard.set(true, forKey: Keys.hasRequestedReview)
        UserDefaults.standard.set(Date(), forKey: Keys.lastReviewRequestDate)
    }

    // MARK: - Debug Methods

    #if DEBUG
    /// Reset all counters (for testing only)
    func resetForTesting() {
        UserDefaults.standard.removeObject(forKey: Keys.pdfExportCount)
        UserDefaults.standard.removeObject(forKey: Keys.setlistCreationCount)
        UserDefaults.standard.removeObject(forKey: Keys.hasRequestedReview)
        UserDefaults.standard.removeObject(forKey: Keys.lastReviewRequestDate)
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
