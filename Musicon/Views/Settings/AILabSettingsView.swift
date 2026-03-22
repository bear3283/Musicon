//
//  AILabSettingsView.swift
//  Musicon
//
//  AI 실험실 설정 화면.
//  실험적 AI 기능의 on/off 및 기기 지원 여부를 표시한다.
//

import SwiftUI

struct AILabSettingsView: View {
    @AppStorage("aiLabEnabled") private var aiLabEnabled: Bool = false

    var body: some View {
        List {
            // 메인 토글
            Section {
                Toggle(isOn: $aiLabEnabled) {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "sparkles")
                            .font(.title3)
                            .foregroundStyle(Color.accentGold)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AI 기능 활성화")
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)
                            Text("곡 및 콘티 상세 화면에 AI 분석 버튼을 표시합니다")
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }
                .tint(Color.accentGold)
            } footer: {
                Text("실험 기능은 예고 없이 변경되거나 제거될 수 있습니다.")
            }

            // 기기 지원 상태
            Section {
                HStack(spacing: Spacing.md) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.green)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("곡 AI 분석 — Gemini API")
                            .font(.bodyLarge)
                            .foregroundStyle(Color.textPrimary)
                        Text("인터넷 연결만 있으면 모든 기기에서 사용 가능합니다")
                            .font(.labelMedium)
                            .foregroundStyle(Color.green)
                    }
                }
            } footer: {
                Text("곡 AI 분석은 Google Gemini 1.5 Flash API를 사용합니다. 무료 티어 기준 하루 1,500회까지 사용 가능합니다.")
            }

            // 포함된 기능 목록
            Section {
                FeatureRow(icon: "music.note", title: "곡 AI 분석", description: "곡의 조성·화성·밴드 파트별 디렉팅 가이드")
                FeatureRow(icon: "list.bullet.clipboard", title: "콘티 AI 분석", description: "콘티 전체 흐름·에너지 구성·밴드 브리핑")
            } header: {
                Text("포함된 실험 기능")
            }
        }
        .navigationTitle("AI 실험실")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.accentGold)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.bodyLarge)
                    .foregroundStyle(Color.textPrimary)
                Text(description)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }
}

#Preview {
    NavigationStack { AILabSettingsView() }
}
