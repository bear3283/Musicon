//
//  SongNotesSection.swift
//  Musicon
//
//  곡 메모 에디터 섹션 — 곡 상세 가로(iPad) 레이아웃에서 구조 카드 하단에 배치.
//  가로 채움 악보에선 SheetMusicSection 내부 메모가 숨겨지므로, 같은 song.notes 를
//  별도 섹션(헤더 + 텍스트필드)으로 편집할 수 있게 분리. (세로에선 SheetMusicSection 내부 메모 사용)
//

import SwiftUI
import SwiftData

struct SongNotesSection: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song

    @State private var notes: String = ""
    @FocusState private var isNotesFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(LocalizedString.songNotes.localized)
                .font(.titleMedium)

            TextEditor(text: $notes)
                .frame(minHeight: 100)
                .padding(Spacing.sm)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                .overlay(
                    RoundedRectangle(cornerRadius: CornerRadius.small)
                        .stroke(Color(.systemGray4), lineWidth: 0.5)
                )
                .focused($isNotesFocused)
                .tint(.accentGold)
                .onChange(of: isNotesFocused) { _, isFocused in
                    if !isFocused {
                        saveNotes()
                    }
                }
                .accessibilityLabel(LocalizedString.songNotes.localized)
        }
        .onAppear {
            notes = song.notes ?? ""
        }
    }

    private func saveNotes() {
        song.notes = notes.isEmpty ? nil : notes
        song.updatedAt = Date()
        try? modelContext.save()
    }
}
