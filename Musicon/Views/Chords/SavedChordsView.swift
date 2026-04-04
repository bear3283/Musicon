//
//  SavedChordsView.swift
//  Musicon
//
//  저장된 코드 뷰 — 코드표/분수코드/추천진행 북마크 목록.
//  나중에 악보/콘티 핀 삽입 시 이 목록에서 바로 불러올 수 있도록 설계.
//

import SwiftUI
import SwiftData

struct SavedChordsView: View {
    var isIPad: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\SavedChord.createdAt, order: .reverse)]) private var savedChords: [SavedChord]

    @State private var selectedType: SavedChordType? = nil
    @State private var deletionTarget: SavedChord? = nil
    @State private var player = ChordSoundPlayer.shared
    @State private var playingID: UUID? = nil

    private var filtered: [SavedChord] {
        guard let type = selectedType else { return savedChords }
        return savedChords.filter { $0.type == type }
    }

    var body: some View {
        Group {
            if isIPad {
                iPadBody
            } else {
                iPhoneBody
            }
        }
        .onChange(of: player.isPlaying) { _, isPlaying in
            if !isPlaying { playingID = nil }
        }
    }

    // MARK: - iPhone

    private var iPhoneBody: some View {
        VStack(spacing: 0) {
            typeFilterBar
            Divider()
            if filtered.isEmpty {
                emptyState
                Spacer()
            } else {
                List {
                    ForEach(filtered) { saved in
                        savedRow(saved)
                    }
                    .onDelete { offsets in
                        delete(at: offsets, from: filtered)
                    }
                }
                .listStyle(.plain)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: - iPad

    private var iPadBody: some View {
        HStack(spacing: 0) {
            // 왼쪽 타입 필터 패널
            VStack(alignment: .leading, spacing: 0) {
                Text("카테고리")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 8)

                typeFilterList

                Spacer()
            }
            .frame(width: 200)
            .background(Color(.secondarySystemBackground))

            Divider()

            // 오른쪽 목록
            if filtered.isEmpty {
                emptyState
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filtered) { saved in
                        savedRow(saved)
                    }
                    .onDelete { offsets in
                        delete(at: offsets, from: filtered)
                    }
                }
                .listStyle(.plain)
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - 타입 필터 (iPhone 가로 스크롤)

    private var typeFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(nil, label: "전체", icon: "star.fill")
                ForEach(SavedChordType.allCases, id: \.self) { type in
                    filterChip(type, label: type.label, icon: type.icon)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    // MARK: - 타입 필터 (iPad 수직 목록)

    private var typeFilterList: some View {
        VStack(spacing: 2) {
            sidebarFilterButton(nil, label: "전체", icon: "star.fill")
            ForEach(SavedChordType.allCases, id: \.self) { type in
                sidebarFilterButton(type, label: type.label, icon: type.icon)
            }
        }
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private func filterChip(_ type: SavedChordType?, label: String, icon: String) -> some View {
        let isSelected = selectedType == type
        Button {
            withAnimation(.spring(response: 0.2)) { selectedType = type }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(label)
                    .font(.callout.bold())
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(isSelected ? Color.accentGold : Color(.systemGray5))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func sidebarFilterButton(_ type: SavedChordType?, label: String, icon: String) -> some View {
        let isSelected = selectedType == type
        Button {
            withAnimation(.spring(response: 0.2)) { selectedType = type }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.body)
                    .frame(width: 20, alignment: .center)
                    .foregroundStyle(isSelected ? Color.accentGold : .secondary)
                Text(label)
                    .font(.body)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.accentGold.opacity(0.12) : Color.clear)
            )
            .foregroundStyle(isSelected ? Color.accentGold : .primary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 저장된 코드 행

    @ViewBuilder
    private func savedRow(_ saved: SavedChord) -> some View {
        let isThisPlaying = playingID == saved.id && player.isPlaying

        HStack(spacing: 14) {
            // 타입 아이콘
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentGold.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: saved.type.icon)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.accentGold)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(saved.name)
                    .font(.body.bold())

                HStack(spacing: 6) {
                    Text(saved.type.label)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if saved.type == .progression && !saved.progressionChords.isEmpty {
                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(saved.progressionChords.prefix(4).joined(separator: " → "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    if !saved.memo.isEmpty {
                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(saved.memo)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            // 재생 버튼
            Button {
                if isThisPlaying {
                    player.stop()
                    playingID = nil
                } else {
                    playingID = saved.id
                    playSaved(saved)
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(isThisPlaying ? Color(.systemGray3) : Color.accentGold)
                        .frame(width: 34, height: 34)
                    if isThisPlaying {
                        ProgressView().scaleEffect(0.65).tint(.white)
                    } else {
                        Image(systemName: saved.type == .progression ? "play.fill" : "play.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(player.isPlaying && !isThisPlaying)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    // MARK: - 재생 디스패치

    private func playSaved(_ saved: SavedChord) {
        switch saved.type {
        case .chord:
            player.play(root: saved.root, quality: saved.quality)

        case .progression:
            guard !saved.progressionChords.isEmpty else { return }
            player.playProgression(saved.progressionChords)

        case .slash:
            // "C/E", "Am/C" 형태 → "/" 앞부분만 재생
            let chordPart = saved.name.components(separatedBy: "/").first?
                .trimmingCharacters(in: .whitespaces) ?? saved.name
            let notes = ChordAnalyzer.noteNames
            if chordPart.count >= 2, notes.contains(String(chordPart.prefix(2))) {
                player.play(root: String(chordPart.prefix(2)), quality: String(chordPart.dropFirst(2)))
            } else if !chordPart.isEmpty {
                player.play(root: String(chordPart.prefix(1)), quality: String(chordPart.dropFirst(1)))
            }
        }
    }

    // MARK: - 빈 상태

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "star.slash")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text("저장된 코드가 없습니다")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("코드표, 분수 코드, 추천 진행에서\n⭐ 버튼으로 저장하세요")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
    }

    // MARK: - 삭제

    private func delete(at offsets: IndexSet, from list: [SavedChord]) {
        for index in offsets {
            modelContext.delete(list[index])
        }
    }
}

// MARK: - 저장 버튼 Helper View

/// 코드표/분수코드/추천진행 각 항목에 붙이는 ⭐ 저장 버튼
struct SaveChordButton: View {
    let saved: SavedChord
    let onSave: () -> Void
    let onRemove: () -> Void

    var body: some View {
        Button {
            // 이미 존재하면 toggle 삭제는 상위에서 처리
            onSave()
        } label: {
            Image(systemName: "star.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color.accentGold)
        }
        .buttonStyle(.plain)
    }
}
