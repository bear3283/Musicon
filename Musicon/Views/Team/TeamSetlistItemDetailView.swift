//
//  TeamSetlistItemDetailView.swift
//  Musicon
//
//  팀 콘티 안 곡 상세 (P3b) — 콘티 곡을 탭하면 정보·구조·악보를 기존 곡 상세와 유사하게 표시.
//  읽기 전용(콘티 곡 데이터는 콘티별 독립 복제본). 악보는 TeamSheetMusicViewer 공용 사용.
//

import SwiftUI

struct TeamSetlistItemDetailView: View {
    let item: TeamSetlistItem

    private var sections: [TeamSectionView] {
        TeamContentService.decodeSections(item.sectionsJSON)
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    infoCard
                    if !sections.isEmpty { structureCard }
                    if let notes = item.notes, !notes.isEmpty { notesCard(notes) }
                    sheetMusicCard
                }
                .padding(Spacing.lg)
            }
        }
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            infoRow("키", item.key ?? "—")
            infoRow("템포", item.tempo.map { "\($0) BPM" } ?? "—")
            infoRow("박자", item.timeSignature ?? "—")
            if let yt = item.youtubeLink, !yt.isEmpty { infoRow("유튜브", yt) }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private var structureCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("곡 구조").font(.cardTitle).foregroundStyle(Color.textPrimary)
            FlowLayout(spacing: Spacing.sm) {
                ForEach(sections) { sec in
                    Text(sec.displayLabel)
                        .font(.labelMedium)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.brandAccent.opacity(0.15)))
                        .foregroundStyle(Color.brandPrimary)
                }
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private func notesCard(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("메모").font(.cardTitle).foregroundStyle(Color.textPrimary)
            Text(notes).font(.bodyMedium).foregroundStyle(Color.textSecondary)
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private var sheetMusicCard: some View {
        TeamSheetMusicViewer(images: item.sheetMusicImages, availableHeight: DeviceType.isIPad ? 1000 : 700)
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.labelLarge).foregroundStyle(Color.textSecondary).frame(width: 60, alignment: .leading)
            Text(value).font(.cardSubtitle).foregroundStyle(Color.textPrimary)
            Spacer()
        }
    }
}
