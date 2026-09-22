//
//  SharingSettingsView.swift
//  Musicon
//
//  앱 간 공유 시 포함할 정보 설정 뷰.
//  SetlistDetailView의 공유 버튼이 이 설정을 읽어 자동 적용함.
//

import SwiftUI

struct SharingSettingsView: View {
    @AppStorage("shareIncludeAnnotations") private var shareIncludeAnnotations: Bool = true
    @AppStorage("shareIncludePins") private var shareIncludePins: Bool = true

    var body: some View {
        List {
            Section {
                Toggle(isOn: $shareIncludeAnnotations) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(LocalizedString.setlistDuplicateAnnotations.localized)
                            .font(.bodyLarge)
                            .foregroundStyle(Color.textPrimary)
                        Text(LocalizedString.shareSettingsAnnotationsDesc.localized)
                            .font(.labelSmall)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                .tint(Color.accentGold)

                Toggle(isOn: $shareIncludePins) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(LocalizedString.setlistDuplicateSectionPins.localized)
                            .font(.bodyLarge)
                            .foregroundStyle(Color.textPrimary)
                        Text(LocalizedString.shareSettingsPinsDesc.localized)
                            .font(.labelSmall)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
                .tint(Color.accentGold)
            } header: {
                Text(LocalizedString.shareSettingsHeader.localized)
            } footer: {
                Text("다른 사용자와 공유할 때 포함할 정보를 선택합니다.\n받는 사람도 동일한 정보를 앱에서 확인할 수 있습니다.")
            }
        }
        .navigationTitle(LocalizedString.settingsShareTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        SharingSettingsView()
    }
}
