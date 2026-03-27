//
//  GuitarChordVoicing.swift
//  Musicon
//
//  기타 코드 운지법 데이터 구조
//

import Foundation

/// 기타 코드 하나의 운지법 포지션
struct GuitarChordVoicing {
    /// 6현 절대 프렛 번호 [6번줄(낮은E) → 1번줄(높은e)]
    /// nil = 뮤트(x), 0 = 개방현, 1~ = 프렛 번호
    let frets: [Int?]

    /// 손가락 번호 [6번줄 → 1번줄]
    /// 1=검지, 2=중지, 3=약지, 4=새끼, nil=뮤트 또는 개방
    let fingers: [Int?]

    /// 다이어그램 표시 시작 프렛 (사용된 최저 프렛)
    let baseFret: Int

    /// 바레 코드 여부
    var isBarre: Bool {
        guard let first = fingers.compactMap({ $0 }).first(where: { $0 == 1 }) else { return false }
        return fingers.compactMap({ $0 }).filter({ $0 == 1 }).count >= 2
    }
}
