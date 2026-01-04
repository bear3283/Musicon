//
//  SetlistSongSimpleCard.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Simple song card for edit mode - shows number, title, and basic info
//

import SwiftUI

struct SetlistSongSimpleCard: View {
    let index: Int
    let item: SetlistItem
    let onDelete: () -> Void

    @State private var showingDeleteAlert = false

    var accessibilityDescription: String {
        var description = "\(index)번, \(item.title)"

        var details: [String] = []
        if let key = item.key {
            details.append("코드 \(key)")
        }
        if let tempo = item.tempo {
            details.append("템포 \(tempo) BPM")
        }
        if let timeSignature = item.timeSignature {
            details.append("박자 \(timeSignature)")
        }

        if !details.isEmpty {
            description += ", " + details.joined(separator: ", ")
        }

        return description
    }

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.md) {
            // 번호
            Text("\(index)")
                .font(.displaySmall)
                .fontWeight(.bold)
                .foregroundStyle(Color.accentGold)
                .frame(width: 40)

            // 곡 정보
            VStack(alignment: .leading, spacing: Spacing.sm) {
                // 제목
                Text(item.title)
                    .font(.titleSmall)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                // 코드, 템포, 박자
                HStack(spacing: Spacing.sm) {
                    if let key = item.key {
                        Badge(key, style: .code)
                    }

                    if let tempo = item.tempo {
                        Badge("\(tempo) BPM", style: .tempo)
                    }

                    if let timeSignature = item.timeSignature {
                        Badge(timeSignature, style: .signature)
                    }
                }
            }

            Spacer()

            // 삭제 버튼
            Button {
                showingDeleteAlert = true
            } label: {
                Image(systemName: "trash")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("곡 삭제")
            .accessibilityHint("\(item.title)을(를) 콘티에서 삭제합니다")
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityDescription)
        .alert("곡 삭제", isPresented: $showingDeleteAlert) {
            Button("취소", role: .cancel) {}
            Button("삭제", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("이 곡을 콘티에서 삭제하시겠습니까?")
        }
    }
}
