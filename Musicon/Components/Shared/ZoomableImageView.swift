//
//  ZoomableImageView.swift
//  Musicon
//
//  핀·필기 오버레이를 포함한 확대/축소 가능 악보 이미지 뷰.
//  SheetMusicSection(Song)과 SetlistItemSheetMusicSection(SetlistItem) 양쪽에서 공유.
//

import SwiftUI
import PencilKit

struct ZoomableImageView: View {
    let image: UIImage
    var pins: [SectionPin] = []
    var chordPins: [ChordPin] = []
    var annotationDrawing: PKDrawing = PKDrawing()
    /// draw-time 캔버스 크기 — nil이면 현재 viewport 기반 fallback
    var storedAnnotationCanvasSize: CGSize? = nil
    /// 코드 핀 배지 탭 콜백 — nil이면 배지 터치 비활성
    var onChordPinTap: ((ChordPin) -> Void)? = nil
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(.systemGray6)

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width * max(1, scale),
                           height: geometry.size.height * max(1, scale))
                    .offset(offset)
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                let delta = value / lastScale
                                lastScale = value
                                scale = min(max(scale * delta, 1), 4)
                            }
                            .onEnded { _ in
                                lastScale = 1.0
                                if scale < 1 {
                                    withAnimation(.spring()) {
                                        scale = 1
                                        offset = .zero
                                    }
                                }
                            }
                    )
                    .gesture(
                        DragGesture(minimumDistance: scale > 1 ? 0 : 50)
                            .onChanged { value in
                                if scale > 1 {
                                    offset = CGSize(
                                        width: lastOffset.width + value.translation.width,
                                        height: lastOffset.height + value.translation.height
                                    )
                                }
                            }
                            .onEnded { _ in
                                if scale > 1 {
                                    lastOffset = offset
                                }
                            }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring()) {
                            if scale > 1.0 {
                                scale = 1.0
                                offset = .zero
                                lastOffset = .zero
                            } else {
                                scale = 2.0
                            }
                        }
                    }
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)

                // 핀 + 필기 오버레이 — scale/offset에 맞춰 이미지와 함께 이동
                let containerSize = CGSize(
                    width: geometry.size.width * max(1, scale),
                    height: geometry.size.height * max(1, scale)
                )
                let imageRect = renderedImageRect(imageSize: image.size, in: containerSize)
                let centerX = geometry.size.width / 2 + offset.width
                let centerY = geometry.size.height / 2 + offset.height
                let frameTLX = centerX - containerSize.width / 2
                let frameTLY = centerY - containerSize.height / 2

                // 필기 오버레이 — draw-time imageRect 기준으로 크롭 후 display imageRect에 표시
                if !annotationDrawing.strokes.isEmpty {
                    let canvasSize = storedAnnotationCanvasSize ?? imageRect.size
                    let drawTimeImageRect = renderedImageRect(imageSize: image.size, in: canvasSize)
                    let annotationImage = annotationDrawing.image(
                        from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                        scale: UIScreen.main.scale
                    )
                    Image(uiImage: annotationImage)
                        .resizable()
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: frameTLX + imageRect.midX, y: frameTLY + imageRect.midY)
                        .allowsHitTesting(false)
                }

                // 섹션 핀 오버레이
                ForEach(pins) { pin in
                    let pinX = frameTLX + imageRect.minX + pin.normalizedX * imageRect.width
                    let pinY = frameTLY + imageRect.minY + pin.normalizedY * imageRect.height
                    PinBadgeView(pin: pin)
                        .position(x: pinX, y: pinY)
                        .allowsHitTesting(false)
                }

                // 코드 핀 오버레이
                ForEach(chordPins) { pin in
                    let pinX = frameTLX + imageRect.minX + pin.normalizedX * imageRect.width
                    let pinY = frameTLY + imageRect.minY + pin.normalizedY * imageRect.height
                    ChordPinBadgeView(pin: pin, onTap: onChordPinTap.map { handler in { handler(pin) } })
                        .position(x: pinX, y: pinY)
                        .allowsHitTesting(onChordPinTap != nil)
                }
            }
        }
    }
}
