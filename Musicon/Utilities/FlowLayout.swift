//
//  FlowLayout.swift
//  Musicon
//
//  Created by bear on 10/14/25.
//

import SwiftUI

// MARK: - 컨테이너 가용 폭 측정용 (구조 편집에서 박스 폭을 동적 계산)
struct FlowAvailableWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

// MARK: - FlowLayout for wrapping sections
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing,
            lineSpacing: lineSpacing
        )
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing,
            lineSpacing: lineSpacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.frames[index].minX,
                                     y: bounds.minY + result.frames[index].minY),
                         proposal: .unspecified)
        }
    }

    struct FlowResult {
        var frames: [CGRect] = []
        var size: CGSize = .zero

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat, lineSpacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0
            var lineStartIndex = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if currentX + size.width > maxWidth && currentX > 0 {
                    // 현재 줄의 뷰들을 줄 높이 기준으로 수직 중앙 정렬
                    for j in lineStartIndex..<frames.count {
                        let offset = (lineHeight - frames[j].height) / 2
                        frames[j] = CGRect(
                            x: frames[j].minX,
                            y: currentY + offset,
                            width: frames[j].width,
                            height: frames[j].height
                        )
                    }
                    currentX = 0
                    currentY += lineHeight + lineSpacing
                    lineHeight = 0
                    lineStartIndex = frames.count
                }

                frames.append(CGRect(x: currentX, y: currentY, width: size.width, height: size.height))
                lineHeight = max(lineHeight, size.height)
                currentX += size.width + spacing
            }

            // 마지막 줄 수직 중앙 정렬
            for j in lineStartIndex..<frames.count {
                let offset = (lineHeight - frames[j].height) / 2
                frames[j] = CGRect(
                    x: frames[j].minX,
                    y: currentY + offset,
                    width: frames[j].width,
                    height: frames[j].height
                )
            }

            self.size = CGSize(width: maxWidth, height: currentY + lineHeight)
        }
    }
}
