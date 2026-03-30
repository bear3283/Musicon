//
//  KeyChordRecommender.swift
//  Musicon
//
//  조표(Key)에 따른 다이어토닉 코드 추천 엔진.
//  각 도수별 3화음 + 7화음을 모두 제공하여 화성학적 추천 지원.
//

import Foundation

// MARK: - Diatonic Chord

struct DiatonicChord: Identifiable {
    let id = UUID()

    /// 도수 기호 — "I", "ii", "iii", "IV", "V", "vi", "vii°"
    let degree: String

    /// 3화음 — "C", "Dm", "Em", "F", "G", "Am", "Bdim"
    let triad: String

    /// 7화음 — "Cmaj7", "Dm7", "Em7", "Fmaj7", "G7", "Am7", "Bm7b5"
    let seventh: String

    /// 3화음 퀄리티 한글 레이블
    let triadLabel: String

    /// 7화음 퀄리티 한글 레이블
    let seventhLabel: String

    // 하위 호환 — chord, qualityLabel
    var chord: String { triad }
    var qualityLabel: String { triadLabel }
}

// MARK: - Common Progression

struct CommonProgression: Identifiable {
    let id = UUID()
    let name: String
    let degreePattern: String
    /// 도수 인덱스 (0-based). useSevenths=true 면 7화음 사용
    let degrees: [Int]
    /// true면 진행에 7화음 사용 (재즈 등)
    let useSevenths: Bool
}

// MARK: - KeyChordRecommender

struct KeyChordRecommender {

    // 반음 크로마틱
    static let sharpNotes = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    static let flatNotes  = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]

    // 장조 반음 간격
    static let majorIntervals = [0, 2, 4, 5, 7, 9, 11]
    // 자연단조 반음 간격
    static let minorIntervals = [0, 2, 3, 5, 7, 8, 10]

    // ─── 장조 ─────────────────────────────────────────────────────────────────
    // 도수:          I     ii    iii   IV    V     vi    vii°
    static let majorTriadQ   = ["",   "m",  "m",  "",   "",   "m",  "dim"]
    static let majorSeventhQ = ["maj7","m7","m7","maj7","7",  "m7", "m7b5"]
    static let majorDegrees  = ["I",  "ii", "iii","IV", "V",  "vi", "vii°"]

    // ─── 자연단조 ─────────────────────────────────────────────────────────────
    // 도수:          i     ii°   III   iv    v     VI    VII
    static let minorTriadQ   = ["m",  "dim","",   "m",  "m",  "",   ""]
    static let minorSeventhQ = ["m7","m7b5","maj7","m7","m7","maj7","7"]
    static let minorDegrees  = ["i",  "ii°","III","iv", "v",  "VI", "VII"]

    // ─── 자주 쓰이는 진행 ─────────────────────────────────────────────────────
    static let commonProgressions: [CommonProgression] = [
        // 장조
        CommonProgression(name: "팝 진행",    degreePattern: "I - V - vi - IV",              degrees: [0,4,5,3],       useSevenths: false),
        CommonProgression(name: "기본 진행",  degreePattern: "I - IV - V - I",               degrees: [0,3,4,0],       useSevenths: false),
        CommonProgression(name: "50s 진행",   degreePattern: "I - vi - IV - V",              degrees: [0,5,3,4],       useSevenths: false),
        CommonProgression(name: "캐논 진행",  degreePattern: "I - V - vi - iii - IV - I - IV - V", degrees: [0,4,5,2,3,0,3,4], useSevenths: false),
        CommonProgression(name: "재즈 ii-V-I",degreePattern: "iim7 - V7 - Imaj7",            degrees: [1,4,0],         useSevenths: true),
        CommonProgression(name: "재즈 I-vi-ii-V",degreePattern: "Imaj7 - vim7 - iim7 - V7",  degrees: [0,5,1,4],       useSevenths: true),
        // 단조
        CommonProgression(name: "단조 팝",    degreePattern: "i - VII - VI - VII",           degrees: [0,6,5,6],       useSevenths: false),
        CommonProgression(name: "단조 기본",  degreePattern: "i - iv - v - i",               degrees: [0,3,4,0],       useSevenths: false),
        CommonProgression(name: "단조 재즈",  degreePattern: "im7 - ii°7 - IIImaj7 - im7",  degrees: [0,1,2,0],       useSevenths: true),
    ]

    // MARK: - Public API

    /// 조표에 따른 7개 다이어토닉 코드 반환 (3화음 + 7화음 포함)
    static func diatonicChords(forKey keyString: String) -> [DiatonicChord] {
        guard !keyString.trimmingCharacters(in: .whitespaces).isEmpty else { return [] }
        let (rootName, isMinor) = parseKey(keyString)
        let rootIndex = findRootIndex(rootName)
        guard rootIndex >= 0 else { return [] }

        let intervals  = isMinor ? minorIntervals  : majorIntervals
        let triadQs    = isMinor ? minorTriadQ     : majorTriadQ
        let seventhQs  = isMinor ? minorSeventhQ   : majorSeventhQ
        let degrees    = isMinor ? minorDegrees    : majorDegrees
        let notes      = shouldUseFlats(keyString) ? flatNotes : sharpNotes

        return (0..<7).map { i in
            let noteIndex = (rootIndex + intervals[i]) % 12
            let noteName  = notes[noteIndex]
            return DiatonicChord(
                degree:       degrees[i],
                triad:        noteName + triadQs[i],
                seventh:      noteName + seventhQs[i],
                triadLabel:   qualityLabel(triadQs[i]),
                seventhLabel: qualityLabel(seventhQs[i])
            )
        }
    }

    /// 조표에 따른 추천 코드 진행 (실제 코드명 채워서 반환)
    static func progressions(forKey keyString: String) -> [(progression: CommonProgression, chords: [String])] {
        let diatonic = diatonicChords(forKey: keyString)
        guard diatonic.count == 7 else { return [] }
        let (_, isMinor) = parseKey(keyString)

        let relevant = commonProgressions.filter { prog in
            if isMinor {
                return prog.degreePattern.lowercased().contains("i") ||
                       prog.name.contains("단조") ||
                       prog.name.contains("재즈")
            } else {
                return !prog.degreePattern.hasPrefix("i ") &&
                       !prog.name.contains("단조") ||
                       prog.name.contains("재즈")
            }
        }

        return relevant.map { prog in
            let chords = prog.degrees.map { idx -> String in
                let d = diatonic[min(idx, 6)]
                return prog.useSevenths ? d.seventh : d.triad
            }
            return (prog, chords)
        }
    }

    // MARK: - Key Parsing

    static func parseKey(_ key: String) -> (root: String, isMinor: Bool) {
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        if trimmed.lowercased().hasSuffix("minor") || trimmed.hasSuffix("단조") {
            return (trimmed.components(separatedBy: " ").first ?? "C", true)
        }
        if trimmed.lowercased().hasSuffix("major") || trimmed.hasSuffix("장조") {
            return (trimmed.components(separatedBy: " ").first ?? "C", false)
        }
        let isMinor = trimmed.hasSuffix("m") &&
                      !trimmed.hasSuffix("dim") && !trimmed.hasSuffix("aug") &&
                      !trimmed.hasSuffix("maj7") && !trimmed.lowercased().hasSuffix("major")
        let root = isMinor ? String(trimmed.dropLast()) : trimmed
        return (root, isMinor)
    }

    // MARK: - Private

    private static func findRootIndex(_ root: String) -> Int {
        let flatToSharp: [String: String] = ["Db":"C#","Eb":"D#","Gb":"F#","Ab":"G#","Bb":"A#"]
        return sharpNotes.firstIndex(of: flatToSharp[root] ?? root) ?? -1
    }

    private static func shouldUseFlats(_ key: String) -> Bool {
        let flatMajor: Set<String> = ["F","Bb","Eb","Ab","Db","Gb"]
        let flatMinor: Set<String> = ["Dm","Gm","Cm","Fm","Bbm","Ebm"]
        return flatMajor.contains(key) || flatMinor.contains(key)
    }

    static func qualityLabel(_ quality: String) -> String {
        switch quality {
        case "":      return "장3화음"
        case "m":     return "단3화음"
        case "dim":   return "감3화음"
        case "aug":   return "증3화음"
        case "7":     return "속7화음"
        case "m7":    return "단7화음"
        case "maj7":  return "장7화음"
        case "m7b5":  return "반감7화음"
        case "dim7":  return "감7화음"
        default:      return quality
        }
    }
}
