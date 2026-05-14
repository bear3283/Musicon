//
//  IPadSettingsView.swift
//  Musicon
//
//  V2 — iPad settings content view, PR 8 의 V2 패턴 (아이콘 배지 + 카드) 적용.
//

import SwiftUI
import UIKit
import CloudKit

struct SettingsContentView: View {
    @StateObject private var cloudKitManager = CloudKitManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var showOnboarding = false

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            List {
                librarySection
                iCloudSection
                appInfoSection
                supportSection
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(LocalizedString.tabSettings.localized)
        .sheet(isPresented: $showOnboarding) {
            OnboardingView()
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var librarySection: some View {
        Section {
            navRow(icon: "tag",
                   title: LocalizedString.tagManagement.localized,
                   subtitle: LocalizedString.tagManagementDescription.localized) {
                TagManagementView()
            }
            navRow(icon: "folder",
                   title: LocalizedString.folderManagement.localized,
                   subtitle: LocalizedString.folderManagementDescription.localized) {
                FolderManagementView()
            }
            navRow(icon: "chart.bar",
                   title: LocalizedString.statisticsTitle.localized,
                   subtitle: LocalizedString.statisticsDescription.localized) {
                StatisticsView()
            }
            navRow(icon: "music.note.list",
                   title: LocalizedString.settingsSectionManageLabel.localized,
                   subtitle: LocalizedString.settingsSectionManageDescLabel.localized) {
                UnifiedSectionManagementView()
            }
            navRow(icon: "square.stack",
                   title: LocalizedString.settingsSectionTemplateLabel.localized,
                   subtitle: LocalizedString.settingsSectionTemplateDescLabel.localized) {
                SectionTemplateListView()
            }
            navRow(icon: "doc.text",
                   title: LocalizedString.settingsPDFExportLabel.localized,
                   subtitle: LocalizedString.settingsPDFExportDescLabel.localized) {
                PDFExportSettingsView()
            }
        }
    }

    @ViewBuilder
    private var iCloudSection: some View {
        Section {
            settingsCardRow {
                Button {
                    if cloudKitManager.accountStatus != .available {
                        cloudKitManager.openSettings()
                    } else {
                        Task { await cloudKitManager.checkAccountStatus() }
                    }
                } label: {
                    HStack(spacing: Spacing.md) {
                        iconBadge("icloud")

                        Text(LocalizedString.settingsIcloudSyncLabel.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)

                        Spacer()

                        Label(
                            cloudKitManager.syncStatusDescription,
                            systemImage: cloudKitManager.statusIcon(cloudKitManager.accountStatus)
                        )
                        .font(.cardCaption)
                        .foregroundStyle(cloudKitManager.statusColor(cloudKitManager.accountStatus))

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .sensoryFeedback(MusiconHaptic.lightImpact, trigger: cloudKitManager.accountStatus)
        } footer: {
            Text(cloudKitManager.userMessage(cloudKitManager.accountStatus))
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
        }
    }

    @ViewBuilder
    private var appInfoSection: some View {
        Section {
            settingsCardRow {
                Button {
                    showOnboarding = true
                } label: {
                    HStack(spacing: Spacing.md) {
                        iconBadge("questionmark.circle")
                        Text(LocalizedString.settingsHowToUseLabel.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .sensoryFeedback(MusiconHaptic.lightImpact, trigger: showOnboarding)

            settingsCardRow {
                HStack(spacing: Spacing.md) {
                    iconBadge("info.circle")
                    Text(LocalizedString.settingsAppVersionLabel.localized)
                        .font(.cardTitle)
                        .foregroundStyle(Color.textPrimary)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                        .font(.cardSubtitle)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        } header: {
            sectionHeader(LocalizedString.settingsAppInfoHeader.localized)
        }
    }

    @ViewBuilder
    private var supportSection: some View {
        Section {
            settingsCardRow {
                Button {
                    openInstagram()
                } label: {
                    HStack(spacing: Spacing.md) {
                        iconBadge("camera")
                        Text(LocalizedString.settingsInstagramContactLabel.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            settingsCardRow {
                Button {
                    openAppStoreReview()
                } label: {
                    HStack(spacing: Spacing.md) {
                        iconBadge("star")
                        Text(LocalizedString.settingsAppStoreReviewLabel.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            sectionHeader(LocalizedString.settingsSupportHeader.localized)
        } footer: {
            Text(LocalizedString.settingsSupportFooterText.localized)
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
        }
    }

    // MARK: - V2 Components

    @ViewBuilder
    private func iconBadge(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.brandAccent)
            .frame(width: 36, height: 36)
            .background(Color.brandAccent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func cardRowBackground(intensity: CGFloat = 0.5) -> some View {
        RoundedRectangle(cornerRadius: CornerRadius.medium)
            .fill(Color.surfaceCard)
            .ambientShadow(intensity: intensity)
            .padding(.vertical, 2)
    }

    @ViewBuilder
    private func navRow<Destination: View>(
        icon: String,
        title: String,
        subtitle: String,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: Spacing.md) {
                iconBadge(icon)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.cardTitle)
                        .foregroundStyle(Color.textPrimary)
                    Text(subtitle)
                        .font(.cardCaption)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
        .listRowBackground(cardRowBackground())
        .listRowSeparator(.hidden)
    }

    @ViewBuilder
    private func settingsCardRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .listRowBackground(cardRowBackground())
            .listRowSeparator(.hidden)
    }

    @ViewBuilder
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.labelLarge)
            .foregroundStyle(Color.textSecondary)
            .textCase(nil)
    }

    // MARK: - Actions

    private func openInstagram() {
        let username = "mordecai_kwan"
        let appURL = URL(string: "instagram://user?username=\(username)")!
        let webURL = URL(string: "https://instagram.com/\(username)")!
        if UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else {
            UIApplication.shared.open(webURL)
        }
    }

    private func openAppStoreReview() {
        AppReviewManager.shared.requestReview()
    }
}
