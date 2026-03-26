//
//  SettingsView.swift
//  Musicon
//
//  Created by Claude Code on 2025-10-30.
//  App settings
//

import SwiftUI
import CloudKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var cloudKitManager = CloudKitManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("setlistDetailLayout") private var setlistDetailLayout: String = "pager"
    @State private var showOnboarding = false

    var body: some View {
        NavigationStack {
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
                        UnifiedSectionManagementView()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: "music.note.list")
                                .font(.title3)
                                .foregroundStyle(Color.accentGold)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(LocalizedString.settingsSectionManage.localized)
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text(LocalizedString.settingsSectionManageDesc.localized)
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
                                Text(LocalizedString.settingsSectionTemplate.localized)
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text(LocalizedString.settingsSectionTemplateDesc.localized)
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

                    HStack(spacing: Spacing.md) {
                        Image(systemName: "rectangle.on.rectangle.angled")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsSetlistLayout.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Text(LocalizedString.settingsSetlistLayoutDesc.localized)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }

                        Spacer()

                        Picker("", selection: $setlistDetailLayout) {
                            Text(LocalizedString.settingsSetlistLayoutScroll.localized).tag("scroll")
                            Text(LocalizedString.settingsSetlistLayoutPager.localized).tag("pager")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 130)
                    }
                }

                // 공유 및 내보내기 섹션
                Section {
                    NavigationLink {
                        PDFExportSettingsView()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: "doc.text")
                                .font(.title3)
                                .foregroundStyle(Color.accentGold)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(LocalizedString.settingsPDFExport.localized)
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text(LocalizedString.settingsPDFExportDesc.localized)
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                    }

                    NavigationLink {
                        SharingSettingsView()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.title3)
                                .foregroundStyle(Color.accentGold)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("공유 설정")
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text("앱 간 공유 시 포함할 정보 선택")
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                    }
                } header: {
                    Text("공유 및 내보내기")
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
                            Label(LocalizedString.settingsIcloudSync.localized, systemImage: "icloud")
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
                            Label(LocalizedString.settingsHowToUse.localized, systemImage: "questionmark.circle")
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
                        Text(LocalizedString.settingsAppVersion.localized)
                            .foregroundStyle(Color.textSecondary)
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0")
                            .foregroundStyle(Color.textPrimary)
                    }
                } header: {
                    Text(LocalizedString.settingsAppInfo.localized)
                }
                .sheet(isPresented: $showOnboarding) {
                    OnboardingView()
                }

                // 문의하기 섹션
                Section {
                    // 인스타그램 문의
                    Button {
                        openInstagram()
                    } label: {
                        HStack {
                            Label(LocalizedString.settingsInstagramContact.localized, systemImage: "camera")
                                .foregroundStyle(Color.textPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    // 앱 리뷰 작성
                    Button {
                        openAppStoreReview()
                    } label: {
                        HStack {
                            Label(LocalizedString.settingsAppStoreReview.localized, systemImage: "star")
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
                    Text(LocalizedString.settingsSupport.localized)
                } footer: {
                    Text(LocalizedString.settingsSupportFooter.localized)
                }
            }
            .navigationTitle(LocalizedString.tabSettings.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if DeviceType.isIPad {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(LocalizedString.actionDone.localized) {
                            dismiss()
                        }
                        .foregroundStyle(Color.accentGold)
                    }
                }
            }
        }
    }

    // 인스타그램 문의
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

    // App Store 리뷰 요청
    private func openAppStoreReview() {
        // StoreKit을 사용하여 앱 내에서 리뷰 요청
        AppReviewManager.shared.requestReview()
    }
}

#Preview {
    SettingsView()
}
