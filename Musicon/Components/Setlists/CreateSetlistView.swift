//
//  CreateSetlistView.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Form view for creating new setlists
//

import SwiftUI
import SwiftData

struct CreateSetlistView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var performanceDate = Date()
    @State private var notes = ""

    @State private var showingValidationError = false
    @State private var validationErrorMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(LocalizedString.musicBasicInfo.localized) {
                    TextField(LocalizedString.setlistTitlePlaceholder.localized, text: $title)
                        .accessibilityLabel(LocalizedString.a11ySetlistTitle.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistTitleHint.localized)

                    DatePicker(
                        LocalizedString.setlistPerformanceDate.localized,
                        selection: $performanceDate,
                        displayedComponents: [.date]
                    )
                    .accessibilityLabel(LocalizedString.a11ySetlistPerformanceDate.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistPerformanceDateHint.localized)
                }

                Section(LocalizedString.songNotes.localized) {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                        .accessibilityLabel(LocalizedString.a11ySetlistNotes.localized)
                        .accessibilityHint(LocalizedString.a11ySetlistNotesHint.localized)
                }
            }
            .navigationTitle(LocalizedString.setlistsAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.accentGold)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                    .foregroundStyle(Color.textSecondary)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSetlist()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.textTertiary : Color.accentGold)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityHint(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? LocalizedString.a11ySetlistItemAddDisabled.localized : LocalizedString.a11ySetlistItemAddEnabled.localized)
                }
            }
            .alert(LocalizedString.alertValidationTitle.localized, isPresented: $showingValidationError) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
            } message: {
                Text(validationErrorMessage)
            }
        }
    }

    private func addSetlist() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            validationErrorMessage = LocalizedString.alertValidationEmptyTitle.localized
            showingValidationError = true
            return
        }

        let setlist = Setlist(
            title: trimmedTitle,
            performanceDate: performanceDate,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : notes
        )

        modelContext.insert(setlist)

        // 앱 평가 요청 트리거
        AppReviewManager.shared.didCreateSetlist()

        dismiss()
    }
}
