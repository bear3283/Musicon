//
//  ChordPickerSheet.swift
//  Musicon
//
//  코드 핀 배치 시 코드 선택 시트.
//  조표 기반 추천 → DB 검색 → 직접 입력 순서로 구성.
//

import SwiftUI

struct ChordPickerSheet: View {
    let songKey: String?
    var existingChords: [String] = []
    let onConfirm: ([String]) -> Void

    /// 코드 핀 배지 크기 배율. 새 핀의 기본값이자, 기존 핀을 탭해 들어온 경우 그 핀의 크기다.
    /// 섹션 핀은 악보 위 슬라이더로 즉시 조절되지만, 코드 핀은 편집 창구가 이 시트뿐이라
    /// 여기에 두고 대신 실물 배지 미리보기를 붙였다.
    @Binding var pinScale: Double

    @Environment(\.dismiss) private var dismiss
    @State private var selectedChords: [String]
    @State private var selectedRoot: String? = nil
    @State private var manualInput: String = ""
    @FocusState private var isInputFocused: Bool

    // 12음 루트
    private let roots = ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

    // 자주 쓰이는 퀄리티
    private let qualities: [(raw: String, display: String)] = [
        ("", "Major"),
        ("m", "minor"),
        ("7", "7"),
        ("m7", "m7"),
        ("maj7", "maj7"),
        ("dim", "dim"),
        ("aug", "aug"),
        ("sus4", "sus4"),
        ("sus2", "sus2"),
    ]

    init(
        songKey: String?,
        existingChords: [String] = [],
        pinScale: Binding<Double>,
        onConfirm: @escaping ([String]) -> Void
    ) {
        self.songKey = songKey
        self.existingChords = existingChords
        self._pinScale = pinScale
        self.onConfirm = onConfirm
        self._selectedChords = State(initialValue: existingChords)
    }

    var diatonicChords: [DiatonicChord] {
        guard let key = songKey, !key.isEmpty else { return [] }
        return KeyChordRecommender.diatonicChords(forKey: key)
    }

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - iPhone Layout

    private var iPhoneLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                selectedSection
                sizeSection
                if !diatonicChords.isEmpty { keyRecommendationSection }
                chordGridSection
                manualInputSection
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .navigationTitle(LocalizedString.chordPickerTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { sheetToolbar }
    }

    // MARK: - iPad Layout (2컬럼)

    private var iPadLayout: some View {
        HStack(alignment: .top, spacing: 0) {
            // 왼쪽: 추천 + 직접 선택
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !diatonicChords.isEmpty { keyRecommendationSection }
                    chordGridSection
                    manualInputSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .frame(maxWidth: .infinity)

            Divider()

            // 오른쪽: 선택된 코드 목록
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    selectedSection
                    sizeSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .frame(width: 260)
        }
        .navigationTitle(LocalizedString.chordPickerTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { sheetToolbar }
    }

    @ToolbarContentBuilder
    private var sheetToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(LocalizedString.actionCancel.localized) { dismiss() }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button(LocalizedString.chordPickerPlace.localized) {
                onConfirm(selectedChords)
                dismiss()
            }
            .fontWeight(.semibold)
            .foregroundStyle(selectedChords.isEmpty ? .secondary : Color.accentGold)
            .disabled(selectedChords.isEmpty)
        }
    }

    // MARK: - Selected Chords

    @ViewBuilder
    /// 크기 조절 + 실물 미리보기.
    /// 슬라이더 규격(0.6~2.0, 0.1 단계)은 섹션 핀과 동일하게 맞췄다 — 두 핀의 체감 크기가
    /// 따로 놀면 같은 악보 위에서 어색하다.
    private var sizeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.chordPinSize.localized)
                .font(.subheadline.bold())
                .foregroundStyle(.primary)

            // 악보 위에 얹히는 실제 배지를 그대로 보여준다.
            // 이 시트가 악보를 가리기 때문에, 미리보기가 없으면 크기를 가늠할 수 없다.
            HStack {
                Spacer()
                ChordPinBadgeView(
                    pin: ChordPin(
                        imageIndex: 0,
                        chords: selectedChords.isEmpty ? ["C", "G", "Am"] : selectedChords,
                        normalizedX: 0,
                        normalizedY: 0,
                        scale: pinScale
                    )
                )
                .opacity(selectedChords.isEmpty ? 0.45 : 1)
                .animation(.spring(response: 0.25), value: pinScale)
                Spacer()
            }
            .frame(height: 64)

            HStack(spacing: 12) {
                Image(systemName: "textformat.size.smaller")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $pinScale, in: 0.6...2.0, step: 0.1)
                    .tint(.brandAccent)
                Image(systemName: "textformat.size.larger")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var selectedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(LocalizedString.chordPickerSelected.localized)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Spacer()
                if !selectedChords.isEmpty {
                    Button(LocalizedString.chordPickerClearAll.localized) {
                        withAnimation(.spring(response: 0.25)) {
                            selectedChords.removeAll()
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.red.opacity(0.8))
                }
            }

            if selectedChords.isEmpty {
                Text(LocalizedString.chordPickerEmptyHint.localized)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                // 드래그로 순서 변경 가능한 가로 스크롤
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(selectedChords.enumerated()), id: \.offset) { index, chord in
                            HStack(spacing: 4) {
                                Text(chord)
                                    .font(.callout.bold())
                                    .foregroundStyle(.white)
                                Button {
                                    let i: Int = index
                                    withAnimation(.spring(response: 0.2)) {
                                        selectedChords.remove(at: i)
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.accentGold.opacity(0.85) as Color)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Key Recommendation

    @ViewBuilder
    private var keyRecommendationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "music.note")
                    .font(.subheadline)
                    .foregroundStyle(Color.accentGold)
                Text(LocalizedString.chordPickerKeyRecommend.localized(songKey ?? ""))
                    .font(.subheadline.bold())
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(diatonicChords) { diatonic in
                    VStack(spacing: 4) {
                        // 도수 표시
                        Text(diatonic.degree)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)

                        // 3화음 버튼
                        Button {
                            addChord(diatonic.triad)
                        } label: {
                            Text(diatonic.triad)
                                .font(.system(size: 12, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .foregroundStyle(Color.accentGold)
                                .background(Color.accentGold.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color.accentGold.opacity(0.3), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)

                        // 7화음 버튼
                        Button {
                            addChord(diatonic.seventh)
                        } label: {
                            Text(diatonic.seventh)
                                .font(.system(size: 11, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .foregroundStyle(.white)
                                .background(Color.accentGold.opacity(0.75))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 4)
                    .background(Color(.tertiarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Chord Grid

    @ViewBuilder
    private var chordGridSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(LocalizedString.chordPickerSelect.localized)
                .font(.subheadline.bold())

            // 루트 선택
            Text(LocalizedString.chordPickerRoot.localized)
                .font(.caption)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(roots, id: \.self) { root in
                    Button {
                        withAnimation(.spring(response: 0.2)) {
                            selectedRoot = selectedRoot == root ? nil : root
                        }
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

            // 퀄리티 선택 (루트 선택 후)
            if let root = selectedRoot {
                Text(LocalizedString.chordPickerQuality.localized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                    ForEach(qualities, id: \.raw) { quality in
                        let chordName = root + quality.raw
                        Button {
                            addChord(chordName)
                        } label: {
                            Text(quality.display)
                                .font(.callout.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .foregroundStyle(.primary)
                                .background(Color(.systemGray5))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Manual Input

    @ViewBuilder
    private var manualInputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(LocalizedString.chordPickerManual.localized)
                .font(.subheadline.bold())

            HStack(spacing: 8) {
                TextField(LocalizedString.chordPickerManualPlaceholder.localized, text: $manualInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($isInputFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        addManualChord()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                Button {
                    addManualChord()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(manualInput.isEmpty ? .secondary : Color.accentGold)
                }
                .buttonStyle(.plain)
                .disabled(manualInput.isEmpty)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

    private func addChord(_ chord: String) {
        let trimmed = chord.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        withAnimation(.spring(response: 0.2)) {
            selectedChords.append(trimmed)
        }
    }

    private func addManualChord() {
        let trimmed = manualInput.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        addChord(trimmed)
        manualInput = ""
    }
}
