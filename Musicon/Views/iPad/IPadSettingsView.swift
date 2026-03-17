//
//  IPadSettingsView.swift
//  Musicon
//
//  iPad settings content view for NavigationSplitView detail panel
//

import SwiftUI
import UIKit
import CloudKit

struct SettingsContentView: View {
    @StateObject private var cloudKitManager = CloudKitManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @State private var showOnboarding = false

    var body: some View {
        List {
            // 라이브러리 관리
            Section {
                NavigationLink {
                    TagManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "tag")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.tagManagement.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.tagManagementDescription.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    FolderManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "folder")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.folderManagement.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.folderManagementDescription.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    StatisticsView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "chart.bar")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.statisticsTitle.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.statisticsDescription.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    UnifiedSectionManagementView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "music.note.list")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsSectionManageLabel.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.settingsSectionManageDescLabel.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    SectionTemplateListView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "square.stack")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsSectionTemplateLabel.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.settingsSectionTemplateDescLabel.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                NavigationLink {
                    PDFExportSettingsView()
                } label: {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "doc.text")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsPDFExportLabel.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.settingsPDFExportDescLabel.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }
            }

            // iCloud 동기화 섹션
            Section {
                Button {
                    if cloudKitManager.accountStatus != .available {
                        cloudKitManager.openSettings()
                    } else {
                        Task {
                            await cloudKitManager.checkAccountStatus()
                        }
                    }
                } label: {
                    HStack {
                        Label(LocalizedString.settingsIcloudSyncLabel.localized, systemImage: "icloud")
                            .foregroundStyle(Color.textPrimary)

                        Spacer()

                        Label(
                            cloudKitManager.statusDescription(cloudKitManager.accountStatus),
                            systemImage: cloudKitManager.statusIcon(cloudKitManager.accountStatus)
                        )
                        .font(.caption)
                        .foregroundStyle(cloudKitManager.statusColor(cloudKitManager.accountStatus))

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } footer: {
                Text(cloudKitManager.userMessage(cloudKitManager.accountStatus))
            }

            // 앱 정보 섹션
            Section {
                Button {
                    showOnboarding = true
                } label: {
                    HStack {
                        Label(LocalizedString.settingsHowToUseLabel.localized, systemImage: "questionmark.circle")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack {
                    Text(LocalizedString.settingsAppVersionLabel.localized)
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                        .foregroundStyle(Color.textPrimary)
                }
            } header: {
                Text(LocalizedString.settingsAppInfoHeader.localized)
            }
            .sheet(isPresented: $showOnboarding) {
                OnboardingView()
            }

            // 문의하기 섹션
            Section {
                Button {
                    sendEmail()
                } label: {
                    HStack {
                        Label(LocalizedString.settingsEmailContactLabel.localized, systemImage: "envelope")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    openAppStoreReview()
                } label: {
                    HStack {
                        Label(LocalizedString.settingsAppStoreReviewLabel.localized, systemImage: "star")
                            .foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } header: {
                Text(LocalizedString.settingsSupportHeader.localized)
            } footer: {
                Text(LocalizedString.settingsSupportFooterText.localized)
            }
        }
        .navigationTitle(LocalizedString.tabSettings.localized)
    }

    private func sendEmail() {
        let email = "eunkwanbear@gmail.com"
        let subject = "[Musicon] 문의하기"
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let body = """


        ---
        앱 버전: \(appVersion)
        디바이스: \(UIDevice.current.model)
        iOS 버전: \(UIDevice.current.systemVersion)
        """

        let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let encodedBody = body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""

        if let url = URL(string: "mailto:\(email)?subject=\(encodedSubject)&body=\(encodedBody)") {
            UIApplication.shared.open(url)
        }
    }

    private func openAppStoreReview() {
        AppReviewManager.shared.requestReview()
    }
}
