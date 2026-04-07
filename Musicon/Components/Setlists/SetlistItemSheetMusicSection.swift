//
//  SetlistItemSheetMusicSection.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Updated on 2026-03-26 — SetlistItemImageViewer + SetlistItemSectionStructureHeader 분리
//
//  Sub-views (separate files):
//  - SetlistItemImageViewer.swift
//

import SwiftUI
import SwiftData
import PencilKit

struct SetlistItemSheetMusicSection: View {
    let item: SetlistItem

    @State private var selectedImageIndex: Int? = nil

    private func calculatedHeight(for availableWidth: CGFloat) -> CGFloat {
        let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg
        let count = item.sheetMusicImages.count
        let interSpacing: CGFloat = 12
        let totalSpacing = interSpacing * CGFloat(max(0, count - 1))
        let perImageWidth = count > 1
            ? max((availableWidth - paddingOffset * 2 - totalSpacing) / CGFloat(count), 150)
            : (availableWidth - paddingOffset * 2)

        let aspectRatio: CGFloat
        if let firstImageData = item.sheetMusicImages.first,
           let firstImage = UIImage(data: firstImageData) {
            aspectRatio = firstImage.size.height / firstImage.size.width
        } else {
            aspectRatio = 1.5
        }

        let naturalHeight = perImageWidth * aspectRatio
        return max(min(naturalHeight, 700), 200)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 헤더
            Text(LocalizedString.sheetMusicSectionTitle.localized)
                .font(.headline)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

            if item.sheetMusicImages.isEmpty {
                // 빈 상태
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.sheetMusicEmpty.localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.sheetMusicEmptyFromOriginal.localized)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            } else {
                // 악보 이미지 ScrollView
                let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg

                GeometryReader { geometry in
                    let count = item.sheetMusicImages.count
                    let interSpacing: CGFloat = 12
                    let totalSpacing = interSpacing * CGFloat(max(0, count - 1))
                    let perImageWidth: CGFloat = count > 1
                        ? max((geometry.size.width - paddingOffset * 2 - totalSpacing) / CGFloat(count), 150)
                        : (geometry.size.width - paddingOffset * 2)
                    let height = calculatedHeight(for: geometry.size.width)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: interSpacing) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Button {
                                        selectedImageIndex = index
                                    } label: {
                                        // .center 정렬: scaledToFit 이미지가 중앙 배치 → renderedImageRect 좌표와 일치
                                        ZStack(alignment: .center) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFit()

                                            let containerSize = CGSize(width: perImageWidth, height: height)
                                            let imageRect = renderedImageRect(imageSize: uiImage.size, in: containerSize)

                                            // 필기 오버레이
                                            let annotationDrawing = item.annotation(forImageIndex: index)
                                            if !annotationDrawing.strokes.isEmpty {
                                                // 크로스 디바이스 정확한 위치
                                                let canvasSize = item.annotationCanvasSize(forImageIndex: index)
                                                    ?? annotationCanvasSize()
                                                let drawTimeImageRect = renderedImageRect(imageSize: uiImage.size, in: canvasSize)
                                                let annotationImage = annotationDrawing.image(
                                                    from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                                                    scale: UIScreen.main.scale
                                                )
                                                Image(uiImage: annotationImage)
                                                    .resizable()
                                                    .frame(width: imageRect.width, height: imageRect.height)
                                                    .position(x: imageRect.midX, y: imageRect.midY)
                                                    .allowsHitTesting(false)
                                            }

                                            // 섹션 핀 오버레이
                                            let pins = item.pins(forImageIndex: index)
                                            ForEach(pins) { pin in
                                                PinBadgeView(pin: pin, baseScale: 0.75)
                                                    .position(
                                                        x: imageRect.minX + pin.normalizedX * imageRect.width,
                                                        y: imageRect.minY + pin.normalizedY * imageRect.height
                                                    )
                                                    .allowsHitTesting(false)
                                            }

                                            // 코드 핀 오버레이
                                            let chordPins = item.chordPins(forImageIndex: index)
                                            ForEach(chordPins) { pin in
                                                ChordPinBadgeView(pin: pin, baseScale: 0.75)
                                                    .position(
                                                        x: imageRect.minX + pin.normalizedX * imageRect.width,
                                                        y: imageRect.minY + pin.normalizedY * imageRect.height
                                                    )
                                                    .allowsHitTesting(false)
                                            }
                                        }
                                        .frame(width: perImageWidth, height: height)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(LocalizedString.sheetMusicImageA11y.localized(index + 1))
                                    .accessibilityHint(LocalizedString.sheetMusicImageZoomHint.localized)
                                }
                            }
                        }
                        .padding(.horizontal, paddingOffset)
                    }
                    .frame(height: height)
                }
                .frame(height: calculatedHeight(for: (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390))
            }
        }
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(item: Binding(
                        get: { selectedImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(
                                item: item,
                                images: item.sheetMusicImages,
                                currentIndex: editIndex.index
                            )
                        }
                    }
            } else {
                // iPhone: sheet with large detent
                Color.clear
                    .sheet(item: Binding(
                        get: { selectedImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(
                                item: item,
                                images: item.sheetMusicImages,
                                currentIndex: editIndex.index
                            )
                            .presentationDetents([.large])
                            .presentationDragIndicator(.hidden)
                        }
                    }
            }
        }
    }
}

// Helper struct for sheet presentation
struct SheetMusicEditIndex: Identifiable {
    // 안정적인 id: UUID() 사용 시 item 변경 → 부모 재렌더링 → 새 UUID → sheet dismiss 버그
    var id: Int { index }
    let index: Int
}
