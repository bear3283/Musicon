//
//  PianoChordDiagramView.swift
//  Musicon
//
//  피아노 코드 다이어그램 (1옥타브 건반 시각화).
//  - 흰 건반 7개: C D E F G A B (피치클래스 0,2,4,5,7,9,11)
//  - 검은 건반 5개: C#/Db, D#/Eb, F#/Gb, G#/Ab, A#/Bb
//  - 루트: accentGold 100% / 나머지 코드톤: accentGold 65%
//

import SwiftUI

struct PianoChordDiagramView: View {

    let root: String
    let quality: String
    let chordName: String
    /// 분수 코드 등 베이스음이 별도일 때 루트 강조 오버라이드 (예: "G/B" → rootOverride: "B")
    var rootOverride: String? = nil
    /// 캔버스 크기 오버라이드 (기본 91×52, 기타 카드와 크기 맞출 때 사용)
    var canvasSize: CGSize = CGSize(width: 91, height: 52)

    // MARK: - 건반 레이아웃 상수

    // 흰 건반 피치클래스 순서 (C→B)
    private let whiteKeyPitches: [Int] = [0, 2, 4, 5, 7, 9, 11]

    // 검은 건반: (피치클래스, 오른쪽 흰 건반 경계 인덱스)
    // C#=1 → C(0)과 D(1) 사이, 경계=1.0
    private let blackKeyData: [(pitch: Int, boundary: CGFloat)] = [
        (1,  1.0),   // C#/Db
        (3,  2.0),   // D#/Eb
        (6,  4.0),   // F#/Gb
        (8,  5.0),   // G#/Ab
        (10, 6.0),   // A#/Bb
    ]

    // MARK: - Computed

    private var highlighted: Set<Int> {
        Set(PianoChordDatabase.pitchClasses(root: root, quality: quality))
    }

    private var rootPitch: Int {
        if let override = rootOverride {
            return PianoChordDatabase.rootToPitchClass[override] ?? (PianoChordDatabase.rootToPitchClass[root] ?? 0)
        }
        return PianoChordDatabase.rootToPitchClass[root] ?? 0
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 2) {
            Text(chordName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.primary)
                .lineLimit(1)

            Canvas { ctx, size in
                drawKeyboard(ctx: ctx, size: size)
            }
            .frame(width: canvasSize.width, height: canvasSize.height)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color(.systemGray4), lineWidth: 0.5)
            )
        }
    }

    // MARK: - Canvas Drawing

    private func drawKeyboard(ctx: GraphicsContext, size: CGSize) {
        let wW = size.width / 7.0    // 흰 건반 너비
        let wH = size.height          // 흰 건반 높이
        let bW = wW * 0.65            // 검은 건반 너비
        let bH = wH * 0.60            // 검은 건반 높이
        let dotR: CGFloat = min(wW * 0.26, 5.5)

        let h = highlighted
        let rp = rootPitch

        // 1. 흰 건반
        for (i, pitch) in whiteKeyPitches.enumerated() {
            let x = CGFloat(i) * wW
            let keyRect = CGRect(x: x + 0.5, y: 0.5, width: wW - 1.5, height: wH - 1)

            ctx.fill(Path(keyRect), with: .color(.white))
            ctx.stroke(Path(keyRect), with: .color(Color(.systemGray4)), lineWidth: 0.6)

            if h.contains(pitch) {
                let opacity: CGFloat = (pitch == rp) ? 1.0 : 0.65
                let cx = x + wW / 2
                let cy = wH - dotR - 4
                ctx.fill(
                    Path(ellipseIn: CGRect(x: cx - dotR, y: cy - dotR, width: dotR * 2, height: dotR * 2)),
                    with: .color(Color.accentGold.opacity(opacity))
                )
            }
        }

        // 2. 검은 건반 (흰 건반 위에 덮어 그림)
        for (pitch, boundary) in blackKeyData {
            let x = boundary * wW - bW / 2
            let keyRect = CGRect(x: x, y: 0, width: bW, height: bH)

            if h.contains(pitch) {
                let opacity: CGFloat = (pitch == rp) ? 1.0 : 0.75
                ctx.fill(Path(keyRect), with: .color(Color.accentGold.opacity(opacity)))
            } else {
                ctx.fill(Path(keyRect), with: .color(Color(white: 0.12)))
            }
            ctx.stroke(Path(keyRect), with: .color(Color(white: 0.08)), lineWidth: 0.5)
        }
    }
}

// MARK: - Preview

#Preview {
    ScrollView {
        LazyVGrid(columns: Array(repeating: .init(.flexible()), count: 4), spacing: 16) {
            ForEach(["C", "Dm", "Em", "F", "G7", "Am", "Bm7b5", "Cmaj7"], id: \.self) { name in
                let root: String = {
                    var r = ""
                    for c in name {
                        if c.isUppercase || c == "#" || c == "b" { r.append(c) } else { break }
                    }
                    return r.isEmpty ? "C" : r
                }()
                let quality = String(name.dropFirst(root.count))
                PianoChordDiagramView(root: root, quality: quality, chordName: name)
            }
        }
        .padding()
    }
}
