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
        "":      [0, 4, 7],              // Major
        "m":     [0, 3, 7],              // minor
        "7":     [0, 4, 7, 10],          // 속7
        "m7":    [0, 3, 7, 10],          // minor 7
        "maj7":  [0, 4, 7, 11],          // major 7
        "dim":   [0, 3, 6],              // diminished
        "aug":   [0, 4, 8],              // augmented
        "sus4":  [0, 5, 7],              // sus4
        "sus2":  [0, 2, 7],              // sus2
        "m7b5":  [0, 3, 6, 10],          // half-diminished (m7♭5)
        "dim7":  [0, 3, 6, 9],           // diminished 7
        "mM7":   [0, 3, 7, 11],          // minor major 7
        // 확장 코드
        "add9":  [0, 4, 7, 2],           // add 9 (7음 없이 9음 추가)
        "6":     [0, 4, 7, 9],           // major 6
        "m6":    [0, 3, 7, 9],           // minor 6
        "9":     [0, 4, 7, 10, 2],       // dominant 9 (속7+9)
        "maj9":  [0, 4, 7, 11, 2],       // major 9 (maj7+9)
        "m9":    [0, 3, 7, 10, 2],       // minor 9 (m7+9)
        "7sus4": [0, 5, 7, 10],          // 7sus4
        "7b9":   [0, 4, 7, 10, 1],       // 7♭9 (재즈)
        "7#9":   [0, 4, 7, 10, 3],       // 7♯9 (헨드릭스)
        "13":    [0, 4, 7, 10, 2, 9],    // dominant 13
    ]

    // MARK: - Public API

    /// 코드를 구성하는 피치클래스 목록 반환 (0–11)
    static func pitchClasses(root: String, quality: String) -> [Int] {
        let rootPC = rootToPitchClass[root] ?? 0
        let intervals = intervalsByQuality[quality] ?? [0, 4, 7]
        return intervals.map { (rootPC + $0) % 12 }
    }
}
