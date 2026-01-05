//
//  SetlistPDFRenderer.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  PDF generation for setlists with landscape A4 layout
//

import UIKit
import SwiftUI

class SetlistPDFRenderer {
    let setlist: Setlist
    private let settings = PDFExportSettings.shared

    init(setlist: Setlist) {
        self.setlist = setlist
    }

    @MainActor
    func generatePDF(layout: PDFLayout = .landscape2Column) -> URL? {
        print("📄 Starting PDF generation for setlist: \(setlist.title)")
        print("📄 Layout: \(layout.displayName)")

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
                // 세로 1단 레이아웃
                let columnWidth = pageWidth - margin * 2

                while slotIndex < slots.count {
                    context.beginPage()

                    // 헤더 그리기
                    self.drawHeader(
                        pageWidth: pageWidth,
                        margin: margin,
                        headerFont: headerFont
                    )

                    let contentStartY = margin + 20

                    // 전체 너비 슬롯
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
            }
        }

        // 임시 파일로 저장
        let fileName = "\(setlist.title).pdf"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        print("📄 PDF data size: \(data.count) bytes")
        print("📄 Attempting to save to: \(tempURL.path)")

        do {
            try data.write(to: tempURL)
            print("✅ PDF saved successfully at: \(tempURL.path)")
            return tempURL
        } catch {
            print("❌ PDF 저장 실패: \(error.localizedDescription)")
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
        isFirstSheet: Bool
    ) {
        var currentY = y

        // 첫 번째 악보일 때만 곡 정보 표시
        if isFirstSheet {
            let sortedItems = (item.setlist?.items ?? []).sorted { $0.order < $1.order }
            let songNumber = (sortedItems.firstIndex(where: { $0.id == item.id }) ?? 0) + 1

            // 1행: 번호 + 제목 + 기본 정보
            var firstLineParts: [String] = []

            // 곡 번호
            if settings.includeSongNumber {
                firstLineParts.append("\(songNumber).")
            }

            // 곡 제목
            if settings.includeSongTitle {
                firstLineParts.append(item.title)
            }

            // 상세 정보 (코드, 템포, 박자)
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

            // 첫 줄 구성
            if !firstLineParts.isEmpty {
                var firstLine = firstLineParts.joined(separator: " ")
                if !infoText.isEmpty {
                    firstLine += "  (\(infoText))"
                }

                let titleAttributes: [NSAttributedString.Key: Any] = [
                    .font: titleFont,
                    .foregroundColor: UIColor.black
                ]
                firstLine.draw(at: CGPoint(x: x, y: currentY), withAttributes: titleAttributes)
                currentY += 18
            }

            // 2행: 곡 구조 (자동 줄바꿈)
            if settings.includeSongStructure {
                let sortedSections = (item.sections ?? []).sorted { $0.order < $1.order }
                if !sortedSections.isEmpty {
                    let structureText = "구조: " + sortedSections.map { $0.displayLabel }.joined(separator: " → ")
                    let structureAttributes: [NSAttributedString.Key: Any] = [
                        .font: captionFont,
                        .foregroundColor: UIColor.darkGray
                    ]

                    // 텍스트가 컬럼 너비 안에서 필요한 높이 계산
                    let boundingRect = (structureText as NSString).boundingRect(
                        with: CGSize(width: width, height: .greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        attributes: structureAttributes,
                        context: nil
                    )

                    // 컬럼 너비 안에서 자동 줄바꿈되도록 그리기
                    let structureRect = CGRect(x: x, y: currentY, width: width, height: boundingRect.height)
                    (structureText as NSString).draw(in: structureRect, withAttributes: structureAttributes)

                    // 실제 텍스트 높이만큼 currentY 업데이트
                    currentY += boundingRect.height + 2
                }
            }

            // 곡 정보와 악보 사이 간격
            currentY += 5
        }

        // 악보 이미지
        var imageEndY = currentY
        if sheetIndex < item.sheetMusicImages.count {
            let imageData = item.sheetMusicImages[sheetIndex]
            if let uiImage = UIImage(data: imageData) {
                // 곡 메모를 위한 공간 예약 (메모가 있고 설정이 켜져 있을 경우)
                let notesHeight: CGFloat = (settings.includeSongNotes && item.notes != nil && !item.notes!.isEmpty) ? 40 : 0
                let availableHeight = y + height - currentY - notesHeight
                let imageRect = CGRect(x: x, y: currentY, width: width, height: availableHeight)

                // 이미지를 비율을 유지하면서 영역에 맞게 조정
                let imageAspect = uiImage.size.width / uiImage.size.height
                let rectAspect = imageRect.width / imageRect.height

                var drawRect = imageRect
                if imageAspect > rectAspect {
                    // 이미지가 더 넓음 - 너비에 맞춤
                    let newHeight = imageRect.width / imageAspect
                    drawRect = CGRect(
                        x: imageRect.minX,
                        y: imageRect.minY,
                        width: imageRect.width,
                        height: newHeight
                    )
                } else {
                    // 이미지가 더 높음 - 높이에 맞춤
                    let newWidth = imageRect.height * imageAspect
                    drawRect = CGRect(
                        x: imageRect.minX,
                        y: imageRect.minY,
                        width: newWidth,
                        height: imageRect.height
                    )
                }

                uiImage.draw(in: drawRect)
                imageEndY = drawRect.maxY
            }
        }

        // 곡 메모 (악보 이미지 밑에 표시)
        if settings.includeSongNotes, let notes = item.notes, !notes.isEmpty {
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

    private func drawHeader(
        pageWidth: CGFloat,
        margin: CGFloat,
        headerFont: UIFont
    ) {
        let headerY: CGFloat = margin

        // 설정에 따라 헤더 구성
        var headerParts: [String] = []

        // 세트리스트 제목
        if settings.includeSetlistTitle {
            headerParts.append(setlist.title)
        }

        // 공연 날짜
        if settings.includePerformanceDate, let performanceDate = setlist.performanceDate {
            headerParts.append(formatDate(performanceDate))
        }

        // 세트리스트 메모
        if settings.includeSetlistNotes, let notes = setlist.notes, !notes.isEmpty {
            headerParts.append("메모: \(notes)")
        }

        // 헤더가 비어있지 않으면 그리기
        if !headerParts.isEmpty {
            let headerText = headerParts.joined(separator: " | ")
            let headerAttributes: [NSAttributedString.Key: Any] = [
                .font: headerFont,
                .foregroundColor: UIColor.darkGray
            ]
            headerText.draw(at: CGPoint(x: margin, y: headerY), withAttributes: headerAttributes)
        }
    }

    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}
