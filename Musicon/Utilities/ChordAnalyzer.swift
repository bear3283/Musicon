//
//  ChordAnalyzer.swift
//  Musicon
//
//  MusicMaker 프로젝트에서 이식 — 코드명 ↔ MIDI 피치 변환 유틸리티
//

import Foundation

// MARK: - Chord Quality

enum ChordQuality: String, CaseIterable {
    // Triads
    case major      = ""
    case minor      = "m"
    case diminished = "dim"
    case augmented  = "aug"
    case sus4       = "sus4"
    case sus2       = "sus2"

    // 7th Chords
    case dominant7       = "7"
    case major7          = "maj7"
    case minor7          = "m7"
    case halfDiminished  = "m7b5"
    case diminished7     = "dim7"
    case minorMajor7     = "mM7"

    var intervals: [Int] {
        switch self {
        case .major:            return [0, 4, 7]
        case .minor:            return [0, 3, 7]
        case .diminished:       return [0, 3, 6]
        case .augmented:        return [0, 4, 8]
        case .sus4:             return [0, 5, 7]
        case .sus2:             return [0, 2, 7]
        case .dominant7:        return [0, 4, 7, 10]
        case .major7:           return [0, 4, 7, 11]
        case .minor7:           return [0, 3, 7, 10]
        case .halfDiminished:   return [0, 3, 6, 10]
        case .diminished7:      return [0, 3, 6, 9]
        case .minorMajor7:      return [0, 3, 7, 11]
        }
    }

    /// UI에 표시할 이름
    var displayName: String {
        switch self {
        case .major:    return "Major"
        default:        return rawValue
        }
    }
}

// MARK: - Chord Analyzer

struct ChordAnalyzer {

    /// flat 기반 12음 (ChordAnalyzer 내부 표준)
    static let noteNames = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]

    /// sharp → flat 변환 맵 (Musicon 키 표기 호환용)
    static let sharpToFlat: [String: String] = [
        "C#": "Db", "D#": "Eb", "F#": "Gb", "G#": "Ab", "A#": "Bb"
    ]

    /// Musicon에서 사용하는 키 문자열을 noteNames 기반 flat 루트로 변환
    static func normalizedRoot(_ key: String) -> String {
        sharpToFlat[key] ?? (noteNames.contains(key) ? key : "C")
    }

    /// quality 문자열 → MIDI 인터벌 (옥타브 반영)
    /// 9음(9th)은 14반음, 13음(13th)은 21반음으로 실제 음역 위치 반영
    private static let intervalMap: [String: [Int]] = [
        // 기본 트라이어드
        "":      [0, 4, 7],
        "m":     [0, 3, 7],
        "dim":   [0, 3, 6],
        "aug":   [0, 4, 8],
        "sus4":  [0, 5, 7],
        "sus2":  [0, 2, 7],
        // 7화음
        "7":     [0, 4, 7, 10],
        "maj7":  [0, 4, 7, 11],
        "m7":    [0, 3, 7, 10],
        "m7b5":  [0, 3, 6, 10],
        "dim7":  [0, 3, 6, 9],
        "mM7":   [0, 3, 7, 11],
        // 확장 코드 (9음=14, 장6도=9, 13음=21)
        "add9":  [0, 4, 7, 14],
        "6":     [0, 4, 7, 9],
        "m6":    [0, 3, 7, 9],
        "9":     [0, 4, 7, 10, 14],
        "maj9":  [0, 4, 7, 11, 14],
        "m9":    [0, 3, 7, 10, 14],
        "7sus4": [0, 5, 7, 10],
        "7b9":   [0, 4, 7, 10, 13],
        "7#9":   [0, 4, 7, 10, 15],
        "13":    [0, 4, 7, 10, 14, 21],
    ]

    /// 코드명(e.g. "Am7", "Cmaj7")을 MIDI 피치 배열로 변환
    /// - Parameter baseOctave: 루트 음의 옥타브 (기본 3 → C3 = MIDI 48)
    static func midiPitches(from name: String, baseOctave: Int = 3) -> [Int] {
        guard !name.isEmpty else { return [] }

        var rootPC: Int?
        var qualityStr = ""

        // 2글자 루트 우선 (Db, Eb, Gb, Ab, Bb)
        if name.count >= 2, let idx = noteNames.firstIndex(of: String(name.prefix(2))) {
            rootPC = idx
            qualityStr = String(name.dropFirst(2))
        }
        // 1글자 루트 (C, D, E, F, G, A, B)
        if rootPC == nil, let idx = noteNames.firstIndex(of: String(name.prefix(1))) {
            rootPC = idx
            qualityStr = String(name.dropFirst(1))
        }

        guard let root = rootPC else { return [] }

        let intervals = intervalMap[qualityStr] ?? [0, 4, 7]
        let baseC = (baseOctave + 1) * 12  // C3 = MIDI 48
        return intervals.map { baseC + root + $0 }
    }
}
