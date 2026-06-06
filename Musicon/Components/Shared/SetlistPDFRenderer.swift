//
//  SetlistPDFRenderer.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  PDF generation for setlists with landscape A4 layout
//

import UIKit
import SwiftUI
import PencilKit

class SetlistPDFRenderer {
    let setlist: Setlist
    private let settings = PDFExportSettings.shared

    init(setlist: Setlist) {
        self.setlist = setlist
    }

    @MainActor
    func generatePDF(layout: PDFLayout = .landscape2Column) -> URL? {

        let pdfMetaData = [
            kCGPDFContextCreator: "Musicon",
            kCGPDFContextTitle: setlist.title
        ]
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        // 레이아웃에 따른 페이지 크기
        let pageSize = layout.pageSize
        let pageWidth = pageSize.width
        let pageHeight = pageSize.height
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { context in
            let margin: CGFloat = 30

            let headerFont = UIFont.systemFont(ofSize: 12, weight: .regular)
            let titleFont = UIFont.boldSystemFont(ofSize: 13)
            let bodyFont = UIFont.systemFont(ofSize: 12)
            let captionFont = UIFont.systemFont(ofSize: 12, weight: .regular)

            let sortedItems = (setlist.items ?? []).sorted { $0.order < $1.order }

            // 슬롯 배치: 각 슬롯은 곡 또는 추가 악보를 담을 수 있음
            var slots: [(item: SetlistItem, sheetIndex: Int)] = []

            for item in sortedItems {
                // 첫 번째 슬롯: 곡 정보 + 첫 악보
                slots.append((item: item, sheetIndex: 0))

                // 추가 악보들
                if item.sheetMusicImages.count > 1 {
                    for sheetIndex in 1..<item.sheetMusicImages.count {
                        slots.append((item: item, sheetIndex: sheetIndex))
                    }
                }
            }

            var slotIndex = 0

            // 레이아웃에 따라 다른 렌더링 로직
            switch layout {
            case .landscape2Column:
                // 가로 2단 레이아웃
                let columnWidth = (pageWidth - margin * 3) / 2

                while slotIndex < slots.count {
                    context.beginPage()

                    // 헤더 그리기
                    self.drawHeader(
                        pageWidth: pageWidth,
                        margin: margin,
                        headerFont: headerFont
                    )

                    let contentStartY = margin + 20

                    // 왼쪽 슬롯
                    if slotIndex < slots.count {
                        let slot = slots[slotIndex]
                        self.drawSlot(
                            item: slot.item,
                            sheetIndex: slot.sheetIndex,
                            x: margin,
                            y: contentStartY,
                            width: columnWidth,
                            height: pageHeight - contentStartY - margin,
                            titleFont: titleFont,
                            bodyFont: bodyFont,
                            captionFont: captionFont,
                            isFirstSheet: slot.sheetIndex == 0
                        )
                        slotIndex += 1
                    }

                    // 오른쪽 슬롯
                    if slotIndex < slots.count {
                        let slot = slots[slotIndex]
                        self.drawSlot(
                            item: slot.item,
                            sheetIndex: slot.sheetIndex,
                            x: margin * 2 + columnWidth,
                            y: contentStartY,
                            width: columnWidth,
                            height: pageHeight - contentStartY - margin,
                            titleFont: titleFont,
                            bodyFont: bodyFont,
                            captionFont: captionFont,
                            isFirstSheet: slot.sheetIndex == 0
                        )
                        slotIndex += 1
                    }
                }

            case .portrait1Column:
                // 세로 1단 레이아웃 — 헤더를 첫 줄에 인라인으로 통합
                let columnWidth = pageWidth - margin * 2
                let inlineHeader = self.buildHeaderText()

                while slotIndex < slots.count {
                    context.beginPage()

                    // 전체 너비 슬롯 (헤더는 drawSlot 첫 줄에 통합)
                    let slot = slots[slotIndex]
                    self.drawSlot(
                        item: slot.item,
                        sheetIndex: slot.sheetIndex,
                        x: margin,
                        y: margin,
                        width: columnWidth,
                        height: pageHeight - margin * 2,
                        titleFont: titleFont,
                        bodyFont: bodyFont,
                        captionFont: captionFont,
                        isFirstSheet: slot.sheetIndex == 0,
                        headerPrefix: slot.sheetIndex == 0 ? inlineHeader : nil
                    )
                    slotIndex += 1
                }
            }
        }

        // 임시 파일로 저장 (파일시스템에서 사용 불가한 문자 제거)
        let safeTitle = setlist.title
            .components(separatedBy: CharacterSet(charactersIn: "/\\:*?\"<>|"))
            .joined(separator: "-")
        let fileName = "\(safeTitle).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)


        do {
            try data.write(to: tempURL)
            return tempURL
        } catch {
            return nil
        }
    }

    private func drawSlot(
        item: SetlistItem,
        sheetIndex: Int,
        x: CGFloat,
        y: CGFloat,
        width: CGFloat,
        height: CGFloat,
        titleFont: UIFont,
        bodyFont: UIFont,
        captionFont: UIFont,
        isFirstSheet: Bool,
        headerPrefix: String? = nil
    ) {
        var currentY = y

        let isMultiSheet = item.sheetMusicImages.count > 1
        let sortedItems = (item.setlist?.items ?? []).sorted { $0.order < $1.order }
        let songNumber = (sortedItems.firstIndex(where: { $0.id == item.id }) ?? 0) + 1

        // 첫 번째 악보: 곡 번호 + 제목 + 상세 정보 전체 표시
        if isFirstSheet {
            // 1행: 번호 + 제목 + 기본 정보
            var firstLineParts: [String] = []

            if settings.includeSongNumber {
                firstLineParts.append("\(songNumber).")
            }
            if settings.includeSongTitle {
                firstLineParts.append(item.title)
            }

            var infoText = ""
            if settings.includeKey, let key = item.key {
                infoText += "코드: \(key)"
            }
            if settings.includeTempo, let tempo = item.tempo {
                if !infoText.isEmpty { infoText += " | " }
                infoText += "템포: \(tempo) BPM"
            }
            if settings.includeTimeSignature, let timeSignature = item.timeSignature {
                if !infoText.isEmpty { infoText += " | " }
                infoText += "박자: \(timeSignature)"
            }

            if !firstLineParts.isEmpty || headerPrefix != nil {
                var songPart = firstLineParts.joined(separator: " ")
                if !infoText.isEmpty {
                    songPart += "  (\(infoText))"
                }
                let firstLine: String
                if let prefix = headerPrefix, !prefix.isEmpty {
                    firstLine = songPart.isEmpty ? prefix : "\(prefix)  |  \(songPart)"
                } else {
                    firstLine = songPart
                }
                let titleAttributes: [NSAttributedString.Key: Any] = [
                    .font: titleFont,
                    .foregroundColor: UIColor.black
                ]
                firstLine.draw(at: CGPoint(x: x, y: currentY), withAttributes: titleAttributes)
                currentY += 18
            }
        }
        // 두 번째 이상 악보: 악보가 여러 장인 경우 곡 제목 + 페이지 표시
        else if isMultiSheet {
            var compactParts: [String] = []
            if settings.includeSongNumber { compactParts.append("\(songNumber).") }
            if settings.includeSongTitle  { compactParts.append(item.title) }
            compactParts.append("(\(sheetIndex + 1)/\(item.sheetMusicImages.count))")

            let compactLine = compactParts.joined(separator: " ")
            let compactAttrs: [NSAttributedString.Key: Any] = [
                .font: titleFont,
                .foregroundColor: UIColor.darkGray
            ]
            compactLine.draw(at: CGPoint(x: x, y: currentY), withAttributes: compactAttrs)
            currentY += 18
        }

        // 곡 구조: 첫 장이거나 악보가 여러 장인 경우 모든 슬롯에 표시 (연속 동일 섹션 ×N 묶음)
        if settings.includeSongStructure && (isFirstSheet || isMultiSheet) {
            let sortedSections = (item.sections ?? []).sorted { $0.order < $1.order }
            let runs = sortedSections.groupedConsecutive(
                by: { $0.displayLabel },
                id: { $0.id }
            )
            if !runs.isEmpty {
                let labelText = "순서: "
                let structureLabelFont = UIFont.systemFont(ofSize: 13, weight: .medium)
                let labelAttributes: [NSAttributedString.Key: Any] = [
                    .font: structureLabelFont,
                    .foregroundColor: UIColor.darkGray
                ]
                let labelSize = (labelText as NSString).size(withAttributes: labelAttributes)
                (labelText as NSString).draw(at: CGPoint(x: x, y: currentY), withAttributes: labelAttributes)

                var boxX = x + labelSize.width
                let boxHeight: CGFloat = 22
                let boxPadding: CGFloat = 8
                let arrowSpacing: CGFloat = 5
                var currentRowY = currentY
                let rowStartX = boxX

                for (index, run) in runs.enumerated() {
                    let section = run.representative
                    let sectionText = run.count > 1
                        ? "\(section.displayLabel) ×\(run.count)"
                        : section.displayLabel
                    let textAttributes: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: 13, weight: .semibold),
                        .foregroundColor: UIColor.white
                    ]
                    let textSize = (sectionText as NSString).size(withAttributes: textAttributes)
                    let boxWidth = textSize.width + boxPadding * 2
                    let arrowWidth: CGFloat = index < runs.count - 1 ? 12 : 0
                    let totalItemWidth = boxWidth + arrowSpacing + arrowWidth + arrowSpacing

                    if boxX + totalItemWidth > x + width && boxX > rowStartX {
                        currentRowY += boxHeight + 5
                        boxX = x + labelSize.width
                    }

                    let sectionColor = self.getSectionUIColor(for: section)
                    let boxRect = CGRect(x: boxX, y: currentRowY, width: boxWidth, height: boxHeight)
                    let boxPath = UIBezierPath(roundedRect: boxRect, cornerRadius: 5)
                    sectionColor.setFill()
                    boxPath.fill()

                    let textX = boxX + boxPadding
                    let textY = currentRowY + (boxHeight - textSize.height) / 2
                    (sectionText as NSString).draw(at: CGPoint(x: textX, y: textY), withAttributes: textAttributes)

                    boxX += boxWidth + arrowSpacing

                    if index < runs.count - 1 {
                        let arrowAttributes: [NSAttributedString.Key: Any] = [
                            .font: UIFont.systemFont(ofSize: 13, weight: .medium),
                            .foregroundColor: UIColor.gray
                        ]
                        let arrowText = "→"
                        let arrowY = currentRowY + (boxHeight - 15) / 2
                        (arrowText as NSString).draw(at: CGPoint(x: boxX, y: arrowY), withAttributes: arrowAttributes)
                        boxX += arrowWidth + arrowSpacing
                    }
                }

                currentY = currentRowY + boxHeight + 6
            }
        }

        // 곡 정보와 악보 사이 간격
        if isFirstSheet || isMultiSheet {
            currentY += 5
        }

        // 악보 이미지
        var imageEndY = currentY
        if sheetIndex < item.sheetMusicImages.count {
            let imageData = item.sheetMusicImages[sheetIndex]
            if let uiImage = UIImage(data: imageData) {
                // 곡 메모를 위한 공간 예약: SetlistItem.notes 우선, 없으면 원곡 notes fallback
                let reservedNotes = item.notes?.isEmpty == false ? item.notes : item.originalSong?.notes
                let notesHeight: CGFloat = (settings.includeSongNotes && !(reservedNotes ?? "").isEmpty) ? 40 : 0
                let availableHeight = y + height - currentY - notesHeight
                let imageRect = CGRect(x: x, y: currentY, width: width, height: availableHeight)

                // 이미지를 비율을 유지하면서 영역에 맞게 조정
                let imageAspect = uiImage.size.width / uiImage.size.height
                let rectAspect = imageRect.width / imageRect.height

                var drawRect = imageRect
                if imageAspect > rectAspect {
                    // 이미지가 더 넓음 - 너비에 맞춤 (상단 정렬, 메모가 바로 아래 따라옴)
                    let newHeight = imageRect.width / imageAspect
                    drawRect = CGRect(
                        x: imageRect.minX,
                        y: imageRect.minY,
                        width: imageRect.width,
                        height: newHeight
                    )
                } else {
                    // 이미지가 더 높음 - 높이에 맞추고 가로 중앙정렬
                    let newWidth = imageRect.height * imageAspect
                    drawRect = CGRect(
                        x: imageRect.minX + (imageRect.width - newWidth) / 2,
                        y: imageRect.minY,
                        width: newWidth,
                        height: imageRect.height
                    )
                }

                uiImage.draw(in: drawRect)

                // 필기 오버레이 렌더링 (핀 아래 레이어)
                // 드로잉은 전체화면 뷰어 좌표계로 저장됨 → UIScreen 기반으로 원래 캔버스 크기 추정 후 PDF 영역에 맞게 그림
                let annotationDrawing = item.annotation(forImageIndex: sheetIndex)
                if !annotationDrawing.strokes.isEmpty {
                    let canvasSize = item.annotationCanvasSize(forImageIndex: sheetIndex)
                        ?? annotationCanvasSize()
                    let drawTimeImageRect = renderedImageRect(imageSize: uiImage.size, in: canvasSize)
                    let annotationImage = annotationDrawing.image(
                        from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                        scale: 2.0
                    )
                    annotationImage.draw(in: drawRect)
                }

                // 섹션 핀 렌더링
                let pdfPins = item.sectionPins.filter { $0.imageIndex == sheetIndex }
                for pin in pdfPins {
                    let pinX = drawRect.minX + pin.normalizedX * drawRect.width
                    let pinY = drawRect.minY + pin.normalizedY * drawRect.height
                    let pinColor = UIColor(Color(hex: pin.colorHex))

                    // 폰 화면과 동일한 크기 기준 (12pt × pin.scale × PDF 핀 크기 설정)
                    let effectiveScale = CGFloat(pin.scale) * CGFloat(settings.pinSizeMultiplier)
                    let label = pin.label as NSString
                    let badgeFontSize = max(8, 12 * effectiveScale)
                    let badgeFont = UIFont.boldSystemFont(ofSize: badgeFontSize)
                    let textAttrs: [NSAttributedString.Key: Any] = [
                        .font: badgeFont,
                        .foregroundColor: UIColor.white
                    ]
                    let pH: CGFloat = 8 * effectiveScale
                    let pV: CGFloat = 4 * effectiveScale
                    let maxBadgeWidth: CGFloat = 180 * effectiveScale

                    // 긴 레이블은 maxBadgeWidth 안에서 줄바꿈
                    let textBoundingWidth = maxBadgeWidth - pH * 2
                    let textBoundingSize = CGSize(width: textBoundingWidth, height: .greatestFiniteMagnitude)
                    let textRect = label.boundingRect(
                        with: textBoundingSize,
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: textAttrs,
                        context: nil
                    )
                    let textSize = CGSize(
                        width: ceil(textRect.width),
                        height: ceil(textRect.height)
                    )
                    let badgeW = min(textSize.width + pH * 2, maxBadgeWidth)
                    let badgeH = textSize.height + pV * 2
                    let badgeRect = CGRect(
                        x: pinX - badgeW / 2,
                        y: pinY - badgeH / 2,
                        width: badgeW,
                        height: badgeH
                    )
                    let cornerR = 6 * effectiveScale
                    let path = UIBezierPath(roundedRect: badgeRect, cornerRadius: cornerR)
                    pinColor.withAlphaComponent(0.9).setFill()
                    path.fill()
                    label.draw(
                        in: CGRect(x: badgeRect.minX + pH, y: badgeRect.minY + pV,
                                   width: textSize.width, height: textSize.height),
                        withAttributes: textAttrs
                    )
                }

                // 코드 핀 렌더링
                let pdfChordPins = item.chordPins.filter { $0.imageIndex == sheetIndex }
                for pin in pdfChordPins {
                    let pinX = drawRect.minX + pin.normalizedX * drawRect.width
                    let pinY = drawRect.minY + pin.normalizedY * drawRect.height
                    let effectiveScale = CGFloat(pin.scale) * CGFloat(settings.pinSizeMultiplier)
                    let badgeFontSize = max(8, 12 * effectiveScale)
                    let badgeFont = UIFont.boldSystemFont(ofSize: badgeFontSize)
                    let separatorAttrs: [NSAttributedString.Key: Any] = [
                        .font: badgeFont,
                        .foregroundColor: UIColor.white.withAlphaComponent(0.55)
                    ]
                    let textAttrs: [NSAttributedString.Key: Any] = [
                        .font: badgeFont,
                        .foregroundColor: UIColor.white
                    ]
                    let pH: CGFloat = 10 * effectiveScale
                    let pV: CGFloat = 5 * effectiveScale

                    // 전체 배지 너비 계산
                    var totalTextWidth: CGFloat = 0
                    for (i, chord) in pin.chords.enumerated() {
                        if i > 0 {
                            totalTextWidth += ("·" as NSString).size(withAttributes: separatorAttrs).width + 5 * effectiveScale
                        }
                        totalTextWidth += (chord as NSString).size(withAttributes: textAttrs).width
                    }
                    let textHeight = badgeFont.lineHeight
                    let badgeW = totalTextWidth + pH * 2
                    let badgeH = textHeight + pV * 2
                    let badgeRect = CGRect(
                        x: pinX - badgeW / 2,
                        y: pinY - badgeH / 2,
                        width: badgeW,
                        height: badgeH
                    )
                    let cornerR = 8 * effectiveScale
                    let path = UIBezierPath(roundedRect: badgeRect, cornerRadius: cornerR)
                    UIColor(Color.accentGold).withAlphaComponent(0.9).setFill()
                    path.fill()

                    // 코드명 순서대로 그리기
                    var curX = badgeRect.minX + pH
                    let textY = badgeRect.minY + pV
                    for (i, chord) in pin.chords.enumerated() {
                        if i > 0 {
                            let sep = "·" as NSString
                            let sepW = sep.size(withAttributes: separatorAttrs).width
                            sep.draw(at: CGPoint(x: curX, y: textY), withAttributes: separatorAttrs)
                            curX += sepW + 5 * effectiveScale
                        }
                        let chordStr = chord as NSString
                        chordStr.draw(at: CGPoint(x: curX, y: textY), withAttributes: textAttrs)
                        curX += chordStr.size(withAttributes: textAttrs).width
                    }
                }

                imageEndY = drawRect.maxY
            }
        }

        // 곡 메모 (악보 이미지 밑에 표시): SetlistItem.notes 우선, 없으면 원곡 notes fallback
        let effectiveNotes = item.notes?.isEmpty == false ? item.notes : item.originalSong?.notes
        if settings.includeSongNotes, let notes = effectiveNotes, !notes.isEmpty {
            let notesY = imageEndY + 10
            let notesText = "메모: \(notes)"
            let notesAttributes: [NSAttributedString.Key: Any] = [
                .font: captionFont,
                .foregroundColor: UIColor.darkGray
            ]
            let notesRect = CGRect(x: x, y: notesY, width: width, height: 30)
            notesText.draw(in: notesRect, withAttributes: notesAttributes)
        }
    }

    /// 페이지 상단 헤더 텍스트 생성 (landscape 2-column용)
    private func drawHeader(
        pageWidth: CGFloat,
        margin: CGFloat,
        headerFont: UIFont
    ) {
        let headerText = buildHeaderText()
        guard !headerText.isEmpty else { return }
        let headerAttributes: [NSAttributedString.Key: Any] = [
            .font: headerFont,
            .foregroundColor: UIColor.darkGray
        ]
        headerText.draw(at: CGPoint(x: margin, y: margin), withAttributes: headerAttributes)
    }

    /// 콘티 제목/날짜/메모를 " | " 로 합친 문자열 반환
    private func buildHeaderText() -> String {
        var parts: [String] = []
        if settings.includeSetlistTitle {
            parts.append(setlist.title)
        }
        if settings.includePerformanceDate, let date = setlist.performanceDate {
            parts.append(formatDate(date))
        }
        if settings.includeSetlistNotes, let notes = setlist.notes, !notes.isEmpty {
            parts.append("메모: \(notes)")
        }
        return parts.joined(separator: " | ")
    }

    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }

    /// 섹션의 UIColor 가져오기 (SwiftUI Color 변환 없이 직접 UIColor 사용)
    private func getSectionUIColor(for section: SetlistItemSection) -> UIColor {
        let sectionType = section.type ?? .verse

        switch sectionType {
        case .verse:        return UIColor(red: 0.2, green: 0.6, blue: 0.8, alpha: 1.0)
        case .chorus:       return UIColor(red: 0.9, green: 0.7, blue: 0.2, alpha: 1.0)
        case .preChorus:    return UIColor(red: 0.9, green: 0.3, blue: 0.5, alpha: 1.0)
        case .bridge:       return UIColor(red: 0.9, green: 0.5, blue: 0.2, alpha: 1.0)
        case .intro:        return UIColor(red: 0.2, green: 0.4, blue: 0.9, alpha: 1.0)
        case .outro:        return UIColor(red: 0.2, green: 0.7, blue: 0.4, alpha: 1.0)
        case .instrumental: return UIColor(red: 0.6, green: 0.2, blue: 0.8, alpha: 1.0)
        case .custom:       return UIColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1.0)
        }
    }
}
