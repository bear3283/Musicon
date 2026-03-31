//
//  GuitarChordDatabase.swift
//  Musicon
//
//  기타 코드 운지법 데이터베이스
//  12 루트 × 12 변주 = 144 코드, 각 코드 2-3개 포지션 (프렛별)
//
//  frets 배열 순서: [6번줄(낮은E), 5번줄(A), 4번줄(D), 3번줄(G), 2번줄(B), 1번줄(높은e)]
//

import Foundation

struct GuitarChordDatabase {

    /// 이명동음 정규화 (F# → Gb 등, DB는 플랫 표기로 저장)
    private static let enharmonicMap: [String: String] = [
        "F#": "Gb"
    ]

    /// root + quality(rawValue) 로 운지법 목록 조회
    /// 예: voicings(root: "A", quality: "m7")
    /// 예: voicings(root: "F#", quality: "") → "Gb" 엔트리 반환
    static func voicings(root: String, quality: String) -> [GuitarChordVoicing] {
        let normalizedRoot = enharmonicMap[root] ?? root
        return data[normalizedRoot + quality] ?? []
    }

    // MARK: - Barre Shape Helpers

    // E-shape 바레 (6번줄 루트, 예: E 모양)
    private static func eM(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+2,n+1,n,n],   fingers: [1,3,4,2,1,1], baseFret: n)
    }
    // A-shape 바레 (5번줄 루트, 예: A 모양)
    private static func aM(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+2,n+2,n], fingers: [nil,1,3,3,3,1], baseFret: n)
    }
    // Em-shape 바레
    private static func em(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+2,n,n,n],     fingers: [1,3,4,1,1,1], baseFret: n)
    }
    // Am-shape 바레
    private static func am(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+2,n+1,n], fingers: [nil,1,3,4,2,1], baseFret: n)
    }
    // E7-shape 바레
    private static func e7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n+1,n,n],     fingers: [1,3,1,2,1,1], baseFret: n)
    }
    // A7-shape 바레
    private static func a7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+2,n],   fingers: [nil,1,3,1,4,1], baseFret: n)
    }
    // Emaj7-shape 바레
    private static func emaj7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+1,n+1,n,n],   fingers: [1,4,2,3,1,1], baseFret: n)
    }
    // Amaj7-shape 바레
    private static func amaj7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+1,n+2,n], fingers: [nil,1,3,2,4,1], baseFret: n)
    }
    // Em7-shape 바레
    private static func em7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n,n,n],       fingers: [1,3,1,1,1,1], baseFret: n)
    }
    // Am7-shape 바레
    private static func am7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+1,n],   fingers: [nil,1,3,1,2,1], baseFret: n)
    }
    // dim 이동형 (감3화음, 3프렛마다 반복)
    private static func dim(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+1,n+2,n+1,nil], fingers: [nil,1,2,3,2,nil], baseFret: n)
    }
    // dim7 이동형 (감7화음, 3프렛마다 반복)
    private static func dim7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+1,n,n+1,nil], fingers: [nil,1,2,1,3,nil], baseFret: n)
    }
    // aug 이동형 (증화음, 4프렛마다 반복)
    private static func aug(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+1,n+2,n+2,nil], fingers: [nil,1,2,3,4,nil], baseFret: n)
    }
    // sus4-shape (E 기반)
    private static func esus4(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+2,n+2,n,n],   fingers: [1,3,4,4,1,1], baseFret: n)
    }
    // sus2-shape (A 기반)
    private static func asus2(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+2,n,n],   fingers: [nil,1,3,4,1,1], baseFret: n)
    }
    // m7b5-shape
    private static func m7b5(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+1,n+2,n+1,n], fingers: [nil,1,2,4,3,1], baseFret: n)
    }
    // mM7-shape (Am-shape 기반, maj7 추가)
    private static func mmaj7(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+1,n+1,n], fingers: [nil,1,4,2,3,1], baseFret: n)
    }

    // MARK: - 확장 코드 Shape Helpers

    // add9 (E-shape / A-shape)
    private static func eadd9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+2,n+1,n,n+2], fingers: [1,3,4,2,1,1], baseFret: n)
    }
    private static func aadd9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+2,n,n+2], fingers: [nil,1,3,4,1,1], baseFret: n)
    }

    // 6 major (E-shape / A-shape)
    private static func e6(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+2,n+1,n+2,n], fingers: [1,3,4,2,3,1], baseFret: n)
    }
    private static func a6(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+1,n+2,n], fingers: [nil,1,3,2,4,1], baseFret: n)
    }

    // m6 (E-shape / A-shape)
    private static func em6(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+2,n,n+2,n], fingers: [1,3,4,1,3,1], baseFret: n)
    }
    private static func am6(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+2,n+1,n+2], fingers: [nil,1,3,4,2,3], baseFret: n)
    }

    // 9 dominant (E-shape / A-shape)
    private static func e9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n+1,n,n+2], fingers: [1,3,1,2,1,4], baseFret: n)
    }
    private static func a9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+2,n+2], fingers: [nil,1,3,1,3,4], baseFret: n)
    }

    // maj9 (E-shape / A-shape)
    private static func emaj9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n+1,n+1,n,n+2], fingers: [1,4,2,3,1,1], baseFret: n)
    }
    private static func amaj9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n+1,n+2,n+2], fingers: [nil,1,3,2,4,4], baseFret: n)
    }

    // m9 (E-shape / A-shape)
    private static func em9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n,n,n+2], fingers: [1,3,1,1,1,4], baseFret: n)
    }
    private static func am9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+1,n+2], fingers: [nil,1,3,1,2,4], baseFret: n)
    }

    // 7sus4 (E-shape / A-shape)
    private static func e7sus4(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n+2,n,n], fingers: [1,3,1,4,1,1], baseFret: n)
    }
    private static func a7sus4(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+2,n], fingers: [nil,1,3,1,4,1], baseFret: n)
    }

    // 7b9 (E-shape / A-shape)
    private static func e7b9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n+1,n,n+1], fingers: [1,3,1,2,1,2], baseFret: n)
    }
    private static func a7b9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+2,n+1], fingers: [nil,1,3,1,4,2], baseFret: n)
    }

    // 7#9 Hendrix (E-shape / A-shape)
    private static func e7s9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n+1,n+3,n], fingers: [1,3,1,2,4,1], baseFret: n)
    }
    private static func a7s9(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+2,n+3], fingers: [nil,1,3,1,3,4], baseFret: n)
    }

    // 13 dominant (E-shape / A-shape)
    private static func e13(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [n,n+2,n,n+1,n+2,n+2], fingers: [1,3,1,2,4,4], baseFret: n)
    }
    private static func a13(_ n: Int) -> GuitarChordVoicing {
        GuitarChordVoicing(frets: [nil,n,n+2,n,n+2,n+2], fingers: [nil,1,3,1,3,4], baseFret: n)
    }

    // MARK: - Data
    // key = root + ChordQuality.rawValue
    // 예: "C" = C Major, "Cm" = C minor, "Cmaj7" = C major7

    static let data: [String: [GuitarChordVoicing]] = {
        var d: [String: [GuitarChordVoicing]] = [:]

        // ─────────────────────────────────────────────
        // MARK: C  (E-shape: 8, A-shape: 3)
        // ─────────────────────────────────────────────
        d["C"] = [
            GuitarChordVoicing(frets: [nil,3,2,0,1,0], fingers: [nil,3,2,nil,1,nil], baseFret: 1),
            aM(3), eM(8)
        ]
        d["Cm"] = [ am(3), em(8) ]
        d["C7"] = [
            GuitarChordVoicing(frets: [nil,3,2,3,1,0], fingers: [nil,3,2,4,1,nil], baseFret: 1),
            a7(3), e7(8)
        ]
        d["Cmaj7"] = [
            GuitarChordVoicing(frets: [nil,3,2,0,0,0], fingers: [nil,3,2,nil,nil,nil], baseFret: 1),
            amaj7(3), emaj7(8)
        ]
        d["Cm7"] = [ am7(3), em7(8) ]
        d["Cdim"] = [ dim(2), dim(5) ]
        d["Caug"] = [
            GuitarChordVoicing(frets: [nil,3,2,1,1,0], fingers: [nil,4,3,1,2,nil], baseFret: 1),
            aug(4), aug(8)
        ]
        d["Csus2"] = [
            GuitarChordVoicing(frets: [nil,3,5,5,3,3], fingers: [nil,1,3,4,1,1], baseFret: 3),
            asus2(3)
        ]
        d["Csus4"] = [
            GuitarChordVoicing(frets: [nil,3,3,0,1,1], fingers: [nil,3,4,nil,1,1], baseFret: 1),
            esus4(8)
        ]
        d["Cm7b5"] = [ m7b5(3), m7b5(9) ]
        d["Cdim7"] = [ dim7(2), dim7(5) ]
        d["CmM7"] = [ mmaj7(3), mmaj7(8) ]

        // ─────────────────────────────────────────────
        // MARK: Db  (E-shape: 9, A-shape: 4)
        // ─────────────────────────────────────────────
        d["Db"] = [ aM(4), eM(9) ]
        d["Dbm"] = [ am(4), em(9) ]
        d["Db7"] = [ a7(4), e7(9) ]
        d["Dbmaj7"] = [ amaj7(4), emaj7(9) ]
        d["Dbm7"] = [ am7(4), em7(9) ]
        d["Dbdim"] = [ dim(3), dim(6) ]
        d["Dbaug"] = [ aug(5), aug(9) ]
        d["Dbsus2"] = [ asus2(4), esus4(9) ]
        d["Dbsus4"] = [ esus4(9), aM(4) ]
        d["Dbm7b5"] = [ m7b5(4), m7b5(10) ]
        d["Dbdim7"] = [ dim7(3), dim7(6) ]
        d["DbmM7"] = [ mmaj7(4), mmaj7(9) ]

        // ─────────────────────────────────────────────
        // MARK: D  (open, E-shape: 10, A-shape: 5)
        // ─────────────────────────────────────────────
        d["D"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,3,2], fingers: [nil,nil,nil,1,3,2], baseFret: 1),
            aM(5), eM(10)
        ]
        d["Dm"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,3,1], fingers: [nil,nil,nil,2,3,1], baseFret: 1),
            am(5), em(10)
        ]
        d["D7"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,1,2], fingers: [nil,nil,nil,2,1,3], baseFret: 1),
            a7(5), e7(10)
        ]
        d["Dmaj7"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,2,2], fingers: [nil,nil,nil,1,2,3], baseFret: 1),
            amaj7(5), emaj7(10)
        ]
        d["Dm7"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,1,1], fingers: [nil,nil,nil,2,1,1], baseFret: 1),
            am7(5), em7(10)
        ]
        d["Ddim"] = [ dim(4), dim(7) ]
        d["Daug"] = [
            GuitarChordVoicing(frets: [nil,nil,0,3,3,2], fingers: [nil,nil,nil,3,4,1], baseFret: 1),
            aug(6), aug(10)
        ]
        d["Dsus2"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,3,0], fingers: [nil,nil,nil,1,3,nil], baseFret: 1),
            asus2(5)
        ]
        d["Dsus4"] = [
            GuitarChordVoicing(frets: [nil,nil,0,2,3,3], fingers: [nil,nil,nil,1,3,4], baseFret: 1),
            esus4(10)
        ]
        d["Dm7b5"] = [ m7b5(5), m7b5(11) ]
        d["Ddim7"] = [ dim7(4), dim7(7) ]
        d["DmM7"] = [ mmaj7(5), mmaj7(10) ]

        // ─────────────────────────────────────────────
        // MARK: Eb  (E-shape: 11, A-shape: 6)
        // ─────────────────────────────────────────────
        d["Eb"] = [ aM(6), eM(11) ]
        d["Ebm"] = [ am(6), em(11) ]
        d["Eb7"] = [ a7(6), e7(11) ]
        d["Ebmaj7"] = [ amaj7(6), emaj7(11) ]
        d["Ebm7"] = [ am7(6), em7(11) ]
        d["Ebdim"] = [ dim(5), dim(8) ]
        d["Ebaug"] = [ aug(7), aug(11) ]
        d["Ebsus2"] = [ asus2(6), esus4(11) ]
        d["Ebsus4"] = [ esus4(11), aM(6) ]
        d["Ebm7b5"] = [ m7b5(6), m7b5(12) ]
        d["Ebdim7"] = [ dim7(5), dim7(8) ]
        d["EbmM7"] = [ mmaj7(6), mmaj7(11) ]

        // ─────────────────────────────────────────────
        // MARK: E  (open, A-shape: 7)
        // ─────────────────────────────────────────────
        d["E"] = [
            GuitarChordVoicing(frets: [0,2,2,1,0,0], fingers: [nil,2,3,1,nil,nil], baseFret: 1),
            aM(7), eM(12)
        ]
        d["Em"] = [
            GuitarChordVoicing(frets: [0,2,2,0,0,0], fingers: [nil,2,3,nil,nil,nil], baseFret: 1),
            am(7), em(12)
        ]
        d["E7"] = [
            GuitarChordVoicing(frets: [0,2,0,1,0,0], fingers: [nil,2,nil,1,nil,nil], baseFret: 1),
            a7(7), e7(12)
        ]
        d["Emaj7"] = [
            GuitarChordVoicing(frets: [0,2,1,1,0,0], fingers: [nil,3,1,2,nil,nil], baseFret: 1),
            amaj7(7), emaj7(12)
        ]
        d["Em7"] = [
            GuitarChordVoicing(frets: [0,2,0,0,0,0], fingers: [nil,2,nil,nil,nil,nil], baseFret: 1),
            am7(7), em7(12)
        ]
        d["Edim"] = [
            GuitarChordVoicing(frets: [0,1,2,0,nil,nil], fingers: [nil,1,2,nil,nil,nil], baseFret: 1),
            dim(6), dim(9)
        ]
        d["Eaug"] = [
            GuitarChordVoicing(frets: [0,3,2,1,1,0], fingers: [nil,4,3,1,2,nil], baseFret: 1),
            aug(8), aug(12)
        ]
        d["Esus2"] = [
            GuitarChordVoicing(frets: [0,2,2,4,0,0], fingers: [nil,1,2,4,nil,nil], baseFret: 1),
            asus2(7)
        ]
        d["Esus4"] = [
            GuitarChordVoicing(frets: [0,2,2,2,0,0], fingers: [nil,1,2,3,nil,nil], baseFret: 1),
            esus4(12)
        ]
        d["Em7b5"] = [ m7b5(7), m7b5(1) ]
        d["Edim7"] = [ dim7(6), dim7(9) ]
        d["EmM7"] = [ mmaj7(7), mmaj7(12) ]

        // ─────────────────────────────────────────────
        // MARK: F  (E-shape: 1, A-shape: 8)
        // ─────────────────────────────────────────────
        d["F"] = [
            GuitarChordVoicing(frets: [1,3,3,2,1,1], fingers: [1,3,4,2,1,1], baseFret: 1),
            aM(8), eM(1)
        ]
        d["Fm"] = [ am(8), em(1) ]
        d["F7"] = [
            GuitarChordVoicing(frets: [1,3,1,2,1,1], fingers: [1,3,1,2,1,1], baseFret: 1),
            a7(8), e7(1)
        ]
        d["Fmaj7"] = [
            GuitarChordVoicing(frets: [nil,nil,3,2,1,0], fingers: [nil,nil,3,2,1,nil], baseFret: 1),
            amaj7(8), emaj7(1)
        ]
        d["Fm7"] = [ am7(8), em7(1) ]
        d["Fdim"] = [ dim(7), dim(10) ]
        d["Faug"] = [ aug(1), aug(9) ]
        d["Fsus2"] = [ asus2(8), esus4(1) ]
        d["Fsus4"] = [ esus4(1), aM(8) ]
        d["Fm7b5"] = [ m7b5(8), m7b5(2) ]
        d["Fdim7"] = [ dim7(7), dim7(10) ]
        d["FmM7"] = [ mmaj7(8), mmaj7(1) ]

        // ─────────────────────────────────────────────
        // MARK: Gb  (E-shape: 2, A-shape: 9)
        // ─────────────────────────────────────────────
        d["Gb"] = [ eM(2), aM(9) ]
        d["Gbm"] = [ em(2), am(9) ]
        d["Gb7"] = [ e7(2), a7(9) ]
        d["Gbmaj7"] = [ emaj7(2), amaj7(9) ]
        d["Gbm7"] = [ em7(2), am7(9) ]
        d["Gbdim"] = [ dim(8), dim(11) ]
        d["Gbaug"] = [ aug(2), aug(10) ]
        d["Gbsus2"] = [ asus2(9), esus4(2) ]
        d["Gbsus4"] = [ esus4(2), aM(9) ]
        d["Gbm7b5"] = [ m7b5(9), m7b5(3) ]
        d["Gbdim7"] = [ dim7(8), dim7(11) ]
        d["GbmM7"] = [ mmaj7(9), mmaj7(2) ]

        // ─────────────────────────────────────────────
        // MARK: G  (open, E-shape: 3, A-shape: 10)
        // ─────────────────────────────────────────────
        d["G"] = [
            GuitarChordVoicing(frets: [3,2,0,0,0,3], fingers: [2,1,nil,nil,nil,3], baseFret: 1),
            eM(3), aM(10)
        ]
        d["Gm"] = [
            GuitarChordVoicing(frets: [3,5,5,3,3,3], fingers: [1,3,4,1,1,1], baseFret: 3),
            am(10)
        ]
        d["G7"] = [
            GuitarChordVoicing(frets: [3,2,0,0,0,1], fingers: [3,2,nil,nil,nil,1], baseFret: 1),
            e7(3), a7(10)
        ]
        d["Gmaj7"] = [
            GuitarChordVoicing(frets: [3,2,0,0,0,2], fingers: [3,1,nil,nil,nil,2], baseFret: 1),
            emaj7(3), amaj7(10)
        ]
        d["Gm7"] = [
            GuitarChordVoicing(frets: [3,5,3,3,3,3], fingers: [1,3,1,1,1,1], baseFret: 3),
            am7(10)
        ]
        d["Gdim"] = [ dim(9), dim(12) ]
        d["Gaug"] = [
            GuitarChordVoicing(frets: [3,2,1,0,0,nil], fingers: [4,3,1,nil,nil,nil], baseFret: 1),
            aug(3), aug(11)
        ]
        d["Gsus2"] = [
            GuitarChordVoicing(frets: [3,2,0,0,0,0], fingers: [3,2,nil,nil,nil,nil], baseFret: 1),
            asus2(10)
        ]
        d["Gsus4"] = [
            GuitarChordVoicing(frets: [3,3,0,0,1,3], fingers: [3,4,nil,nil,1,4], baseFret: 1),
            esus4(3)
        ]
        d["Gm7b5"] = [ m7b5(10), m7b5(4) ]
        d["Gdim7"] = [ dim7(9), dim7(12) ]
        d["GmM7"] = [ mmaj7(10), mmaj7(3) ]

        // ─────────────────────────────────────────────
        // MARK: Ab  (E-shape: 4, A-shape: 11)
        // ─────────────────────────────────────────────
        d["Ab"] = [ eM(4), aM(11) ]
        d["Abm"] = [ em(4), am(11) ]
        d["Ab7"] = [ e7(4), a7(11) ]
        d["Abmaj7"] = [ emaj7(4), amaj7(11) ]
        d["Abm7"] = [ em7(4), am7(11) ]
        d["Abdim"] = [ dim(10), dim(1) ]
        d["Abaug"] = [ aug(4), aug(12) ]
        d["Absus2"] = [ asus2(11), esus4(4) ]
        d["Absus4"] = [ esus4(4), aM(11) ]
        d["Abm7b5"] = [ m7b5(11), m7b5(5) ]
        d["Abdim7"] = [ dim7(10), dim7(1) ]
        d["AbmM7"] = [ mmaj7(11), mmaj7(4) ]

        // ─────────────────────────────────────────────
        // MARK: A  (open, E-shape: 5, A-shape: 12)
        // ─────────────────────────────────────────────
        d["A"] = [
            GuitarChordVoicing(frets: [nil,0,2,2,2,0], fingers: [nil,nil,1,2,3,nil], baseFret: 1),
            eM(5), aM(12)
        ]
        d["Am"] = [
            GuitarChordVoicing(frets: [nil,0,2,2,1,0], fingers: [nil,nil,2,3,1,nil], baseFret: 1),
            em(5), am(12)
        ]
        d["A7"] = [
            GuitarChordVoicing(frets: [nil,0,2,0,2,0], fingers: [nil,nil,2,nil,3,nil], baseFret: 1),
            e7(5), a7(12)
        ]
        d["Amaj7"] = [
            GuitarChordVoicing(frets: [nil,0,2,1,2,0], fingers: [nil,nil,2,1,3,nil], baseFret: 1),
            emaj7(5), amaj7(12)
        ]
        d["Am7"] = [
            GuitarChordVoicing(frets: [nil,0,2,0,1,0], fingers: [nil,nil,2,nil,1,nil], baseFret: 1),
            em7(5), am7(12)
        ]
        d["Adim"] = [
            GuitarChordVoicing(frets: [nil,0,1,2,1,nil], fingers: [nil,nil,1,3,2,nil], baseFret: 1),
            dim(11), dim(2)
        ]
        d["Aaug"] = [
            GuitarChordVoicing(frets: [nil,0,3,2,2,1], fingers: [nil,nil,4,2,3,1], baseFret: 1),
            aug(5), aug(1)
        ]
        d["Asus2"] = [
            GuitarChordVoicing(frets: [nil,0,2,2,0,0], fingers: [nil,nil,1,2,nil,nil], baseFret: 1),
            asus2(12)
        ]
        d["Asus4"] = [
            GuitarChordVoicing(frets: [nil,0,2,2,3,0], fingers: [nil,nil,1,2,3,nil], baseFret: 1),
            esus4(5)
        ]
        d["Am7b5"] = [
            GuitarChordVoicing(frets: [nil,0,1,2,1,0], fingers: [nil,nil,1,3,2,nil], baseFret: 1),
            m7b5(12), m7b5(6)
        ]
        d["Adim7"] = [ dim7(11), dim7(2) ]
        d["AmM7"] = [
            GuitarChordVoicing(frets: [nil,0,2,1,1,0], fingers: [nil,nil,3,1,2,nil], baseFret: 1),
            mmaj7(12), mmaj7(5)
        ]

        // ─────────────────────────────────────────────
        // MARK: Bb  (E-shape: 6, A-shape: 1)
        // ─────────────────────────────────────────────
        d["Bb"] = [
            GuitarChordVoicing(frets: [nil,1,3,3,3,1], fingers: [nil,1,3,3,3,1], baseFret: 1),
            eM(6), aM(1)
        ]
        d["Bbm"] = [ am(1), em(6) ]
        d["Bb7"] = [
            GuitarChordVoicing(frets: [nil,1,3,1,3,1], fingers: [nil,1,3,1,4,1], baseFret: 1),
            e7(6), a7(1)
        ]
        d["Bbmaj7"] = [
            GuitarChordVoicing(frets: [nil,1,3,2,3,1], fingers: [nil,1,3,2,4,1], baseFret: 1),
            emaj7(6), amaj7(1)
        ]
        d["Bbm7"] = [ am7(1), em7(6) ]
        d["Bbdim"] = [ dim(12), dim(3) ]
        d["Bbaug"] = [ aug(6), aug(2) ]
        d["Bbsus2"] = [ asus2(1), esus4(6) ]
        d["Bbsus4"] = [ esus4(6), aM(1) ]
        d["Bbm7b5"] = [ m7b5(1), m7b5(7) ]
        d["Bbdim7"] = [ dim7(12), dim7(3) ]
        d["BbmM7"] = [ mmaj7(1), mmaj7(6) ]

        // ─────────────────────────────────────────────
        // MARK: B  (E-shape: 7, A-shape: 2)
        // ─────────────────────────────────────────────
        d["B"] = [
            GuitarChordVoicing(frets: [nil,2,4,4,4,2], fingers: [nil,1,3,3,3,1], baseFret: 2),
            eM(7), aM(2)
        ]
        d["Bm"] = [
            GuitarChordVoicing(frets: [nil,2,4,4,3,2], fingers: [nil,1,3,4,2,1], baseFret: 2),
            em(7), am(2)
        ]
        d["B7"] = [
            GuitarChordVoicing(frets: [nil,2,1,2,0,2], fingers: [nil,2,1,3,nil,4], baseFret: 1),
            e7(7), a7(2)
        ]
        d["Bmaj7"] = [
            GuitarChordVoicing(frets: [nil,2,4,3,4,2], fingers: [nil,1,3,2,4,1], baseFret: 2),
            emaj7(7), amaj7(2)
        ]
        d["Bm7"] = [
            GuitarChordVoicing(frets: [nil,2,4,2,3,2], fingers: [nil,1,3,1,2,1], baseFret: 2),
            em7(7), am7(2)
        ]
        d["Bdim"] = [
            GuitarChordVoicing(frets: [nil,2,3,4,3,nil], fingers: [nil,1,2,4,3,nil], baseFret: 2),
            dim(1), dim(4)
        ]
        d["Baug"] = [
            GuitarChordVoicing(frets: [nil,2,1,0,0,nil], fingers: [nil,3,2,nil,nil,nil], baseFret: 1),
            aug(7), aug(3)
        ]
        d["Bsus2"] = [
            GuitarChordVoicing(frets: [nil,2,4,4,2,2], fingers: [nil,1,3,4,1,1], baseFret: 2),
            asus2(2)
        ]
        d["Bsus4"] = [
            GuitarChordVoicing(frets: [nil,2,4,4,5,2], fingers: [nil,1,3,4,4,1], baseFret: 2),
            esus4(7)
        ]
        d["Bm7b5"] = [
            GuitarChordVoicing(frets: [nil,2,3,4,3,nil], fingers: [nil,1,2,4,3,nil], baseFret: 2),
            m7b5(2), m7b5(8)
        ]
        d["Bdim7"] = [ dim7(1), dim7(4) ]
        d["BmM7"] = [ mmaj7(2), mmaj7(7) ]

        // ─────────────────────────────────────────────
        // MARK: 확장 코드 (add9 / 6 / m6 / 9 / maj9 / m9 / 7sus4 / 7b9 / 7#9 / 13)
        // E-shape fret / A-shape fret: C=8/3, Db=9/4, D=10/5, Eb=11/6,
        //   E=12/7, F=1/8, Gb=2/9, G=3/10, Ab=4/11, A=5/12, Bb=6/1, B=7/2
        // ─────────────────────────────────────────────

        // add9
        d["Cadd9"]  = [ aadd9(3),  eadd9(8)  ]
        d["Dbadd9"] = [ aadd9(4),  eadd9(9)  ]
        d["Dadd9"]  = [ aadd9(5),  eadd9(10) ]
        d["Ebadd9"] = [ aadd9(6),  eadd9(11) ]
        d["Eadd9"]  = [
            GuitarChordVoicing(frets: [0,2,2,1,0,2], fingers: [nil,2,3,1,nil,4], baseFret: 1),
            aadd9(7)
        ]
        d["Fadd9"]  = [ aadd9(8),  eadd9(1)  ]
        d["Gbadd9"] = [ aadd9(9),  eadd9(2)  ]
        d["Gadd9"]  = [
            GuitarChordVoicing(frets: [3,2,0,2,0,3], fingers: [3,2,nil,1,nil,4], baseFret: 1),
            aadd9(10)
        ]
        d["Abadd9"] = [ aadd9(11), eadd9(4)  ]
        d["Aadd9"]  = [
            GuitarChordVoicing(frets: [nil,0,2,2,0,2], fingers: [nil,nil,1,2,nil,3], baseFret: 1),
            aadd9(12)
        ]
        d["Bbadd9"] = [ aadd9(1),  eadd9(6)  ]
        d["Badd9"]  = [ aadd9(2),  eadd9(7)  ]

        // 6
        d["C6"]  = [ a6(3),  e6(8)  ]
        d["Db6"] = [ a6(4),  e6(9)  ]
        d["D6"]  = [ a6(5),  e6(10) ]
        d["Eb6"] = [ a6(6),  e6(11) ]
        d["E6"]  = [
            GuitarChordVoicing(frets: [0,2,2,1,2,0], fingers: [nil,2,3,1,4,nil], baseFret: 1),
            a6(7)
        ]
        d["F6"]  = [ a6(8),  e6(1)  ]
        d["Gb6"] = [ a6(9),  e6(2)  ]
        d["G6"]  = [
            GuitarChordVoicing(frets: [3,2,0,0,0,0], fingers: [3,2,nil,nil,nil,nil], baseFret: 1),
            a6(10)
        ]
        d["Ab6"] = [ a6(11), e6(4)  ]
        d["A6"]  = [
            GuitarChordVoicing(frets: [nil,0,2,2,2,2], fingers: [nil,nil,1,2,3,4], baseFret: 1),
            a6(12)
        ]
        d["Bb6"] = [ a6(1),  e6(6)  ]
        d["B6"]  = [ a6(2),  e6(7)  ]

        // m6
        d["Cm6"]  = [ am6(3),  em6(8)  ]
        d["Dbm6"] = [ am6(4),  em6(9)  ]
        d["Dm6"]  = [
            GuitarChordVoicing(frets: [nil,nil,0,2,3,1], fingers: [nil,nil,nil,1,3,2], baseFret: 1),
            am6(5)
        ]
        d["Ebm6"] = [ am6(6),  em6(11) ]
        d["Em6"]  = [
            GuitarChordVoicing(frets: [0,2,2,0,2,0], fingers: [nil,2,3,nil,4,nil], baseFret: 1),
            am6(7)
        ]
        d["Fm6"]  = [ am6(8),  em6(1)  ]
        d["Gbm6"] = [ am6(9),  em6(2)  ]
        d["Gm6"]  = [ am6(10), em6(3)  ]
        d["Abm6"] = [ am6(11), em6(4)  ]
        d["Am6"]  = [
            GuitarChordVoicing(frets: [nil,0,2,2,1,2], fingers: [nil,nil,2,3,1,4], baseFret: 1),
            am6(12)
        ]
        d["Bbm6"] = [ am6(1),  em6(6)  ]
        d["Bm6"]  = [ am6(2),  em6(7)  ]

        // 9
        d["C9"]  = [ a9(3),  e9(8)  ]
        d["Db9"] = [ a9(4),  e9(9)  ]
        d["D9"]  = [ a9(5),  e9(10) ]
        d["Eb9"] = [ a9(6),  e9(11) ]
        d["E9"]  = [
            GuitarChordVoicing(frets: [0,2,0,1,0,2], fingers: [nil,2,nil,1,nil,3], baseFret: 1),
            a9(7)
        ]
        d["F9"]  = [ a9(8),  e9(1)  ]
        d["Gb9"] = [ a9(9),  e9(2)  ]
        d["G9"]  = [
            GuitarChordVoicing(frets: [3,2,0,0,0,1], fingers: [3,2,nil,nil,nil,1], baseFret: 1),
            a9(10)
        ]
        d["Ab9"] = [ a9(11), e9(4)  ]
        d["A9"]  = [
            GuitarChordVoicing(frets: [nil,0,2,0,2,2], fingers: [nil,nil,2,nil,3,4], baseFret: 1),
            a9(12)
        ]
        d["Bb9"] = [ a9(1),  e9(6)  ]
        d["B9"]  = [ a9(2),  e9(7)  ]

        // maj9
        d["Cmaj9"]  = [ amaj9(3),  emaj9(8)  ]
        d["Dbmaj9"] = [ amaj9(4),  emaj9(9)  ]
        d["Dmaj9"]  = [ amaj9(5),  emaj9(10) ]
        d["Ebmaj9"] = [ amaj9(6),  emaj9(11) ]
        d["Emaj9"]  = [
            GuitarChordVoicing(frets: [0,2,1,1,0,2], fingers: [nil,3,1,2,nil,4], baseFret: 1),
            amaj9(7)
        ]
        d["Fmaj9"]  = [ amaj9(8),  emaj9(1)  ]
        d["Gbmaj9"] = [ amaj9(9),  emaj9(2)  ]
        d["Gmaj9"]  = [
            GuitarChordVoicing(frets: [3,2,0,2,0,2], fingers: [3,2,nil,1,nil,4], baseFret: 1),
            amaj9(10)
        ]
        d["Abmaj9"] = [ amaj9(11), emaj9(4)  ]
        d["Amaj9"]  = [
            GuitarChordVoicing(frets: [nil,0,2,1,2,2], fingers: [nil,nil,2,1,3,4], baseFret: 1),
            amaj9(12)
        ]
        d["Bbmaj9"] = [ amaj9(1),  emaj9(6)  ]
        d["Bmaj9"]  = [ amaj9(2),  emaj9(7)  ]

        // m9
        d["Cm9"]  = [ am9(3),  em9(8)  ]
        d["Dbm9"] = [ am9(4),  em9(9)  ]
        d["Dm9"]  = [ am9(5),  em9(10) ]
        d["Ebm9"] = [ am9(6),  em9(11) ]
        d["Em9"]  = [
            GuitarChordVoicing(frets: [0,2,0,0,0,2], fingers: [nil,2,nil,nil,nil,3], baseFret: 1),
            am9(7)
        ]
        d["Fm9"]  = [ am9(8),  em9(1)  ]
        d["Gbm9"] = [ am9(9),  em9(2)  ]
        d["Gm9"]  = [ am9(10), em9(3)  ]
        d["Abm9"] = [ am9(11), em9(4)  ]
        d["Am9"]  = [
            GuitarChordVoicing(frets: [nil,0,2,0,1,2], fingers: [nil,nil,2,nil,1,3], baseFret: 1),
            am9(12)
        ]
        d["Bbm9"] = [ am9(1),  em9(6)  ]
        d["Bm9"]  = [ am9(2),  em9(7)  ]

        // 7sus4
        d["C7sus4"]  = [ a7sus4(3),  e7sus4(8)  ]
        d["Db7sus4"] = [ a7sus4(4),  e7sus4(9)  ]
        d["D7sus4"]  = [
            GuitarChordVoicing(frets: [nil,nil,0,2,1,3], fingers: [nil,nil,nil,1,1,3], baseFret: 1),
            a7sus4(5)
        ]
        d["Eb7sus4"] = [ a7sus4(6),  e7sus4(11) ]
        d["E7sus4"]  = [
            GuitarChordVoicing(frets: [0,2,0,2,0,0], fingers: [nil,2,nil,3,nil,nil], baseFret: 1),
            a7sus4(7)
        ]
        d["F7sus4"]  = [ a7sus4(8),  e7sus4(1)  ]
        d["Gb7sus4"] = [ a7sus4(9),  e7sus4(2)  ]
        d["G7sus4"]  = [
            GuitarChordVoicing(frets: [3,3,0,0,1,1], fingers: [3,4,nil,nil,1,2], baseFret: 1),
            a7sus4(10)
        ]
        d["Ab7sus4"] = [ a7sus4(11), e7sus4(4)  ]
        d["A7sus4"]  = [
            GuitarChordVoicing(frets: [nil,0,2,0,3,0], fingers: [nil,nil,2,nil,3,nil], baseFret: 1),
            a7sus4(12)
        ]
        d["Bb7sus4"] = [ a7sus4(1),  e7sus4(6)  ]
        d["B7sus4"]  = [ a7sus4(2),  e7sus4(7)  ]

        // 7b9
        d["C7b9"]  = [ a7b9(3),  e7b9(8)  ]
        d["Db7b9"] = [ a7b9(4),  e7b9(9)  ]
        d["D7b9"]  = [ a7b9(5),  e7b9(10) ]
        d["Eb7b9"] = [ a7b9(6),  e7b9(11) ]
        d["E7b9"]  = [
            GuitarChordVoicing(frets: [0,2,0,1,0,1], fingers: [nil,2,nil,1,nil,1], baseFret: 1),
            a7b9(7)
        ]
        d["F7b9"]  = [ a7b9(8),  e7b9(1)  ]
        d["Gb7b9"] = [ a7b9(9),  e7b9(2)  ]
        d["G7b9"]  = [ a7b9(10), e7b9(3)  ]
        d["Ab7b9"] = [ a7b9(11), e7b9(4)  ]
        d["A7b9"]  = [
            GuitarChordVoicing(frets: [nil,0,2,0,2,1], fingers: [nil,nil,2,nil,3,1], baseFret: 1),
            a7b9(12)
        ]
        d["Bb7b9"] = [ a7b9(1),  e7b9(6)  ]
        d["B7b9"]  = [ a7b9(2),  e7b9(7)  ]

        // 7#9
        d["C7#9"]  = [ a7s9(3),  e7s9(8)  ]
        d["Db7#9"] = [ a7s9(4),  e7s9(9)  ]
        d["D7#9"]  = [ a7s9(5),  e7s9(10) ]
        d["Eb7#9"] = [ a7s9(6),  e7s9(11) ]
        d["E7#9"]  = [
            GuitarChordVoicing(frets: [0,2,0,1,3,0], fingers: [nil,2,nil,1,4,nil], baseFret: 1),
            a7s9(7)
        ]
        d["F7#9"]  = [ a7s9(8),  e7s9(1)  ]
        d["Gb7#9"] = [ a7s9(9),  e7s9(2)  ]
        d["G7#9"]  = [ a7s9(10), e7s9(3)  ]
        d["Ab7#9"] = [ a7s9(11), e7s9(4)  ]
        d["A7#9"]  = [
            GuitarChordVoicing(frets: [nil,0,2,0,2,3], fingers: [nil,nil,2,nil,3,4], baseFret: 1),
            a7s9(12)
        ]
        d["Bb7#9"] = [ a7s9(1),  e7s9(6)  ]
        d["B7#9"]  = [ a7s9(2),  e7s9(7)  ]

        // 13
        d["C13"]  = [ a13(3),  e13(8)  ]
        d["Db13"] = [ a13(4),  e13(9)  ]
        d["D13"]  = [ a13(5),  e13(10) ]
        d["Eb13"] = [ a13(6),  e13(11) ]
        d["E13"]  = [
            GuitarChordVoicing(frets: [0,2,0,1,2,2], fingers: [nil,2,nil,1,3,4], baseFret: 1),
            a13(7)
        ]
        d["F13"]  = [ a13(8),  e13(1)  ]
        d["Gb13"] = [ a13(9),  e13(2)  ]
        d["G13"]  = [
            GuitarChordVoicing(frets: [3,2,0,0,0,0], fingers: [3,2,nil,nil,nil,nil], baseFret: 1),
            a13(10)
        ]
        d["Ab13"] = [ a13(11), e13(4)  ]
        d["A13"]  = [
            GuitarChordVoicing(frets: [nil,0,2,0,2,2], fingers: [nil,nil,2,nil,3,4], baseFret: 1),
            a13(12)
        ]
        d["Bb13"] = [ a13(1),  e13(6)  ]
        d["B13"]  = [ a13(2),  e13(7)  ]

        return d
    }()

    // MARK: - Slash Chord Data (분수 코드)
    // key = "Chord/Bass" (예: "G/B", "D/F#")
    // frets 순서: [6번줄(낮은E), 5번줄(A), 4번줄(D), 3번줄(G), 2번줄(B), 1번줄(높은e)]

    static func slashVoicings(key: String) -> [GuitarChordVoicing] {
        return slashData[key] ?? []
    }

    static let slashData: [String: [GuitarChordVoicing]] = {
        var d: [String: [GuitarChordVoicing]] = [:]

        // ─────────────────────────────────────────────
        // MARK: 1전위 (3음 베이스) — 가장 많이 쓰임
        // ─────────────────────────────────────────────

        // G/B  : x-B-D-G-B-G
        d["G/B"] = [GuitarChordVoicing(
            frets:   [nil, 2, 0, 0, 0, 3],
            fingers: [nil, 2, nil, nil, nil, 4],
            baseFret: 1
        )]

        // D/F# : F#-A-D-A-D-F#
        d["D/F#"] = [GuitarChordVoicing(
            frets:   [2, 0, 0, 2, 3, 2],
            fingers: [1, nil, nil, 2, 4, 3],
            baseFret: 1
        )]

        // C/E  : E-C-E-G-C-E
        d["C/E"] = [GuitarChordVoicing(
            frets:   [0, 3, 2, 0, 1, 0],
            fingers: [nil, 3, 2, nil, 1, nil],
            baseFret: 1
        )]

        // F/A  : x-A-F-A-C-F
        d["F/A"] = [GuitarChordVoicing(
            frets:   [nil, 0, 3, 2, 1, 1],
            fingers: [nil, nil, 4, 3, 1, 1],
            baseFret: 1
        )]

        // Am/E : E-A-E-A-C-E
        d["Am/E"] = [GuitarChordVoicing(
            frets:   [0, 0, 2, 2, 1, 0],
            fingers: [nil, nil, 2, 3, 1, nil],
            baseFret: 1
        )]

        // Em/B : x-B-E-G-B-E
        d["Em/B"] = [GuitarChordVoicing(
            frets:   [nil, 2, 2, 0, 0, 0],
            fingers: [nil, 1, 2, nil, nil, nil],
            baseFret: 1
        )]

        // Dm/F : F-x-D-A-D-F
        d["Dm/F"] = [GuitarChordVoicing(
            frets:   [1, nil, 0, 2, 3, 1],
            fingers: [1, nil, nil, 2, 4, 1],
            baseFret: 1
        )]

        // A/C# : x-C#-E-A-C#-E
        d["A/C#"] = [GuitarChordVoicing(
            frets:   [nil, 4, 2, 2, 2, 0],
            fingers: [nil, 4, 1, 2, 3, nil],
            baseFret: 1
        )]

        // Bm/F#: F#-B-F#-B-D-F# (바레 2프렛)
        d["Bm/F#"] = [GuitarChordVoicing(
            frets:   [2, 2, 4, 4, 3, 2],
            fingers: [1, 1, 3, 4, 2, 1],
            baseFret: 2
        )]

        // E/G# : G#-x-E-G#-B-E
        d["E/G#"] = [GuitarChordVoicing(
            frets:   [4, nil, 2, 1, 0, 0],
            fingers: [4, nil, 3, 1, nil, nil],
            baseFret: 1
        )]

        // ─────────────────────────────────────────────
        // MARK: 2전위 (5음 베이스)
        // ─────────────────────────────────────────────

        // C/G  : G-C-E-G-C-E
        d["C/G"] = [GuitarChordVoicing(
            frets:   [3, 3, 2, 0, 1, 0],
            fingers: [3, 4, 2, nil, 1, nil],
            baseFret: 1
        )]

        // D/A  : x-A-D-A-D-F#
        d["D/A"] = [GuitarChordVoicing(
            frets:   [nil, 0, 0, 2, 3, 2],
            fingers: [nil, nil, nil, 1, 3, 2],
            baseFret: 1
        )]

        // G/D  : x-x-D-G-B-G
        d["G/D"] = [GuitarChordVoicing(
            frets:   [nil, nil, 0, 0, 0, 3],
            fingers: [nil, nil, nil, nil, nil, 4],
            baseFret: 1
        )]

        // F/C  : x-C-F-A-C-F
        d["F/C"] = [GuitarChordVoicing(
            frets:   [nil, 3, 3, 2, 1, 1],
            fingers: [nil, 3, 4, 2, 1, 1],
            baseFret: 1
        )]

        // Am/C : x-C-E-A-C-E
        d["Am/C"] = [GuitarChordVoicing(
            frets:   [nil, 3, 2, 2, 1, 0],
            fingers: [nil, 3, 2, 3, 1, nil],
            baseFret: 1
        )]

        // Bm/A : x-A-F#-B-D-F# (2프렛 기준)
        d["Bm/A"] = [GuitarChordVoicing(
            frets:   [nil, 0, 4, 4, 3, 2],
            fingers: [nil, nil, 3, 4, 2, 1],
            baseFret: 2
        )]

        // Bb/D : x-x-D-Bb-D-F
        d["Bb/D"] = [GuitarChordVoicing(
            frets:   [nil, nil, 0, 3, 3, 1],
            fingers: [nil, nil, nil, 2, 3, 1],
            baseFret: 1
        )]

        // ─────────────────────────────────────────────
        // MARK: 페달 베이스 (경과음)
        // ─────────────────────────────────────────────

        // Am/G : G-A-E-A-C-E
        d["Am/G"] = [GuitarChordVoicing(
            frets:   [3, 0, 2, 2, 1, 0],
            fingers: [3, nil, 2, 3, 1, nil],
            baseFret: 1
        )]

        // G/F# : F#-x-D-G-B-G (5번줄 뮤트)
        d["G/F#"] = [GuitarChordVoicing(
            frets:   [2, nil, 0, 0, 0, 3],
            fingers: [1, nil, nil, nil, nil, 4],
            baseFret: 1
        )]

        // Em/G : G-x-E-G-B-E
        d["Em/G"] = [GuitarChordVoicing(
            frets:   [3, nil, 2, 0, 0, 0],
            fingers: [3, nil, 2, nil, nil, nil],
            baseFret: 1
        )]

        return d
    }()
}
