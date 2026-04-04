//
//  ChordTabView.swift
//  Musicon
//
//  코드 전용 탭.
//  코드표 (기타 다이어그램 브라우저) / 추천 진행 두 섹션으로 구성.
//  iPhone: 세그먼트 피커 / iPad: 사이드바 + 2컬럼 레이아웃.
//

import SwiftUI
import SwiftData

// MARK: - InstrumentMode

enum InstrumentMode: String, CaseIterable {
    case guitar = "기타"
    case piano  = "피아노"
}

// MARK: - AccidentalMode

enum AccidentalMode: String, CaseIterable {
    case flat  = "♭"
    case sharp = "♯"

    var roots: [String] {
        switch self {
        case .flat:  return ["C","Db","D","Eb","E","F","Gb","G","Ab","A","Bb","B"]
        case .sharp: return ["C","C#","D","D#","E","F","F#","G","G#","A","A#","B"]
        }
    }

    /// 반대 모드로 전환할 때 이명동음 매핑
    var enharmonicMap: [String: String] {
        switch self {
        case .sharp: return ["Db":"C#","Eb":"D#","Gb":"F#","Ab":"G#","Bb":"A#"]
        case .flat:  return ["C#":"Db","D#":"Eb","F#":"Gb","G#":"Ab","A#":"Bb"]
        }
    }
}

// MARK: - ChordSaveInfo (저장 시트 전달용 값 타입)

struct ChordSaveInfo: Identifiable {
    let id = UUID()
    let type: SavedChordType
    let name: String
    let root: String
    let quality: String
    let progressionKey: String
    let progressionName: String
    let progressionChords: [String]

    /// 기타/피아노 코드용
    init(root: String, quality: String) {
        self.type = .chord
        self.name = root + quality
        self.root = root
        self.quality = quality
        self.progressionKey = ""
        self.progressionName = ""
        self.progressionChords = []
    }

    /// 분수 코드용
    init(slashKey: String) {
        self.type = .slash
        self.name = slashKey
        self.root = slashKey
        self.quality = ""
        self.progressionKey = ""
        self.progressionName = ""
        self.progressionChords = []
    }

    /// 추천 진행용
    init(progressionName: String, key: String, chords: [String]) {
        self.type = .progression
        self.name = "\(progressionName) (\(key))"
        self.root = ""
        self.quality = ""
        self.progressionKey = key
        self.progressionName = progressionName
        self.progressionChords = chords
    }
}

// MARK: - ChordSaveSheet

struct ChordSaveSheet: View {
    let info: ChordSaveInfo

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var savedChords: [SavedChord]

    @State private var memo: String = ""

    private var existingSaved: SavedChord? {
        savedChords.first { $0.name == info.name && $0.type == info.type }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // 코드 미리보기
                VStack(spacing: 6) {
                    Text(info.name)
                        .font(.title.bold())
                        .foregroundStyle(Color.accentGold)
                    Label(info.type.label, systemImage: info.type.icon)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if info.type == .progression && !info.progressionChords.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(Array(info.progressionChords.enumerated()), id: \.offset) { i, chord in
                                    if i > 0 {
                                        Image(systemName: "arrow.right")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(chord)
                                        .font(.callout.bold())
                                        .foregroundStyle(Color.accentGold)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(Color.accentGold.opacity(0.12))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.top, 8)

                // 메모 입력
                VStack(alignment: .leading, spacing: 6) {
                    Text("메모 (선택)")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    TextField("예: 쉬운 코드, 자주 쓰는 진행...", text: $memo)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Spacer()

                // 저장 / 삭제 버튼
                if existingSaved != nil {
                    Button(role: .destructive) {
                        if let saved = existingSaved { modelContext.delete(saved) }
                        dismiss()
                    } label: {
                        Label("저장 해제", systemImage: "star.slash")
                            .font(.body.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                } else {
                    Button {
                        let saved = SavedChord(
                            type: info.type,
                            name: info.name,
                            root: info.root,
                            quality: info.quality,
                            progressionKey: info.progressionKey,
                            progressionName: info.progressionName,
                            progressionChords: info.progressionChords,
                            memo: memo
                        )
                        modelContext.insert(saved)
                        dismiss()
                    } label: {
                        Label("저장하기", systemImage: "star.fill")
                            .font(.body.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.accentGold)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
            .navigationTitle("코드 저장")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { dismiss() }
                }
            }
        }
        .presentationDetents([.fraction(0.5)])
        .presentationDragIndicator(.visible)
        .onAppear {
            memo = existingSaved?.memo ?? ""
        }
    }
}

// MARK: - ChordTabView

struct ChordTabView: View {
    @State private var selectedSegment: ChordTabSegment = .chordBook

    enum ChordTabSegment: CaseIterable {
        case chordBook
        case slashChords
        case progressions
        case saved

        var title: String {
            switch self {
            case .chordBook:    return "코드표"
            case .slashChords:  return "분수 코드"
            case .progressions: return "추천 진행"
            case .saved:        return "저장된 코드"
            }
        }

        var icon: String {
            switch self {
            case .chordBook:    return "guitars"
            case .slashChords:  return "divide"
            case .progressions: return "music.note.list"
            case .saved:        return "star.fill"
            }
        }
    }

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
    }

    // MARK: - iPhone Layout

    @ViewBuilder
    private var iPhoneLayout: some View {
        VStack(spacing: 0) {
            Picker("", selection: $selectedSegment) {
                ForEach(ChordTabSegment.allCases, id: \.self) { seg in
                    Text(seg.title).tag(seg)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            switch selectedSegment {
            case .chordBook:
                ChordBookView()
            case .slashChords:
                SlashChordView()
            case .progressions:
                ChordProgressionsView()
            case .saved:
                SavedChordsView()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - iPad Layout

    @ViewBuilder
    private var iPadLayout: some View {
        HStack(spacing: 0) {
            // 왼쪽 사이드바 내비게이션
            VStack(alignment: .leading, spacing: 0) {
                Text("카테고리")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 8)

                ForEach(ChordTabSegment.allCases, id: \.self) { seg in
                    Button {
                        selectedSegment = seg
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: seg.icon)
                                .font(.body)
                                .frame(width: 22, alignment: .center)
                                .foregroundStyle(selectedSegment == seg ? Color.accentGold : .secondary)
                            Text(seg.title)
                                .font(.body)
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(selectedSegment == seg ? Color.accentGold.opacity(0.12) : Color.clear)
                        )
                        .foregroundStyle(selectedSegment == seg ? Color.accentGold : .primary)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 8)
                }

                Spacer()
            }
            .frame(width: 200)
            .background(Color(.secondarySystemBackground))

            Divider()

            // 오른쪽 콘텐츠 영역
            Group {
                switch selectedSegment {
                case .chordBook:
                    ChordBookView(isIPad: true)
                case .slashChords:
                    SlashChordView(isIPad: true)
                case .progressions:
                    ChordProgressionsView(isIPad: true)
                case .saved:
                    SavedChordsView(isIPad: true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - ChordBookView (기타 코드표 브라우저)

struct ChordBookView: View {
    var isIPad: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Query private var savedChords: [SavedChord]
    @State private var saveInfo: ChordSaveInfo? = nil
    @State private var accidentalMode: AccidentalMode = .flat

    private var displayRoots: [String] { accidentalMode.roots }

    private let basicQualities: [(raw: String, display: String)] = [
        ("",     "Major"),
        ("m",    "minor"),
        ("7",    "7"),
        ("m7",   "m7"),
        ("maj7", "maj7"),
        ("dim",  "dim"),
        ("aug",  "aug"),
        ("sus4", "sus4"),
        ("sus2", "sus2"),
        ("m7b5", "m7♭5"),
        ("dim7", "dim7"),
    ]

    private let advancedQualities: [(raw: String, display: String)] = [
        ("mM7",   "mM7"),
        ("add9",  "add9"),
        ("6",     "6"),
        ("m6",    "m6"),
        ("9",     "9"),
        ("maj9",  "maj9"),
        ("m9",    "m9"),
        ("7sus4", "7sus4"),
        ("7b9",   "7♭9"),
        ("7#9",   "7♯9"),
        ("13",    "13"),
    ]

    @State private var selectedRoot: String = "C"
    @State private var selectedQuality: String = ""
    @State private var showAdvanced: Bool = false

    private var allQualities: [(raw: String, display: String)] {
        showAdvanced ? basicQualities + advancedQualities : basicQualities
    }

    private var chordName: String { selectedRoot + selectedQuality }
    private var voicings: [GuitarChordVoicing] {
        GuitarChordDatabase.voicings(root: selectedRoot, quality: selectedQuality)
    }

    var body: some View {
        if isIPad {
            iPadBody
        } else {
            iPhoneBody
        }
    }

    // MARK: iPhone Body (기존 레이아웃)

    private var iPhoneBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // 루트음 선택 — 6컬럼 2행 그리드
                VStack(alignment: .leading, spacing: 8) {
                    rootSectionHeader

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6),
                        spacing: 6
                    ) {
                        ForEach(displayRoots, id: \.self) { root in
                            rootButton(root)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                // 퀄리티 선택 — 어댑티브 그리드 (2행 내외)
                VStack(alignment: .leading, spacing: 8) {
                    qualitySectionHeader
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 62), spacing: 6)],
                        spacing: 6
                    ) {
                        ForEach(allQualities, id: \.raw) { quality in
                            qualityButton(quality)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                Divider()
                    .padding(.horizontal, 16)

                // 코드명 + 저장 버튼
                HStack {
                    Text(chordName)
                        .font(.title2.bold())
                        .foregroundStyle(Color.accentGold)
                    Spacer()
                    saveStarButton
                }
                .padding(.horizontal, 16)

                // 기타 + 피아노 다이어그램
                chordDiagramSection(useGrid: false)

                Spacer(minLength: 40)
            }
            .padding(.top, 12)
        }
        .sheet(item: $saveInfo) { info in
            ChordSaveSheet(info: info)
        }
    }

    // MARK: iPad Body (2컬럼 레이아웃)

    private var iPadBody: some View {
        HStack(spacing: 0) {
            // 왼쪽: 셀렉터 패널 (고정)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // 루트음 — 그리드
                    VStack(alignment: .leading, spacing: 8) {
                        rootSectionHeader

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4),
                            spacing: 6
                        ) {
                            ForEach(displayRoots, id: \.self) { root in
                                rootButton(root)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    Divider().padding(.horizontal, 16)

                    // 퀄리티 — 그리드
                    VStack(alignment: .leading, spacing: 8) {
                        qualitySectionHeader
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3),
                            spacing: 6
                        ) {
                            ForEach(allQualities, id: \.raw) { quality in
                                qualityButton(quality)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 16)
            }
            .frame(width: 280)
            .background(Color(.tertiarySystemBackground))

            Divider()

            // 오른쪽: 다이어그램 그리드
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(chordName)
                            .font(.largeTitle.bold())
                            .foregroundStyle(Color.accentGold)
                        Spacer()
                        saveStarButton
                    }
                    .padding(.horizontal, 20)

                    chordDiagramSection(useGrid: true)

                    Spacer(minLength: 40)
                }
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $saveInfo) { info in
            ChordSaveSheet(info: info)
        }
    }

    // MARK: - Shared Components

    /// 루트음 섹션 헤더 (♭/♯ 토글 포함)
    @ViewBuilder
    private var rootSectionHeader: some View {
        HStack {
            Text("루트음")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            Spacer()
            HStack(spacing: 3) {
                ForEach(AccidentalMode.allCases, id: \.self) { mode in
                    let isSelected = accidentalMode == mode
                    Button {
                        guard accidentalMode != mode else { return }
                        // 이명동음 자동 전환 (예: Gb → F#)
                        selectedRoot = mode.enharmonicMap[selectedRoot] ?? selectedRoot
                        accidentalMode = mode
                    } label: {
                        Text(mode.rawValue)
                            .font(.callout.bold())
                            .frame(width: 34, height: 26)
                            .foregroundStyle(isSelected ? .white : .secondary)
                            .background(isSelected ? Color.accentGold : Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    /// 저장 별 버튼
    private var saveStarButton: some View {
        let isSaved = savedChords.contains(where: { $0.name == chordName && $0.type == .chord })
        return Button {
            saveInfo = ChordSaveInfo(root: selectedRoot, quality: selectedQuality)
        } label: {
            Image(systemName: isSaved ? "star.fill" : "star")
                .font(.system(size: 18))
                .foregroundStyle(isSaved ? Color.accentGold : .secondary)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func rootButton(_ root: String) -> some View {
        Button {
            selectedRoot = root
        } label: {
            Text(root)
                .font(.callout.bold())
                .frame(minWidth: 44)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .foregroundStyle(selectedRoot == root ? .white : .primary)
                .background(selectedRoot == root ? Color.accentGold : Color(.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var qualitySectionHeader: some View {
        HStack {
            Text("종류")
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
                    Text("심화")
                        .font(.caption.bold())
                    Image(systemName: showAdvanced ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(showAdvanced ? Color.accentGold : .secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(showAdvanced ? Color.accentGold.opacity(0.12) : Color(.systemGray6))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private func qualityButton(_ quality: (raw: String, display: String)) -> some View {
        Button {
            selectedQuality = quality.raw
        } label: {
            Text(quality.display)
                .font(.callout.bold())
                .frame(minWidth: 52, maxWidth: .infinity)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .foregroundStyle(selectedQuality == quality.raw ? .white : .primary)
                .background(selectedQuality == quality.raw ? Color.accentGold : Color(.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    // 기타 / 피아노를 별도 행으로 표시
    @ViewBuilder
    private func chordDiagramSection(useGrid: Bool) -> some View {
        let hPad: CGFloat = useGrid ? 20 : 16

        VStack(alignment: .leading, spacing: 16) {
            // 기타 행
            VStack(alignment: .leading, spacing: 8) {
                Text("기타")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, hPad)

                if useGrid {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 16)], spacing: 16) {
                        ForEach(Array(voicings.enumerated()), id: \.offset) { index, voicing in
                            diagramCard(voicing: voicing, index: index)
                        }
                    }
                    .padding(.horizontal, hPad)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 12) {
                            if voicings.isEmpty {
                                Text("등록된 운지법이 없습니다")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .frame(height: 80, alignment: .center)
                            } else {
                                ForEach(Array(voicings.enumerated()), id: \.offset) { index, voicing in
                                    diagramCard(voicing: voicing, index: index)
                                }
                            }
                        }
                        .padding(.horizontal, hPad)
                        .padding(.vertical, 4)
                    }
                }
            }

            Divider().padding(.horizontal, hPad)

            // 피아노 행
            VStack(alignment: .leading, spacing: 8) {
                Text("피아노")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, hPad)

                ScrollView(.horizontal, showsIndicators: false) {
                    pianoCard
                        .padding(.horizontal, hPad)
                        .padding(.vertical, 4)
                }
            }
        }
    }

    @ViewBuilder
    private var pianoCard: some View {
        PianoCardButton(root: selectedRoot, quality: selectedQuality, chordName: chordName)
    }

    @ViewBuilder
    private func diagramCard(voicing: GuitarChordVoicing, index: Int) -> some View {
        DiagramCardButton(voicing: voicing, chordName: chordName, label: "포지션 \(index + 1)")
    }
}

// MARK: - DiagramCardButton (탭 시 기타 소리 재생 + 피드백)

struct DiagramCardButton: View {
    let voicing: GuitarChordVoicing
    let chordName: String
    let label: String

    @State private var isPressed = false

    var body: some View {
        VStack(spacing: 6) {
            GuitarChordDiagramView(voicing: voicing, chordName: chordName)
                .padding(8)
                .frame(minHeight: 98)
                .background(isPressed ? Color.accentGold.opacity(0.15) : Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .animation(.easeOut(duration: 0.15), value: isPressed)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(width: 119)
        .contentShape(Rectangle())
        .onTapGesture {
            isPressed = true
            GuitarChordPlayer.shared.playVoicing(voicing)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                isPressed = false
            }
        }
    }
}

// MARK: - PianoCardButton (탭 시 피아노 소리 재생 + 피드백)

struct PianoCardButton: View {
    let root: String
    let quality: String
    let chordName: String

    @State private var isPressed = false
    @State private var player = ChordSoundPlayer.shared

    var body: some View {
        VStack(spacing: 6) {
            PianoChordDiagramView(
                root: root, quality: quality, chordName: chordName,
                canvasSize: CGSize(width: 90, height: 54)
            )
            .padding(8)
            .frame(minHeight: 98)
            .background(isPressed ? Color.accentGold.opacity(0.15) : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .animation(.easeOut(duration: 0.15), value: isPressed)
            Text("피아노")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(width: 119)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !player.isPlaying else { return }
            isPressed = true
            player.play(root: root, quality: quality)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                isPressed = false
            }
        }
    }
}

// MARK: - ChordProgressionsView (추천 코드 진행)

struct ChordProgressionsView: View {
    var isIPad: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Query private var savedChords: [SavedChord]
    @State private var saveInfo: ChordSaveInfo? = nil

    @State private var selectedKey: String = "C"

    private let popularKeys = [
        "C", "G", "D", "A", "E", "F", "Bb", "Eb",
        "Am", "Em", "Dm", "Bm", "Cm", "Gm"
    ]

    private var diatonicChords: [DiatonicChord] {
        KeyChordRecommender.diatonicChords(forKey: selectedKey)
    }

    private var recommendedProgressions: [(progression: CommonProgression, chords: [String])] {
        KeyChordRecommender.progressions(forKey: selectedKey)
    }

    var body: some View {
        Group {
            if isIPad {
                iPadBody
            } else {
                iPhoneBody
            }
        }
        .sheet(item: $saveInfo) { info in
            ChordSaveSheet(info: info)
        }
    }

    // MARK: iPhone Body (기존 레이아웃)

    private var iPhoneBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                keyPickerSection(horizontal: true)
                Divider().padding(.horizontal, 16)
                diatonicSection
                Divider().padding(.horizontal, 16)
                progressionListSection
                Spacer(minLength: 40)
            }
            .padding(.top, 12)
        }
    }

    // MARK: iPad Body (2컬럼 레이아웃)

    private var iPadBody: some View {
        HStack(alignment: .top, spacing: 0) {
            // 왼쪽: 조표 선택 + 다이어토닉 코드
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    keyPickerSection(horizontal: false)
                    Divider().padding(.horizontal, 16)
                    diatonicSection
                }
                .padding(.vertical, 16)
            }
            .frame(width: 360)
            .background(Color(.tertiarySystemBackground))

            Divider()

            // 오른쪽: 추천 코드 진행
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    progressionListSection
                    Spacer(minLength: 40)
                }
                .padding(.vertical, 16)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Shared Sections

    @ViewBuilder
    private func keyPickerSection(horizontal: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("조표 선택")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)

            if horizontal {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(popularKeys, id: \.self) { key in
                            keyButton(key)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            } else {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5),
                    spacing: 6
                ) {
                    ForEach(popularKeys, id: \.self) { key in
                        keyButton(key)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private func keyButton(_ key: String) -> some View {
        Button {
            selectedKey = key
        } label: {
            Text(key)
                .font(.callout.bold())
                .frame(minWidth: 44, maxWidth: .infinity)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .foregroundStyle(selectedKey == key ? .white : .primary)
                .background(selectedKey == key ? Color.accentGold : Color(.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var diatonicSection: some View {
        if !diatonicChords.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(selectedKey) 조 다이어토닉 코드")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4),
                    spacing: 8
                ) {
                    ForEach(diatonicChords) { diatonic in
                        diatonicCard(diatonic)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    @ViewBuilder
    private func diatonicCard(_ diatonic: DiatonicChord) -> some View {
        VStack(spacing: 5) {
            Text(diatonic.degree)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.secondary)

            Divider()

            VStack(spacing: 1) {
                Text(diatonic.triad)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color.accentGold)
                Text(diatonic.triadLabel)
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            VStack(spacing: 1) {
                Text(diatonic.seventh)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 3)
                    .background(Color.accentGold.opacity(0.8))
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                Text(diatonic.seventhLabel)
                    .font(.system(size: 7))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(Color.accentGold.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentGold.opacity(0.2), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var progressionListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("추천 코드 진행")
                .font(.subheadline.bold())
                .padding(.horizontal, 16)

            if recommendedProgressions.isEmpty {
                Text("해당 조표의 추천 진행이 없습니다")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ForEach(recommendedProgressions, id: \.progression.id) { item in
                    let savedName = "\(item.progression.name) (\(selectedKey))"
                    let isSaved = savedChords.contains(where: { $0.name == savedName && $0.type == .progression })
                    ProgressionCard(
                        name: item.progression.name,
                        degreePattern: item.progression.degreePattern,
                        chords: item.chords,
                        isSaved: isSaved,
                        onSave: {
                            saveInfo = ChordSaveInfo(
                                progressionName: item.progression.name,
                                key: selectedKey,
                                chords: item.chords
                            )
                        }
                    )
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}

// MARK: - ProgressionCard

struct ProgressionCard: View {
    let name: String
    let degreePattern: String
    let chords: [String]
    var isSaved: Bool = false
    var onSave: (() -> Void)? = nil

    @State private var isPlayingProgression = false
    @State private var playingIndex: Int? = nil
    @State private var progressionTask: Task<Void, Never>? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(name)
                    .font(.callout.bold())
                Spacer()
                Text(degreePattern)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                // 순차 재생 버튼
                Button {
                    toggleProgressionPlay()
                } label: {
                    Image(systemName: isPlayingProgression ? "stop.circle.fill" : "play.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(isPlayingProgression ? Color.red : Color.accentGold)
                }
                .buttonStyle(.plain)

                if let onSave {
                    Button(action: onSave) {
                        Image(systemName: isSaved ? "star.fill" : "star")
                            .font(.system(size: 14))
                            .foregroundStyle(isSaved ? Color.accentGold : .secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(chords.enumerated()), id: \.offset) { index, chord in
                        if index > 0 {
                            Image(systemName: "arrow.right")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Text(chord)
                            .font(.callout.bold())
                            .foregroundStyle(playingIndex == index ? .white : Color.accentGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(playingIndex == index ? Color.accentGold : Color.accentGold.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.accentGold.opacity(0.3), lineWidth: 1)
                            )
                            .animation(.easeInOut(duration: 0.15), value: playingIndex)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onDisappear { stopProgressionPlay() }
    }

    // MARK: - 순차 재생 로직

    private func toggleProgressionPlay() {
        if isPlayingProgression {
            stopProgressionPlay()
        } else {
            startProgressionPlay()
        }
    }

    private func startProgressionPlay() {
        isPlayingProgression = true
        let chordList = chords
        progressionTask = Task { @MainActor in
            for (index, chord) in chordList.enumerated() {
                guard !Task.isCancelled else { break }
                playingIndex = index
                let parsed = Self.parseChord(chord)
                ChordSoundPlayer.shared.playForced(root: parsed.root, quality: parsed.quality)
                try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5초
            }
            playingIndex = nil
            isPlayingProgression = false
        }
    }

    private func stopProgressionPlay() {
        progressionTask?.cancel()
        progressionTask = nil
        ChordSoundPlayer.shared.stop()
        playingIndex = nil
        isPlayingProgression = false
    }

    /// 코드명을 루트 + 변주로 파싱 (예: "Am7" → ("A", "m7"), "Gmaj7" → ("G", "maj7"))
    private static func parseChord(_ chord: String) -> (root: String, quality: String) {
        var root = String(chord.prefix(1))
        var rest = String(chord.dropFirst(1))
        if let first = rest.first, first == "#" || first == "b" {
            root.append(first)
            rest = String(rest.dropFirst(1))
        }
        return (root: root, quality: rest)
    }
}

// MARK: - SlashChordView (분수 코드 브라우저)

struct SlashChordView: View {
    var isIPad: Bool = false

    @Environment(\.modelContext) private var modelContext
    @Query private var savedChords: [SavedChord]
    @State private var saveInfo: ChordSaveInfo? = nil

    // MARK: - 데이터 모델
    struct SlashEntry: Identifiable {
        let id = UUID()
        let key: String
        let category: Category

        enum Category: String, CaseIterable {
            case first  = "1전위 (3음 베이스)"
            case second = "2전위 (5음 베이스)"
            case pedal  = "페달 베이스"
        }
    }

    private let entries: [SlashEntry] = [
        // 1전위
        .init(key: "G/B",   category: .first),
        .init(key: "D/F#",  category: .first),
        .init(key: "C/E",   category: .first),
        .init(key: "F/A",   category: .first),
        .init(key: "Am/E",  category: .first),
        .init(key: "Em/B",  category: .first),
        .init(key: "Dm/F",  category: .first),
        .init(key: "A/C#",  category: .first),
        .init(key: "Bm/F#", category: .first),
        .init(key: "E/G#",  category: .first),
        // 2전위
        .init(key: "C/G",   category: .second),
        .init(key: "D/A",   category: .second),
        .init(key: "G/D",   category: .second),
        .init(key: "F/C",   category: .second),
        .init(key: "Am/C",  category: .second),
        .init(key: "Bm/A",  category: .second),
        .init(key: "Bb/D",  category: .second),
        // 페달 베이스
        .init(key: "Am/G",  category: .pedal),
        .init(key: "G/F#",  category: .pedal),
        .init(key: "Em/G",  category: .pedal),
    ]

    @State private var selectedKey: String = "G/B"

    private var selectedVoicings: [GuitarChordVoicing] {
        GuitarChordDatabase.slashVoicings(key: selectedKey)
    }

    var body: some View {
        Group {
            if isIPad {
                iPadBody
            } else {
                iPhoneBody
            }
        }
        .sheet(item: $saveInfo) { info in
            ChordSaveSheet(info: info)
        }
    }

    // MARK: - iPhone Body

    private var iPhoneBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                chordListPanel
                Divider().padding(.horizontal, 16)
                diagramPanel(useGrid: false)
                Spacer(minLength: 40)
            }
            .padding(.top, 12)
        }
    }

    // MARK: - iPad Body

    private var iPadBody: some View {
        HStack(spacing: 0) {
            // 왼쪽: 분수 코드 목록
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    chordListPanel
                }
                .padding(.vertical, 16)
            }
            .frame(width: 280)
            .background(Color(.tertiarySystemBackground))

            Divider()

            // 오른쪽: 다이어그램
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    diagramPanel(useGrid: true)
                    Spacer(minLength: 40)
                }
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Chord List Panel (카테고리별)

    @ViewBuilder
    private var chordListPanel: some View {
        ForEach(SlashEntry.Category.allCases, id: \.self) { cat in
            let catEntries = entries.filter { $0.category == cat }
            VStack(alignment: .leading, spacing: 8) {
                Text(cat.rawValue)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4),
                    spacing: 6
                ) {
                    ForEach(catEntries) { entry in
                        Button {
                            selectedKey = entry.key
                        } label: {
                            Text(entry.key)
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .foregroundStyle(selectedKey == entry.key ? .white : .primary)
                                .background(selectedKey == entry.key ? Color.accentGold : Color(.systemGray5))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(selectedKey == entry.key ? Color.clear : Color(.systemGray4), lineWidth: 0.5)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - Diagram Panel

    @ViewBuilder
    private func diagramPanel(useGrid: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(selectedKey)
                        .font(.title2.bold())
                        .foregroundStyle(Color.accentGold)
                    Text(categoryLabel(for: selectedKey))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                let isSaved = savedChords.contains(where: { $0.name == selectedKey && $0.type == .slash })
                Button {
                    saveInfo = ChordSaveInfo(slashKey: selectedKey)
                } label: {
                    Image(systemName: isSaved ? "star.fill" : "star")
                        .font(.system(size: 18))
                        .foregroundStyle(isSaved ? Color.accentGold : .secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)

            let parts = selectedKey.components(separatedBy: "/")
            let chordPart = parts.first ?? selectedKey
            let bassNote = parts.count > 1 ? parts[1] : nil
            let chordRoot = slashParseRoot(chordPart)
            let chordQuality = String(chordPart.dropFirst(chordRoot.count))
            let hPad: CGFloat = useGrid ? 20 : 16

            VStack(alignment: .leading, spacing: 16) {
                // 기타 행
                VStack(alignment: .leading, spacing: 8) {
                    Text("기타")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, hPad)

                    if useGrid {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 16)], spacing: 16) {
                            ForEach(Array(selectedVoicings.enumerated()), id: \.offset) { index, voicing in
                                diagramCard(voicing: voicing, index: index)
                            }
                        }
                        .padding(.horizontal, hPad)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 12) {
                                if selectedVoicings.isEmpty {
                                    Text("등록된 운지법이 없습니다")
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                        .frame(height: 80, alignment: .center)
                                } else {
                                    ForEach(Array(selectedVoicings.enumerated()), id: \.offset) { index, voicing in
                                        diagramCard(voicing: voicing, index: index)
                                    }
                                }
                            }
                            .padding(.horizontal, hPad)
                            .padding(.vertical, 4)
                        }
                    }
                }

                Divider().padding(.horizontal, hPad)

                // 피아노 행
                VStack(alignment: .leading, spacing: 8) {
                    Text("피아노")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, hPad)

                    ScrollView(.horizontal, showsIndicators: false) {
                        VStack(spacing: 6) {
                            PianoChordDiagramView(root: chordRoot, quality: chordQuality,
                                                  chordName: selectedKey, rootOverride: bassNote)
                                .padding(8)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .padding(.horizontal, hPad)
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    /// 슬래시 코드 문자열에서 루트음 파싱 (예: "Am" → "A", "Bm" → "B", "Bb" → "Bb")
    private func slashParseRoot(_ chord: String) -> String {
        var root = ""
        for (i, c) in chord.enumerated() {
            if i == 0 { root.append(c); continue }
            if c == "#" || c == "b" { root.append(c); continue }
            break
        }
        return root.isEmpty ? chord : root
    }

    @ViewBuilder
    private func diagramCard(voicing: GuitarChordVoicing, index: Int) -> some View {
        VStack(spacing: 6) {
            GuitarChordDiagramView(voicing: voicing, chordName: selectedKey)
                .padding(8)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            if selectedVoicings.count > 1 {
                Text("포지션 \(index + 1)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Helper

    private func categoryLabel(for key: String) -> String {
        guard let entry = entries.first(where: { $0.key == key }) else { return "" }
        return entry.category.rawValue
    }
}
