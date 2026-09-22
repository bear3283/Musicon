//
//  PDFExportSettingsView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  PDF export settings configuration view
//

import SwiftUI

struct PDFExportSettingsView: View {
    @StateObject private var settings = PDFExportSettings.shared

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            settingsList
        }
        .navigationTitle(LocalizedString.pdfSettingsNavTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var settingsList: some View {
        List {
            // 미리보기 섹션
            Section {
                PDFPreviewCard(settings: settings)
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                    .listRowBackground(v2RowBackground)
            } header: {
                Text(LocalizedString.pdfSettingsPreview.localized).font(.labelLarge)
            } footer: {
                Text(LocalizedString.pdfSettingsPreviewFooter.localized).font(.cardCaption)
            }

            // 헤더 정보 섹션
            Section {
                ToggleRow(
                    title: LocalizedString.pdfSettingsSetlistTitle.localized,
                    description: LocalizedString.pdfSettingsSetlistTitleDesc.localized,
                    isOn: $settings.includeSetlistTitle
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsPerformanceDate.localized,
                    description: LocalizedString.pdfSettingsPerformanceDateDesc.localized,
                    isOn: $settings.includePerformanceDate
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsSetlistNotes.localized,
                    description: LocalizedString.pdfSettingsSetlistNotesDesc.localized,
                    isOn: $settings.includeSetlistNotes
                )
            } header: {
                Text(LocalizedString.pdfSettingsHeaderInfo.localized)
            } footer: {
                Text(LocalizedString.pdfSettingsHeaderInfoFooter.localized)
            }

            // 곡 기본 정보 섹션
            Section {
                ToggleRow(
                    title: LocalizedString.pdfSettingsSongNumber.localized,
                    description: LocalizedString.pdfSettingsSongNumberDesc.localized,
                    isOn: $settings.includeSongNumber
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsSongTitle.localized,
                    description: LocalizedString.pdfSettingsSongTitleDesc.localized,
                    isOn: $settings.includeSongTitle
                )
            } header: {
                Text(LocalizedString.pdfSettingsSongBasicInfo.localized)
            } footer: {
                Text(LocalizedString.pdfSettingsSongBasicInfoFooter.localized)
            }

            // 곡 상세 정보 섹션
            Section {
                ToggleRow(
                    title: LocalizedString.pdfSettingsKey.localized,
                    description: LocalizedString.pdfSettingsKeyDesc.localized,
                    isOn: $settings.includeKey
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsTempo.localized,
                    description: LocalizedString.pdfSettingsTempoDesc.localized,
                    isOn: $settings.includeTempo
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsTimeSignature.localized,
                    description: LocalizedString.pdfSettingsTimeSignatureDesc.localized,
                    isOn: $settings.includeTimeSignature
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsSongStructure.localized,
                    description: LocalizedString.pdfSettingsSongStructureDesc.localized,
                    isOn: $settings.includeSongStructure
                )

                ToggleRow(
                    title: LocalizedString.pdfSettingsSongNotes.localized,
                    description: LocalizedString.pdfSettingsSongNotesDesc.localized,
                    isOn: $settings.includeSongNotes
                )
            } header: {
                Text(LocalizedString.pdfSettingsSongDetailInfo.localized)
            } footer: {
                Text(LocalizedString.pdfSettingsSongDetailInfoFooter.localized)
            }

            // 초기화 섹션
            Section {
                Button(role: .destructive) {
                    settings.resetToDefaults()
                } label: {
                    HStack {
                        Spacer()
                        Text(LocalizedString.actionReset.localized)
                            .font(.cardTitle)
                        Spacer()
                    }
                }
                .listRowBackground(v2RowBackground)
            } footer: {
                Text(LocalizedString.pdfSettingsResetFooter.localized).font(.cardCaption)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    private var v2RowBackground: some View {
        RoundedRectangle(cornerRadius: CornerRadius.medium)
            .fill(Color.surfaceCard)
            .ambientShadow(intensity: 0.5)
            .padding(.vertical, 1)
    }
}

// MARK: - PDF Preview Card

struct PDFPreviewCard: View {
    @ObservedObject var settings: PDFExportSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 헤더 영역
            VStack(alignment: .leading, spacing: 3) {
                if settings.includeSetlistTitle {
                    Text(LocalizedString.pdfPreviewSampleSetlist.localized)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.textPrimary)
                }
                if settings.includePerformanceDate {
                    Text("2026. 3. 24.")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.textSecondary)
                }
                if settings.includeSetlistNotes {
                    Text(LocalizedString.pdfPreviewSampleDate.localized)
                        .font(.system(size: 10))
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .padding(.bottom, 8)

            Divider()

            // 곡 1행
            VStack(alignment: .leading, spacing: 4) {
                // 곡 번호 + 제목
                HStack(spacing: 4) {
                    if settings.includeSongNumber {
                        Text("1.")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.brandAccent)
                    }
                    if settings.includeSongTitle {
                        Text(LocalizedString.pdfPreviewSampleSong.localized)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.textPrimary)
                    }
                }

                // 곡 상세 뱃지들
                let hasDetail = settings.includeKey || settings.includeTempo || settings.includeTimeSignature
                if hasDetail {
                    HStack(spacing: 4) {
                        if settings.includeKey {
                            PreviewBadge(text: "G")
                        }
                        if settings.includeTempo {
                            PreviewBadge(text: "120 BPM")
                        }
                        if settings.includeTimeSignature {
                            PreviewBadge(text: "4/4")
                        }
                    }
                }

                // 곡 구조
                if settings.includeSongStructure {
                    HStack(spacing: 2) {
                        ForEach([LocalizedString.sectionIntro.localized, "→", LocalizedString.pdfPreviewSampleVerse.localized, "→", LocalizedString.sectionChorus.localized, "→", LocalizedString.pdfPreviewSampleVerse.localized, "→", LocalizedString.sectionChorus.localized], id: \.self) { part in
                            if part == "→" {
                                Text(part)
                                    .font(.system(size: 8))
                                    .foregroundStyle(Color.textTertiary)
                            } else {
                                Text(part)
                                    .font(.system(size: 8, weight: .medium))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(Color.brandAccent.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                                    .foregroundStyle(Color.brandAccent)
                            }
                        }
                    }
                }

                // 곡 메모
                if settings.includeSongNotes {
                    Text(LocalizedString.pdfPreviewSampleNote.localized)
                        .font(.system(size: 9))
                        .foregroundStyle(Color.textSecondary)
                        .italic()
                }
            }
            .padding(.top, 8)

            // 아무것도 표시되지 않을 때
            if !settings.includeSongTitle && !settings.includeSongNumber &&
               !settings.includeKey && !settings.includeTempo && !settings.includeTimeSignature &&
               !settings.includeSongStructure && !settings.includeSongNotes &&
               !settings.includeSetlistTitle && !settings.includePerformanceDate && !settings.includeSetlistNotes {
                HStack {
                    Spacer()
                    VStack(spacing: 6) {
                        Image(systemName: "doc.text")
                            .font(.title2)
                            .foregroundStyle(Color.textTertiary)
                        Text(LocalizedString.pdfPreviewAllOff.localized)
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .padding(.vertical, 20)
                    Spacer()
                }
            }
        }
        .padding(12)
        .background(Color.backgroundSecondary)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(UIColor.separator).opacity(0.5), lineWidth: 0.5)
        )
        .animation(.easeInOut(duration: 0.2), value: settings.includeSetlistTitle)
        .animation(.easeInOut(duration: 0.2), value: settings.includePerformanceDate)
        .animation(.easeInOut(duration: 0.2), value: settings.includeSetlistNotes)
        .animation(.easeInOut(duration: 0.2), value: settings.includeSongNumber)
        .animation(.easeInOut(duration: 0.2), value: settings.includeSongTitle)
        .animation(.easeInOut(duration: 0.2), value: settings.includeKey)
        .animation(.easeInOut(duration: 0.2), value: settings.includeTempo)
        .animation(.easeInOut(duration: 0.2), value: settings.includeTimeSignature)
        .animation(.easeInOut(duration: 0.2), value: settings.includeSongStructure)
        .animation(.easeInOut(duration: 0.2), value: settings.includeSongNotes)
    }
}

private struct PreviewBadge: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 8, weight: .medium))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(Color.brandAccent.opacity(0.12))
            .foregroundStyle(Color.brandAccent)
            .clipShape(Capsule())
    }
}

// MARK: - Toggle Row Component

struct ToggleRow: View {
    let title: String
    let description: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.bodyLarge)
                    .foregroundStyle(Color.textPrimary)

                Text(description)
                    .font(.labelSmall)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .tint(Color.brandAccent)
    }
}

#Preview {
    NavigationStack {
        PDFExportSettingsView()
    }
}
