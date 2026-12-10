//
//  SettingsView.swift
//  Musicon
//
//  V2 — 카드 List, brandAccent, 아이콘 컨테이너 패턴, 햅틱/모션 통일.
//  반복되는 메뉴 행은 SettingsRow 헬퍼로 추출.
//

import SwiftUI
import CloudKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var cloudKitManager = CloudKitManager.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("setlistDetailLayout") private var setlistDetailLayout: String = "pager"
    @AppStorage("chordPickerAutoSound") private var chordPickerAutoSound: Bool = true
    @State private var showOnboarding = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandSurface.ignoresSafeArea()

                List {
                    librarySection
                    sharingSection
                    appInfoSection
                    supportSection
                    #if DEBUG
                    DebugLanguageSection()
                    #endif
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .contentMargins(.top, 0, for: .scrollContent)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if DeviceType.isIPad {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(LocalizedString.actionDone.localized) {
                            dismiss()
                        }
                        .foregroundStyle(Color.brandAccent)
                    }
                }
            }
            .sheet(isPresented: $showOnboarding) {
                OnboardingView()
            }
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
            navRow(icon: "music.note.list",
                   title: LocalizedString.settingsSectionManage.localized,
                   subtitle: LocalizedString.settingsSectionManageDesc.localized) {
                UnifiedSectionManagementView()
            }
            navRow(icon: "square.stack",
                   title: LocalizedString.settingsSectionTemplate.localized,
                   subtitle: LocalizedString.settingsSectionTemplateDesc.localized) {
                SectionTemplateListView()
            }
            navRow(icon: "chart.bar",
                   title: LocalizedString.statisticsTitle.localized,
                   subtitle: LocalizedString.statisticsDescription.localized) {
                StatisticsView()
            }
            navRow(icon: "paintpalette.fill",
                   title: LocalizedString.settingsTheme.localized,
                   subtitle: LocalizedString.settingsThemeDesc.localized) {
                ThemeSelectionView()
            }

            settingsCardRow {
                HStack(spacing: Spacing.md) {
                    iconBadge("rectangle.on.rectangle.angled")

                    VStack(alignment: .leading, spacing: 2) {
                        Text(LocalizedString.settingsSetlistLayout.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Text(LocalizedString.settingsSetlistLayoutDesc.localized)
                            .font(.cardCaption)
                            .foregroundStyle(Color.textSecondary)
                    }

                    Spacer()

                    Picker("", selection: $setlistDetailLayout) {
                        Text(LocalizedString.settingsSetlistLayoutScroll.localized).tag("scroll")
                        Text(LocalizedString.settingsSetlistLayoutPager.localized).tag("pager")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 130)
                    .tint(.brandAccent)
                }
            }
            .sensoryFeedback(MusiconHaptic.selection, trigger: setlistDetailLayout)

            settingsCardRow {
                HStack(spacing: Spacing.md) {
                    iconBadge("speaker.wave.2.fill")

                    VStack(alignment: .leading, spacing: 2) {
                        Text(LocalizedString.settingsChordAutoSound.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Text(LocalizedString.settingsChordAutoSoundDesc.localized)
                            .font(.cardCaption)
                            .foregroundStyle(Color.textSecondary)
                    }

                    Spacer()

                    Toggle("", isOn: $chordPickerAutoSound)
                        .labelsHidden()
                        .tint(.brandAccent)
                }
            }
            .sensoryFeedback(MusiconHaptic.selection, trigger: chordPickerAutoSound)
        } header: {
            sectionHeader(LocalizedString.settingsSectionLibrary.localized)
        }
    }

    @ViewBuilder
    private var sharingSection: some View {
        Section {
            navRow(icon: "doc.text",
                   title: LocalizedString.settingsPDFExport.localized,
                   subtitle: LocalizedString.settingsPDFExportDesc.localized) {
                PDFExportSettingsView()
            }
            navRow(icon: "square.and.arrow.up",
                   title: LocalizedString.settingsShareTitle.localized,
                   subtitle: LocalizedString.settingsShareDesc.localized) {
                SharingSettingsView()
            }
            navRow(icon: "arrow.up.doc",
                   title: LocalizedString.exportAndroidTitle.localized,
                   subtitle: LocalizedString.exportAndroidRowDesc.localized) {
                AndroidExportView()
            }

            // iCloud 동기화 (공유/내보내기 카테고리에 통합)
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

                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsIcloudSync.localized)
                                .font(.cardTitle)
                                .foregroundStyle(Color.textPrimary)
                            Text(LocalizedString.settingsIcloudAutoSync.localized)
                                .font(.cardCaption)
                                .foregroundStyle(Color.textSecondary)
                        }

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
        } header: {
            sectionHeader(LocalizedString.settingsSectionShareExport.localized)
        } footer: {
            Text(cloudKitManager.userMessage(cloudKitManager.accountStatus))
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
        }
    }

    @ViewBuilder
    private var appInfoSection: some View {
        Section {
            // 사용법 설명 → HelpView 로 진입
            NavigationLink {
                HelpView()
            } label: {
                HStack(spacing: Spacing.md) {
                    iconBadge("lightbulb.fill")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(LocalizedString.settingsHowToUse.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Text(LocalizedString.settingsHelpDesc.localized)
                            .font(.cardCaption)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }
            .listRowBackground(cardRowBackground())
            .listRowSeparator(.hidden)

            settingsCardRow {
                HStack(spacing: Spacing.md) {
                    iconBadge("info.circle")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(LocalizedString.settingsAppVersion.localized)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                        Text(LocalizedString.settingsVersionDesc.localized)
                            .font(.cardCaption)
                            .foregroundStyle(Color.textSecondary)
                    }
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0")
                        .font(.cardSubtitle)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        } header: {
            sectionHeader(LocalizedString.settingsAppInfo.localized)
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
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsInstagramContact.localized)
                                .font(.cardTitle)
                                .foregroundStyle(Color.textPrimary)
                            Text(LocalizedString.settingsContactDesc.localized)
                                .font(.cardCaption)
                                .foregroundStyle(Color.textSecondary)
                        }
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
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LocalizedString.settingsAppStoreReview.localized)
                                .font(.cardTitle)
                                .foregroundStyle(Color.textPrimary)
                            Text(LocalizedString.settingsReviewDesc.localized)
                                .font(.cardCaption)
                                .foregroundStyle(Color.textSecondary)
                        }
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
            sectionHeader(LocalizedString.settingsSupport.localized)
        } footer: {
            Text(LocalizedString.settingsSupportFooter.localized)
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
        }
    }

    // MARK: - V2 Components

    /// 아이콘 배지 — brandAccent.opacity(0.12) 배경 + 진한 brandAccent 아이콘
    @ViewBuilder
    private func iconBadge(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(Color.brandAccent)
            .frame(width: 36, height: 36)
            .background(Color.brandAccent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    /// V2 카드 listRowBackground — 카드형 셀 적용
    private func cardRowBackground(intensity: CGFloat = 0.5) -> some View {
        RoundedRectangle(cornerRadius: CornerRadius.medium)
            .fill(Color.surfaceCard)
            .ambientShadow(intensity: intensity)
            .padding(.vertical, 2)
    }

    /// 표준 NavigationLink 행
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

    /// 커스텀 콘텐츠 셀 (Picker, Button 등 — listRowBackground 만 적용)
    @ViewBuilder
    private func settingsCardRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .listRowBackground(cardRowBackground())
            .listRowSeparator(.hidden)
    }

    /// V2 섹션 헤더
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

#Preview {
    SettingsView()
}
