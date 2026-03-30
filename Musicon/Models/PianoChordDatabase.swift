//
//  PianoChordDatabase.swift
//  Musicon
//
//  피아노 코드 데이터베이스.
//  루트 → 피치클래스 + 퀄리티별 인터벌 → 눌러야 할 건반(피치클래스) 목록 반환.
//

import Foundation

struct PianoChordDatabase {

    // MARK: - 루트 → 피치클래스 (C=0 … B=11)

    static let rootToPitchClass: [String: Int] = [
        "C": 0, "C#": 1, "Db": 1,
        "D": 2, "D#": 3, "Eb": 3,
        "E": 4,
        "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8,
        "A": 9, "A#": 10, "Bb": 10,
        "B": 11,
    ]

    // MARK: - 퀄리티별 반음 인터벌

    private static let intervalsByQuality: [String: [Int]] = [
        "":     [0, 4, 7],           // Major
        "m":    [0, 3, 7],           // minor
        "7":    [0, 4, 7, 10],       // 속7
        "m7":   [0, 3, 7, 10],       // minor 7
        "maj7": [0, 4, 7, 11],       // major 7
        "dim":  [0, 3, 6],           // diminished
        "aug":  [0, 4, 8],           // augmented
        "sus4": [0, 5, 7],           // sus4
        "sus2": [0, 2, 7],           // sus2
        "m7b5": [0, 3, 6, 10],       // half-diminished (m7♭5)
        "dim7": [0, 3, 6, 9],        // diminished 7
        "mM7":  [0, 3, 7, 11],       // minor major 7
    ]

    // MARK: - Public API

    /// 코드를 구성하는 피치클래스 목록 반환 (0–11)
    static func pitchClasses(root: String, quality: String) -> [Int] {
        let rootPC = rootToPitchClass[root] ?? 0
        let intervals = intervalsByQuality[quality] ?? [0, 4, 7]
        return intervals.map { (rootPC + $0) % 12 }
    }
}
