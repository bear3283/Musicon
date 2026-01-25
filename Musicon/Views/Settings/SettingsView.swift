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

    var body: some View {
        NavigationStack {
            List {
                // 태그 관리 (Phase 1)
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
                } footer: {
                    Text("곡과 콘티를 태그로 분류하여 쉽게 찾을 수 있습니다")
                }

                // 폴더 관리 (Phase 2)
                Section {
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
                } footer: {
                    Text("곡과 콘티를 폴더로 정리하여 체계적으로 관리할 수 있습니다")
                }

                // 통계 대시보드 (Phase 4)
                Section {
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
                } footer: {
                    Text("곡과 콘티의 통계를 확인하고 분석할 수 있습니다")
                }

                // 섹션 관리
                Section {
                    NavigationLink {
                        UnifiedSectionManagementView()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            Image(systemName: "music.note.list")
                                .font(.title3)
                                .foregroundStyle(Color.accentGold)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("섹션 관리")
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text("기본 섹션 및 커스텀 섹션 관리")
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
                                Text("섹션 세트")
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text("자주 사용하는 섹션 구조 관리")
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                    }
                } footer: {
                    Text("섹션 타입과 자주 사용하는 섹션 구조 세트를 관리할 수 있습니다")
                }

                // PDF 내보내기 설정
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
                                Text("PDF 내보내기 설정")
                                    .font(.bodyLarge)
                                    .foregroundStyle(Color.textPrimary)

                                Text("PDF에 포함할 항목 선택")
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }
                    }
                } footer: {
                    Text("콘티를 PDF로 내보낼 때 포함할 정보를 설정할 수 있습니다")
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
                            Label("iCloud 동기화", systemImage: "icloud")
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
                    HStack {
                        Text("앱 버전")
                            .foregroundStyle(Color.textSecondary)
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0")
                            .foregroundStyle(Color.textPrimary)
                    }
                } header: {
                    Text("앱 정보")
                }

                // 문의하기 섹션
                Section {
                    // 이메일 문의
                    Button {
                        sendEmail()
                    } label: {
                        HStack {
                            Label("이메일 문의", systemImage: "envelope")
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
                            Label("App Store 리뷰 작성", systemImage: "star")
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
                    Text("지원")
                } footer: {
                    Text("문의사항이나 개선 제안이 있으시면 언제든지 연락주세요")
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
