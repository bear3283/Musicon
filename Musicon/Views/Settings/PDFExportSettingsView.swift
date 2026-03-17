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
        List {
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

            // 핀 크기 섹션
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(LocalizedString.pdfSettingsPinSize.localized)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)
                            Text(LocalizedString.pdfSettingsPinSizeDesc.localized)
                                .font(.labelSmall)
                                .foregroundStyle(Color.textSecondary)
                        }
                        Spacer()
                        Text(pinSizeLabel(settings.pinSizeMultiplier))
                            .font(.subheadline)
                            .foregroundStyle(Color.accentGold)
                            .frame(minWidth: 72, alignment: .trailing)
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "textformat.size.smaller")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Slider(value: $settings.pinSizeMultiplier, in: 0.5...2.0, step: 0.25)
                            .tint(Color.accentGold)
                        Image(systemName: "textformat.size.larger")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(LocalizedString.pdfSettingsPinSection.localized)
            } footer: {
                Text(LocalizedString.pdfSettingsPinSectionFooter.localized)
            }

            // 초기화 섹션
            Section {
                Button(role: .destructive) {
                    settings.resetToDefaults()
                } label: {
                    HStack {
                        Spacer()
                        Text(LocalizedString.actionReset.localized)
                        Spacer()
                    }
                }
            } footer: {
                Text(LocalizedString.pdfSettingsResetFooter.localized)
            }
        }
        .navigationTitle(LocalizedString.pdfSettingsNavTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func pinSizeLabel(_ value: Double) -> String {
        switch value {
        case ..<0.75: return LocalizedString.pdfPinVerySmall.localized
        case ..<1.0:  return LocalizedString.pdfPinSmall.localized
        case 1.0:     return LocalizedString.pdfPinNormal.localized
        case ..<1.5:  return LocalizedString.pdfPinLarge.localized
        case ..<2.0:  return LocalizedString.pdfPinVeryLarge.localized
        default:      return LocalizedString.pdfPinMax.localized
        }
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
        .tint(Color.accentGold)
    }
}

#Preview {
    NavigationStack {
        PDFExportSettingsView()
    }
}
