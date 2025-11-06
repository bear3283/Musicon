//
//  LinkDetectionHelper.swift
//  Musicon
//
//  Created by Claude Code on 2025-10-30.
//  Automatically detect and make URLs clickable in text
//

import Foundation
import SwiftUI

extension String {
    /// URL을 감지하고 클릭 가능한 AttributedString으로 변환
    /// - Returns: 링크가 활성화된 AttributedString
    func detectLinks() -> AttributedString {
        var attributedString = AttributedString(self)

        // NSDataDetector로 URL 감지
        guard let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) else {
            return attributedString
        }

        let matches = detector.matches(
            in: self,
            options: [],
            range: NSRange(self.startIndex..., in: self)
        )

        // 각 매치된 URL에 대해 링크 속성 추가
        for match in matches {
            guard let _ = Range(match.range, in: self),
                  let url = match.url,
                  let attributedRange = Range(match.range, in: attributedString) else {
                continue
            }

            // 링크 속성 설정
            attributedString[attributedRange].link = url
            attributedString[attributedRange].foregroundColor = .blue
            attributedString[attributedRange].underlineStyle = .single
        }

        return attributedString
    }

    /// URL이 포함되어 있는지 확인
    /// - Returns: URL이 있으면 true
    func containsURL() -> Bool {
        guard let detector = try? NSDataDetector(
            types: NSTextCheckingResult.CheckingType.link.rawValue
        ) else {
            return false
        }

        let range = NSRange(self.startIndex..., in: self)
        return detector.firstMatch(in: self, options: [], range: range) != nil
    }
}
