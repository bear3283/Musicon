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
                    title: "콘티 제목",
                    description: "PDF 상단에 콘티 제목 표시",
                    isOn: $settings.includeSetlistTitle
                )

                ToggleRow(
                    title: "공연 날짜",
                    description: "PDF 상단에 공연 날짜 표시",
                    isOn: $settings.includePerformanceDate
                )

                ToggleRow(
                    title: "콘티 메모",
                    description: "PDF 상단에 콘티 메모 표시",
                    isOn: $settings.includeSetlistNotes
                )
            } header: {
                Text("헤더 정보")
            } footer: {
                Text("PDF 상단에 표시되는 콘티 정보입니다")
            }

            // 곡 기본 정보 섹션
            Section {
                ToggleRow(
                    title: "곡 번호",
                    description: "각 곡 앞에 번호 표시",
                    isOn: $settings.includeSongNumber
                )

                ToggleRow(
                    title: "곡 제목",
                    description: "곡 제목 표시 (필수 권장)",
                    isOn: $settings.includeSongTitle
                )
            } header: {
                Text("곡 기본 정보")
            } footer: {
                Text("각 곡의 기본 정보입니다")
            }

            // 곡 상세 정보 섹션
            Section {
                ToggleRow(
                    title: "코드",
                    description: "코드 (예: C, G, Am) 표시",
                    isOn: $settings.includeKey
                )

                ToggleRow(
                    title: "템포",
                    description: "템포 (BPM) 표시",
                    isOn: $settings.includeTempo
                )

                ToggleRow(
                    title: "박자",
                    description: "박자 (예: 4/4, 3/4) 표시",
                    isOn: $settings.includeTimeSignature
                )

                ToggleRow(
                    title: "곡 구조",
                    description: "곡 구조 (예: V → C → V → B → C) 표시",
                    isOn: $settings.includeSongStructure
                )

                ToggleRow(
                    title: "곡 메모",
                    description: "각 곡의 메모 표시",
                    isOn: $settings.includeSongNotes
                )
            } header: {
                Text("곡 상세 정보")
            } footer: {
                Text("각 곡의 추가 정보입니다")
            }

            // 핀 크기 섹션
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("핀 크기")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)
                            Text("PDF에 출력되는 핀 배지 크기")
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
                Text("악보 핀")
            } footer: {
                Text("각 핀 고유의 크기(배율)에 곱해서 최종 크기가 결정됩니다")
            }

            // 초기화 섹션
            Section {
                Button(role: .destructive) {
                    settings.resetToDefaults()
                } label: {
                    HStack {
                        Spacer()
                        Text("기본값으로 초기화")
                        Spacer()
                    }
                }
            } footer: {
                Text("모든 설정을 기본값(전체 포함)으로 되돌립니다")
            }
        }
        .navigationTitle("PDF 내보내기 설정")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func pinSizeLabel(_ value: Double) -> String {
        switch value {
        case ..<0.75: return "아주 작게"
        case ..<1.0:  return "작게"
        case 1.0:     return "보통"
        case ..<1.5:  return "크게"
        case ..<2.0:  return "아주 크게"
        default:      return "최대"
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
