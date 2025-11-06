//
//  SetlistInfoSection.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//

import SwiftUI
import SwiftData

struct SetlistInfoSection: View {
    @Environment(\.modelContext) private var modelContext
    let setlist: Setlist
    @Binding var isEditing: Bool

    @State private var editedTitle: String = ""
    @State private var editedDate: Date = Date()
    @State private var editedNotes: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // 헤더: 콘티 정보 + 날짜 + 곡수 (한 줄)
            if !isEditing {
                HStack(alignment: .center, spacing: Spacing.md) {
                    Text("콘티 정보")
                        .font(.titleMedium)
                        .foregroundStyle(Color.textPrimary)

                    Spacer()

                    // 날짜 (축약)
                    if let date = setlist.performanceDate {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .font(.caption)
                            Text(date, format: .dateTime.month(.abbreviated).day())
                                .font(.bodyMedium)
                        }
                        .foregroundStyle(Color.textSecondary)
                    }

                    // 구분선
                    Text("•")
                        .font(.caption)
                        .foregroundStyle(Color.textTertiary)

                    // 곡수
                    HStack(spacing: 4) {
                        Image(systemName: "music.note.list")
                            .font(.caption)
                        Text("\((setlist.items ?? []).count)곡")
                            .font(.bodyMedium)
                    }
                    .foregroundStyle(Color.accentGold)
                }
            } else {
                Text("콘티 정보")
                    .font(.titleMedium)
            }

            if isEditing {
                // 편집 모드
                VStack(spacing: Spacing.lg) {
                    // 제목 편집
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("제목")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField("콘티 제목", text: $editedTitle)
                            .font(.bodyLarge)
                            .textFieldStyle(.plain)
                            .padding(Spacing.md)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                            .tint(.accentGold)
                            .accessibilityLabel("콘티 제목")
                            .accessibilityHint("콘티의 제목을 입력하세요")
                    }

                    // 공연 날짜
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("공연 날짜")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        DatePicker("", selection: $editedDate, displayedComponents: [.date])
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .tint(.accentGold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // 메모 편집
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("메모")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField("메모를 입력하세요", text: $editedNotes, axis: .vertical)
                            .font(.bodyLarge)
                            .textFieldStyle(.plain)
                            .lineLimit(1...10)
                            .padding(Spacing.md)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                            .tint(.accentGold)
                            .accessibilityLabel("메모")
                            .accessibilityHint("콘티에 대한 메모를 입력하세요")
                    }
                }
            } else {
                // 보기 모드 - 메모만 표시 (날짜/곡수는 헤더에)
                if let notes = setlist.notes, !notes.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("메모")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)
                        Text(notes)
                            .font(.bodyLarge)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                }
            }
        }
        .onAppear {
            editedTitle = setlist.title
            editedDate = setlist.performanceDate ?? Date()
            editedNotes = setlist.notes ?? ""
        }
        .onChange(of: isEditing) { _, newValue in
            if !newValue {
                saveSetlistInfo()
            }
        }
    }

    private func saveSetlistInfo() {
        setlist.title = editedTitle
        setlist.performanceDate = editedDate
        setlist.notes = editedNotes.isEmpty ? nil : editedNotes
        setlist.updatedAt = Date()

        try? modelContext.save()
    }
}

#Preview {
    SetlistInfoSection(
        setlist: Setlist(title: "Test", performanceDate: Date(), notes: "Test notes"),
        isEditing: .constant(false)
    )
    .padding()
}
