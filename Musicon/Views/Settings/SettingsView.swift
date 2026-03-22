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
                }

                // AI 실험실 섹션
                Section {
                    NavigationLink {
                        AILabSettingsView()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: "sparkles")
                                .font(.title3)
                                .foregroundStyle(Color.accentGold)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text("AI 실험실")
                                        .font(.bodyLarge)
                                        .foregroundStyle(Color.textPrimary)
                                    Text("Beta")
                                        .font(.caption2)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(Color.accentGold)
                                        .clipShape(Capsule())
                                }
                                Text("실험적 AI 기능 켜기/끄기")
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
                    // 이메일 문의
                    Button {
                        sendEmail()
                    } label: {
                        HStack {
                            Label(LocalizedString.settingsEmailContact.localized, systemImage: "envelope")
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

    // 이메일 문의
    private func sendEmail() {
        let email = "eunkwanbear@gmail.com"  // 개발자 이메일 주소
        let subject = "[Musicon] 문의하기"
        let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0"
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

    // App Store 리뷰 요청
    private func openAppStoreReview() {
        // StoreKit을 사용하여 앱 내에서 리뷰 요청
        AppReviewManager.shared.requestReview()
    }
}

#Preview {
    SettingsView()
}
