//
//  PDFLayout.swift
//  Musicon
//
//  Created by Claude Code on 2025-12-17.
//  PDF layout configuration
//

import Foundation
import CoreGraphics

/// PDF 레이아웃 타입
enum PDFLayout: String, CaseIterable {
    case landscape2Column = "가로 2단"
    case portrait1Column = "세로 1단"

    /// 레이아웃 이름
    var displayName: String {
        rawValue
    }

    /// 레이아웃 설명
    var description: String {
        switch self {
        case .landscape2Column:
            return "한 페이지에 2곡씩, 작은 악보"
        case .portrait1Column:
            return "한 페이지에 1곡씩, 큰 악보"
        }
    }

    /// 페이지 크기 (A4 기준)
    var pageSize: CGSize {
        switch self {
        case .landscape2Column:
            // A4 가로 (Landscape)
            return CGSize(width: 842, height: 595)
        case .portrait1Column:
            // A4 세로 (Portrait)
            return CGSize(width: 595, height: 842)
        }
    }

    /// 페이지당 컬럼 수
    var columnsPerPage: Int {
        switch self {
        case .landscape2Column:
            return 2
        case .portrait1Column:
            return 1
        }
    }

    /// 아이콘
    var icon: String {
        switch self {
        case .landscape2Column:
            return "rectangle.split.2x1"
        case .portrait1Column:
            return "doc.text"
        }
    }
}
