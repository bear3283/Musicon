//
//  ChordPinDiagramSheet.swift
//  Musicon
//
//  악보 위 코드 핀 배지를 탭했을 때 하단에서 올라오는 코드 다이어그램 시트.
//  핀에 포함된 코드들을 칩으로 선택하고 기타·피아노 다이어그램과 소리를 확인.
//

import SwiftUI

struct ChordPinDiagramSheet: View {
    let pin: ChordPin
    @State private var selectedIndex: Int = 0
    @Environment(\.dismiss) private var dismiss

    private var selectedChord: String {
        guard pin.chords.indices.contains(selectedIndex) else { return "" }
        return pin.chords[selectedIndex]
    }

    /// "Am7" → (root: "A", quality: "m7")
    private func parseChord(_ name: String) -> (root: String, quality: String) {
        let notes = ChordAnalyzer.noteNames
        if name.count >= 2, notes.contains(String(name.prefix(2))) {
            return (root: String(name.prefix(2)), quality: String(name.dropFirst(2)))
        }
        if !name.isEmpty, notes.contains(String(name.prefix(1))) {
            return (root: String(name.prefix(1)), quality: String(name.dropFirst(1)))
        }
        return (root: name, quality: "")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // 코드 선택 칩 (2개 이상일 때)
                    if pin.chords.count > 1 {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(pin.chords.enumerated()), id: \.offset) { i, chord in
                                    Button {
                                        withAnimation(.spring(response: 0.2)) {
                                            selectedIndex = i
                                        }
                                    } label: {
                                        Text(chord)
                                            .font(.callout.bold())
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 8)
                                            .foregroundStyle(selectedIndex == i ? .white : Color.accentGold)
                                            .background(selectedIndex == i ? Color.accentGold : Color.accentGold.opacity(0.12))
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }

                    let (root, quality) = parseChord(selectedChord)
                    let voicings = GuitarChordDatabase.voicings(root: root, quality: quality)

                    // 코드명
                    HStack {
                        Text(selectedChord.isEmpty ? "—" : selectedChord)
                            .font(.title2.bold())
                            .foregroundStyle(Color.accentGold)
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    // 기타 다이어그램
                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedString.chordInstrumentGuitar.localized)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)

                        if voicings.isEmpty {
                            Text(LocalizedString.chordPreviewNoFingering.localized)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 16)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(alignment: .top, spacing: 12) {
                                    ForEach(Array(voicings.enumerated()), id: \.offset) { idx, voicing in
                                        DiagramCardButton(
                                            voicing: voicing,
                                            chordName: selectedChord,
                                            label: "포지션 \(idx + 1)"
                                        )
                                    }
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 4)
                            }
                        }
                    }

                    Divider().padding(.horizontal, 16)

                    // 피아노 다이어그램
                    VStack(alignment: .leading, spacing: 8) {
                        Text(LocalizedString.chordInstrumentPiano.localized)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)

                        PianoCardButton(root: root, quality: quality, chordName: selectedChord)
                            .padding(.horizontal, 16)
                    }

                    Spacer(minLength: 32)
                }
                .padding(.top, 16)
            }
            .navigationTitle(LocalizedString.chordDiagramTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.chordPreviewClose.localized) { dismiss() }
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
