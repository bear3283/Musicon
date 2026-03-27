//
//  GuitarChordDiagramView.swift
//  Musicon
//
//  기타 코드 다이어그램
//  - 가로=프렛 진행, 세로=현
//  - 상단=1번줄(높은 e), 하단=6번줄(낮은 E)
//  - 빨간 점=루트, 회색 점=운지, 회색 바=바레
//

import SwiftUI

struct GuitarChordDiagramView: View {

    let voicing: GuitarChordVoicing
    let chordName: String

    // MARK: - Layout Constants

    private let visibleFretCount = 5
    private let stringCount = 6
    private let cellWidth: CGFloat = 18
    private let cellHeight: CGFloat = 9
    private let openMuteColumnWidth: CGFloat = 13

    // MARK: - Colors

    private let fretboardBg   = Color(red: 0.33, green: 0.16, blue: 0.07)
    private let fretLineColor = Color(red: 0.55, green: 0.35, blue: 0.20)
    private let fingerColor   = Color(white: 0.78)
    private let rootColor     = Color(red: 0.90, green: 0.22, blue: 0.22)

    // MARK: - Computed

    private var fretboardWidth:  CGFloat { cellWidth  * CGFloat(visibleFretCount) }
    private var fretboardHeight: CGFloat { cellHeight * CGFloat(stringCount) }

    /// 루트 현 인덱스 (frets 배열 기준: 0=6번줄, 5=1번줄)
    private var rootStringIndex: Int {
        if voicing.frets[0] != nil { return 0 }
        if voicing.frets[1] != nil { return 1 }
        return 2
    }

    /// 바레 정보: (열 인덱스, 시작 행, 끝 행)
    /// 행은 화면 기준 (0=상단=1번줄, 5=하단=6번줄)
    private var barreRange: (col: Int, fromRow: Int, toRow: Int)? {
        let barreIndices = (0..<min(voicing.fingers.count, 6))
            .filter { voicing.fingers[$0] == 1 }
        guard barreIndices.count >= 2,
              let fret = voicing.frets[barreIndices[0]] else { return nil }
        let col = fret - voicing.baseFret
        guard col >= 0 && col < visibleFretCount else { return nil }
        let rows = barreIndices.map { 5 - $0 }.sorted()
        return (col: col, fromRow: rows.first!, toRow: rows.last!)
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 2) {
            // 코드 이름
            Text(chordName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.primary)
                .lineLimit(1)

            // 다이어그램
            HStack(spacing: 0) {
                openMuteColumn
                fretboardCanvas
            }

            // 프렛 번호 (baseFret > 1 일 때)
            if voicing.baseFret > 1 {
                fretNumberRow
            } else {
                Color.clear.frame(height: 12)
            }
        }
        .frame(width: openMuteColumnWidth + fretboardWidth)
    }

    // MARK: - Open / Mute Column

    private var openMuteColumn: some View {
        VStack(spacing: 0) {
            // 상단=1번줄(index 5) → 하단=6번줄(index 0)
            ForEach(0..<stringCount, id: \.self) { row in
                let strIdx = 5 - row
                let fret: Int? = strIdx < voicing.frets.count ? voicing.frets[strIdx] : nil

                ZStack {
                    if fret == nil {
                        Text("x")
                            .font(.system(size: 7, weight: .regular))
                            .foregroundStyle(Color.secondary)
                    } else if fret == 0 {
                        Circle()
                            .stroke(Color.secondary, lineWidth: 1)
                            .frame(width: 5, height: 5)
                    }
                }
                .frame(width: openMuteColumnWidth, height: cellHeight)
            }
        }
    }

    // MARK: - Fretboard (Canvas)

    private var fretboardCanvas: some View {
        Canvas { ctx, size in
            let cW = size.width  / CGFloat(visibleFretCount)
            let cH = size.height / CGFloat(stringCount)

            // 1. 지판 배경
            ctx.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .color(fretboardBg)
            )

            // 2. 현 선 (가로, 상단=1번줄)
            for i in 0...stringCount {
                let y = CGFloat(i) * cH
                ctx.stroke(
                    Path { p in
                        p.move(to: .init(x: 0, y: y))
                        p.addLine(to: .init(x: size.width, y: y))
                    },
                    with: .color(fretLineColor.opacity(0.5)),
                    lineWidth: 0.5
                )
            }

            // 3. 프렛 선 (세로)
            for i in 0...visibleFretCount {
                let x = CGFloat(i) * cW
                let isNut = (i == 0 && voicing.baseFret == 1)
                ctx.stroke(
                    Path { p in
                        p.move(to: .init(x: x, y: 0))
                        p.addLine(to: .init(x: x, y: size.height))
                    },
                    with: .color(fretLineColor),
                    lineWidth: isNut ? 3.5 : 0.8
                )
            }

            // 4. 바레 (회색 둥근 막대)
            if let barre = barreRange {
                let x = CGFloat(barre.col) * cW + cW * 0.22
                let y = CGFloat(barre.fromRow) * cH + 1.5
                let w = cW * 0.56
                let h = CGFloat(barre.toRow - barre.fromRow + 1) * cH - 3
                ctx.fill(
                    Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: w / 2),
                    with: .color(fingerColor)
                )
            }

            // 5. 운지 점
            let r = min(cW, cH) * 0.33
            for strIdx in 0..<6 {
                guard strIdx < voicing.frets.count,
                      let fret = voicing.frets[strIdx], fret > 0 else { continue }
                let col = fret - voicing.baseFret
                guard col >= 0 && col < visibleFretCount else { continue }

                let row = 5 - strIdx
                let cx = (CGFloat(col) + 0.5) * cW
                let cy = (CGFloat(row) + 0.5) * cH
                let isRoot = (strIdx == rootStringIndex)

                // 바레 위치는 루트만 표시 (바레가 이미 덮고 있음)
                let inBarre = barreRange.map {
                    col == $0.col && row >= $0.fromRow && row <= $0.toRow
                } ?? false
                if inBarre && !isRoot { continue }

                ctx.fill(
                    Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                    with: .color(isRoot ? rootColor : fingerColor)
                )
            }
        }
        .frame(width: fretboardWidth, height: fretboardHeight)
    }

    // MARK: - Fret Number Row

    private var fretNumberRow: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: openMuteColumnWidth)
            ForEach(0..<visibleFretCount, id: \.self) { col in
                Text("\(voicing.baseFret + col)")
                    .font(.system(size: 7))
                    .foregroundStyle(Color.secondary)
                    .frame(width: cellWidth, height: 12)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ScrollView {
        VStack(alignment: .leading, spacing: 24) {
            Text("개방 코드").font(.headline).padding(.horizontal)
            LazyVGrid(columns: Array(repeating: .init(.flexible()), count: 4), spacing: 16) {
                ForEach(["C", "D", "E", "G", "A", "Am", "Em", "Dm"], id: \.self) { name in
                    let root = String(name.prefix(while: { $0.isLetter && $0.isUppercase || ($0.isLetter && $0.isLowercase && name.first?.isUppercase == true) }))
                    let quality = String(name.dropFirst(root.count == 0 ? 0 : root.count > 1 ? root.count : 1))
                    let cleanRoot: String = {
                        var r = ""
                        for c in name { if c.isUppercase || c == "b" || c == "#" { r.append(c) } else { break } }
                        return r.isEmpty ? "C" : r
                    }()
                    let cleanQuality = String(name.dropFirst(cleanRoot.count))
                    let voicings = GuitarChordDatabase.voicings(root: cleanRoot, quality: cleanQuality)
                    if let v = voicings.first {
                        GuitarChordDiagramView(voicing: v, chordName: name)
                    }
                }
            }
            .padding(.horizontal)

            Text("바레 코드").font(.headline).padding(.horizontal)
            LazyVGrid(columns: Array(repeating: .init(.flexible()), count: 4), spacing: 16) {
                ForEach(["Cm", "Fm", "Bbm", "Gm", "F", "Bb", "Db", "Ab"], id: \.self) { name in
                    let cleanRoot: String = {
                        var r = ""
                        for c in name { if c.isUppercase || c == "b" || c == "#" { r.append(c) } else { break } }
                        return r.isEmpty ? "C" : r
                    }()
                    let cleanQuality = String(name.dropFirst(cleanRoot.count))
                    let voicings = GuitarChordDatabase.voicings(root: cleanRoot, quality: cleanQuality)
                    if let v = voicings.first {
                        GuitarChordDiagramView(voicing: v, chordName: name)
                    }
                }
            }
            .padding(.horizontal)

            Text("여러 포지션 (C major)").font(.headline).padding(.horizontal)
            HStack(spacing: 20) {
                ForEach(Array(GuitarChordDatabase.voicings(root: "C", quality: "").enumerated()), id: \.offset) { i, v in
                    GuitarChordDiagramView(voicing: v, chordName: i == 0 ? "C (open)" : i == 1 ? "C (3fr)" : "C (8fr)")
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
    }
}
