//
//  SetlistChordPreviewSheet.swift
//  Musicon
//
//  콘티 상세화면 → 코드 미리보기 시트.
//  콘티에 포함된 곡들의 키를 탭해 해당 루트의 코드 다이어그램을 빠르게 확인.
//

import SwiftUI

struct SetlistChordPreviewSheet: View {

    let sortedItems: [SetlistItem]

    @State private var selectedRoot: String = "C"
    @State private var selectedQuality: String = ""
    @State private var showAdvanced: Bool = false
    @Environment(\.dismiss) private var dismiss

    private let basicQualities: [(raw: String, display: String)] = [
        ("",     "Major"), ("m",  "minor"), ("7",    "7"),
        ("m7",   "m7"),    ("maj7","maj7"), ("dim",  "dim"),
        ("aug",  "aug"),   ("sus4","sus4"), ("sus2", "sus2"),
        ("m7b5", "m7♭5"),  ("dim7","dim7"),
    ]
    private let advancedQualities: [(raw: String, display: String)] = [
        ("mM7","mM7"), ("add9","add9"), ("6","6"), ("m6","m6"),
        ("9","9"), ("maj9","maj9"), ("m9","m9"),
        ("7sus4","7sus4"), ("7b9","7♭9"), ("7#9","7♯9"), ("13","13"),
    ]
    private var allQualities: [(raw: String, display: String)] {
        showAdvanced ? basicQualities + advancedQualities : basicQualities
    }

    private var chordName: String { selectedRoot + selectedQuality }

    private var voicings: [GuitarChordVoicing] {
        GuitarChordDatabase.voicings(root: selectedRoot, quality: selectedQuality)
    }

    // 곡 키에서 루트음 파싱 (예: "Am" → "A", "Bb" → "Bb", "F#m" → "F#")
    private func rootFrom(key: String) -> String {
        guard let first = key.first else { return key }
        var root = String(first)
        if key.count > 1 {
            let second = key[key.index(key.startIndex, offsetBy: 1)]
            if second == "b" || second == "#" { root.append(second) }
        }
        return root
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // 1. 곡별 키 칩
                    songKeySection

                    Divider().padding(.horizontal, 16)

                    // 2. 코드 종류 선택
                    qualitySection

                    Divider().padding(.horizontal, 16)

                    // 3. 코드명
                    HStack {
                        Text(chordName.isEmpty ? "—" : chordName)
                            .font(.title2.bold())
                            .foregroundStyle(Color.accentGold)
                        Spacer()
                    }
                    .padding(.horizontal, 16)

                    // 4. 기타 다이어그램
                    guitarSection

                    Divider().padding(.horizontal, 16)

                    // 5. 피아노 다이어그램
                    pianoSection

                    Spacer(minLength: 32)
                }
                .padding(.top, 16)
            }
            .navigationTitle(LocalizedString.chordPreviewSheetTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.chordPreviewClose.localized) { dismiss() }
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - 곡별 키 섹션

    @ViewBuilder
    private var songKeySection: some View {
        let keyed = sortedItems.filter { $0.key != nil && !($0.key!.isEmpty) }
        if !keyed.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(LocalizedString.chordPreviewSongKey.localized)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(keyed) { item in
                            let root = rootFrom(key: item.key ?? "C")
                            Button {
                                selectedRoot = root
                                selectedQuality = ""
                            } label: {
                                VStack(spacing: 2) {
                                    Text(item.key ?? "")
                                        .font(.caption.bold())
                                        .foregroundStyle(selectedRoot == root ? .white : Color.accentGold)
                                    Text(item.title)
                                        .font(.system(size: 9))
                                        .foregroundStyle(selectedRoot == root ? .white.opacity(0.8) : .secondary)
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(selectedRoot == root ? Color.accentGold : Color.accentGold.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        } else {
            // 키 정보 없을 때 루트음 그리드
            VStack(alignment: .leading, spacing: 8) {
                Text(LocalizedString.chordPickerRoot.localized)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6),
                    spacing: 6
                ) {
                    ForEach(["C","Db","D","Eb","E","F","Gb","G","Ab","A","Bb","B"], id: \.self) { root in
                        Button {
                            selectedRoot = root
                        } label: {
                            Text(root)
                                .font(.callout.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .foregroundStyle(selectedRoot == root ? .white : .primary)
                                .background(selectedRoot == root ? Color.accentGold : Color(.systemGray5))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - 코드 종류 섹션

    @ViewBuilder
    private var qualitySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(LocalizedString.chordPreviewQualityLabel.localized)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.25)) {
                        showAdvanced.toggle()
                        if !showAdvanced && advancedQualities.map(\.raw).contains(selectedQuality) {
                            selectedQuality = ""
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(LocalizedString.chordPreviewAdvanced.localized)
                            .font(.caption.bold())
                        Image(systemName: showAdvanced ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(showAdvanced ? Color.accentGold : .secondary)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(showAdvanced ? Color.accentGold.opacity(0.12) : Color(.systemGray6))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 62), spacing: 6)],
                spacing: 6
            ) {
                ForEach(allQualities, id: \.raw) { q in
                    Button {
                        selectedQuality = q.raw
                    } label: {
                        Text(q.display)
                            .font(.callout.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .foregroundStyle(selectedQuality == q.raw ? .white : .primary)
                            .background(selectedQuality == q.raw ? Color.accentGold : Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - 기타 다이어그램

    @ViewBuilder
    private var guitarSection: some View {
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
                            DiagramCardButton(voicing: voicing, chordName: chordName,
                                              label: "포지션 \(idx + 1)")
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // MARK: - 피아노 다이어그램

    @ViewBuilder
    private var pianoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.chordInstrumentPiano.localized)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)

            PianoChordDiagramView(root: selectedRoot, quality: selectedQuality, chordName: chordName)
                .padding(8)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
        }
    }
}
