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
