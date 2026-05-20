//
//  SectionGrouping.swift
//  Musicon
//
//  연속된 동일 섹션을 묶어서 표시하기 위한 헬퍼.
//  표시(View) 모드 전용 — 편집/순서 변경 화면은 개별 섹션 유지.
//
//  예: V V C C V C C  →  [V×2, C×2, V×1, C×2]
//

import Foundation

struct SectionRun<Element> {
    let representative: Element  // 첫 섹션 (색·라벨 기준)
    let count: Int                // 연속 개수
    let memberIDs: [UUID]          // 묶인 모든 섹션의 UUID (탭 시 첫 멤버 진입에 사용)
}

extension Array {
    /// 인접한 동일 키 요소를 묶어 SectionRun 배열을 반환.
    /// - Parameters:
    ///   - key: 동일 판정에 쓰일 키 (보통 displayLabel)
    ///   - id:  각 요소의 UUID 추출 클로저
    func groupedConsecutive<K: Hashable>(
        by key: (Element) -> K,
        id: (Element) -> UUID
    ) -> [SectionRun<Element>] {
        var result: [SectionRun<Element>] = []
        var i = 0
        while i < count {
            let head = self[i]
            let headKey = key(head)
            var ids: [UUID] = [id(head)]
            var j = i + 1
            while j < count, key(self[j]) == headKey {
                ids.append(id(self[j]))
                j += 1
            }
            result.append(SectionRun(representative: head, count: j - i, memberIDs: ids))
            i = j
        }
        return result
    }
}

extension SectionRun {
    /// "V" 또는 "V ×2" 형식의 표시 라벨
    func displayText(baseLabel: String) -> String {
        count > 1 ? "\(baseLabel) ×\(count)" : baseLabel
    }
}
