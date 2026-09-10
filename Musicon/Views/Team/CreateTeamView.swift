//
//  CreateTeamView.swift
//  Musicon
//
//  찬양팀 생성 시트 (P1) — 이름 + 아이콘 + 색상 선택. 생성자는 자동 팀장.
//

import SwiftUI
import SwiftData

struct CreateTeamView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var selectedIcon: String = WorshipTeam.predefinedIcons[0]
    @State private var selectedColor: String = WorshipTeam.predefinedColors[0]
    @State private var errorMessage: String?

    private let columns = [GridItem(.adaptive(minimum: 52), spacing: Spacing.md)]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.brandSurface.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.lg) {
                        previewHeader

                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text(LocalizedString.teamNameLabel.localized)
                                .font(.labelLarge)
                                .foregroundStyle(Color.textSecondary)
                            TextField(LocalizedString.teamNamePlaceholder.localized, text: $name)
                                .font(.cardTitle)
                                .padding(Spacing.md)
                                .background(
                                    RoundedRectangle(cornerRadius: CornerRadius.medium)
                                        .fill(Color.surfaceSubtle)
                                )
                        }

                        iconPicker
                        colorPicker
                    }
                    .padding(Spacing.lg)
                }
            }
            .navigationTitle(LocalizedString.teamCreateTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.teamCreateAction.localized) { createTeam() }
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert(LocalizedString.errorTitle.localized, isPresented: .constant(errorMessage != nil)) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - Preview Header

    private var previewHeader: some View {
        HStack {
            Spacer()
            VStack(spacing: Spacing.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: CornerRadius.large)
                        .fill(Color(hex: selectedColor))
                        .frame(width: 72, height: 72)
                    Image(systemName: selectedIcon)
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(.white)
                }
                Text(name.isEmpty ? LocalizedString.teamNameLabel.localized : name)
                    .font(.cardTitle)
                    .foregroundStyle(name.isEmpty ? Color.textSecondary : Color.textPrimary)
            }
            Spacer()
        }
        .padding(.vertical, Spacing.md)
    }

    // MARK: - Pickers

    private var iconPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(LocalizedString.teamIconLabel.localized)
                .font(.labelLarge)
                .foregroundStyle(Color.textSecondary)
            LazyVGrid(columns: columns, spacing: Spacing.md) {
                ForEach(WorshipTeam.predefinedIcons, id: \.self) { icon in
                    Button {
                        selectedIcon = icon
                    } label: {
                        Image(systemName: icon)
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(selectedIcon == icon ? .white : Color.textPrimary)
                            .frame(width: 52, height: 52)
                            .background(
                                RoundedRectangle(cornerRadius: CornerRadius.medium)
                                    .fill(selectedIcon == icon ? Color.brandAccent : Color.surfaceSubtle)
                            )
                    }
                }
            }
        }
    }

    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(LocalizedString.teamColorLabel.localized)
                .font(.labelLarge)
                .foregroundStyle(Color.textSecondary)
            LazyVGrid(columns: columns, spacing: Spacing.md) {
                ForEach(WorshipTeam.predefinedColors, id: \.self) { hex in
                    Button {
                        selectedColor = hex
                    } label: {
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 44, height: 44)
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.textPrimary, lineWidth: selectedColor == hex ? 3 : 0)
                            )
                    }
                }
            }
        }
    }

    // MARK: - Action

    private func createTeam() {
        do {
            let service = TeamService(context: modelContext)
            let team = try service.createTeam(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                iconName: selectedIcon,
                colorHex: selectedColor
            )
            // 생성 직후 CloudKit 업로드(P2a) — 백그라운드 진행, 실패해도 로컬 팀은 유지
            let ctx = modelContext
            Task { await TeamSyncService.shared.sync(team: team, context: ctx) }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
