//
//  ChordSharedTypes.swift
//  Musicon
//
//  ChordTabView에서 추출된 공유 타입 및 컴포넌트.
//  ChordPinDiagramSheet, FloatingChordPreviewView, SetlistChordPreviewSheet에서 참조.
//

import SwiftUI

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
            Text(LocalizedString.chordInstrumentPiano.localized)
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
