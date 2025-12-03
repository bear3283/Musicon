//
//  DrawingCanvasView.swift
//  Musicon
//
//  Created by Claude on 11/10/25.
//
//  ⚠️ TEMPORARILY DISABLED - PencilKit features commented out for this release
//  TO ENABLE: Remove the /* */ comment blocks below

/*
import SwiftUI
import PencilKit

/// PencilKit 캔버스를 SwiftUI에서 사용하기 위한 래퍼
struct DrawingCanvasView: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView
    @Binding var selectedTool: PKInkingTool
    @Binding var isErasing: Bool

    let onDrawingChanged: () -> Void

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.drawingPolicy = .anyInput // 펜슬 + 터치 모두 허용
        canvasView.tool = selectedTool
        canvasView.delegate = context.coordinator

        // 펜슬 우선 모드 설정
        canvasView.drawingPolicy = .pencilOnly // 펜슬만 드로잉

        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        // 도구 변경 반영
        if isErasing {
            uiView.tool = PKEraserTool(.bitmap)
        } else {
            uiView.tool = selectedTool
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onDrawingChanged: onDrawingChanged)
    }

    class Coordinator: NSObject, PKCanvasViewDelegate {
        let onDrawingChanged: () -> Void

        init(onDrawingChanged: @escaping () -> Void) {
            self.onDrawingChanged = onDrawingChanged
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onDrawingChanged()
        }
    }
}

/// 드래그 가능한 섹션 스티커 뷰
struct DraggableSectionSticker: View {
    @Binding var sticker: SectionSticker
    let geometrySize: CGSize
    let imageBounds: CGRect // 이미지 영역 제한
    let onDelete: () -> Void

    @State private var isDragging = false
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0

    var absoluteX: CGFloat {
        sticker.normalizedX * geometrySize.width
    }

    var absoluteY: CGFloat {
        sticker.normalizedY * geometrySize.height
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            // 스티커
            Text(sticker.label)
                .font(.body)
                .fontWeight(.bold)
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(hex: sticker.colorHex)?.opacity(0.85) ?? Color.accentGold.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                .fixedSize() // 텍스트가 모두 보이도록

            // 삭제 버튼
            Button(action: onDelete) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
                    .background(
                        Circle()
                            .fill(.red)
                            .frame(width: 20, height: 20)
                    )
            }
            .buttonStyle(.plain)
            .offset(x: 8, y: -8)
        }
        .scaleEffect(scale * (isDragging ? 1.05 : 1.0))
        .position(x: absoluteX, y: absoluteY)
        .gesture(
            DragGesture()
                .onChanged { value in
                    isDragging = true
                    // 이미지 영역 내로 제한
                    let newX = value.location.x
                    let newY = value.location.y

                    if imageBounds.contains(CGPoint(x: newX, y: newY)) {
                        sticker.normalizedX = min(max(newX / geometrySize.width, 0), 1)
                        sticker.normalizedY = min(max(newY / geometrySize.height, 0), 1)
                    }
                }
                .onEnded { _ in
                    isDragging = false
                }
        )
        .gesture(
            MagnificationGesture()
                .onChanged { value in
                    scale = lastScale * value
                }
                .onEnded { _ in
                    lastScale = scale
                    // 스티커 크기를 스케일에 따라 업데이트
                    sticker.width = 60 * scale
                    sticker.height = 40 * scale
                }
        )
    }
}
*/
