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
///
/// ⚠️ rawValue는 한국어지만 **건드리지 말 것.**
/// `@AppStorage("pdfExportLayout")`의 저장값으로 쓰이고 있어서, 바꾸면 기존 사용자가
/// 마지막으로 고른 레이아웃을 잃는다. 화면에 보이는 문자열은 displayName이 담당한다.
enum PDFLayout: String, CaseIterable {
    case landscape2Column = "가로 2단"
    case portrait1Column = "세로 1단"

    /// 레이아웃 이름
    ///
    /// 예전엔 rawValue를 그대로 반환해서 **10개 언어 전부 한국어로 나왔다.**
    var displayName: String {
        switch self {
        case .landscape2Column:
            return LocalizedString.pdfLayoutLandscape2Column.localized
        case .portrait1Column:
            return LocalizedString.pdfLayoutPortrait1Column.localized
        }
    }

    /// 레이아웃 설명
    var description: String {
        switch self {
        case .landscape2Column:
            return LocalizedString.pdfLayoutLandscape2ColumnDesc.localized
        case .portrait1Column:
            return LocalizedString.pdfLayoutPortrait1ColumnDesc.localized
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
