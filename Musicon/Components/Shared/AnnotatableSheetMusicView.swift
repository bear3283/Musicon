//
//  AnnotatableSheetMusicView.swift
//  Musicon
//
//  PencilKit 필기를 악보 이미지 위에 표시/편집하는 공유 컴포넌트.
//  Song 편집, SetlistItem 편집, 악보 보기 모드(SetlistSheetMusicView) 모두에서 사용.
//
//  좌표 공간 설계:
//  - 편집 시: PKCanvasView를 renderedImageRect 위에 배치 → 드로잉 좌표 = 이미지 표시 영역 기준
//  - 표시 시: drawing.image(from: imageRect.size) 로 UIImage 생성 후 동일 위치에 오버레이
//  ⚠️ 기기 회전 시 imageRect 크기가 달라지면 기존 드로잉 위치가 어긋날 수 있음 (MVP 허용 범위)
//

import SwiftUI
import PencilKit

// MARK: - PKCanvasView Wrapper

/// UIViewRepresentable으로 PKCanvasView를 SwiftUI에 통합.
/// isAnnotating == true일 때 PKToolPicker를 활성화하고 firstResponder 설정.
struct PKCanvasViewWrapper: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    let isAnnotating: Bool

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawing = drawing
        canvas.isOpaque = false
        canvas.backgroundColor = .clear
        // 악보(흰 배경) 위에 표시하므로 항상 라이트 모드 툴 피커 사용
        canvas.overrideUserInterfaceStyle = .light
        canvas.delegate = context.coordinator
        // 필기 진입 시 바로 펜 도구로 시작
        canvas.tool = PKInkingTool(.pen, color: .black, width: 3)
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        // 사용자 스트로크로 인한 delegate 콜백 → 바인딩 업데이트 → updateUIView 재호출의
        // 피드백 루프를 최상단에서 차단.
        // tool picker 코드도 스킵해야 매 스트로크마다 addObserver/setVisible/becomeFirstResponder가
        // 불필요하게 호출되어 발생하는 PencilKit 내부 AttributeGraph 사이클을 방지할 수 있음.
        if context.coordinator.skipNextUpdate {
            context.coordinator.skipNextUpdate = false
            return
        }

        // 툴 피커 활성/비활성 — isAnnotating이 변경될 때만 실행됨
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            let toolPicker = PKToolPicker.shared(for: window)
            if isAnnotating {
                toolPicker?.addObserver(canvas)
                toolPicker?.setVisible(true, forFirstResponder: canvas)
                // becomeFirstResponder는 뷰가 윈도우 계층에 완전히 추가된 뒤 호출해야
                // 첫 진입 시에도 PKToolPicker가 즉시 표시됨
                if !canvas.isFirstResponder {
                    DispatchQueue.main.async {
                        canvas.becomeFirstResponder()
                    }
                }
            } else {
                toolPicker?.setVisible(false, forFirstResponder: canvas)
                toolPicker?.removeObserver(canvas)
                canvas.resignFirstResponder()
            }
        }

        // 외부에서 drawing이 교체된 경우만 업데이트 (페이지 전환, 모드 진입)
        // PKDrawing equality가 빈 드로잉끼리 다르게 평가되는 버그 회피를 위해
        // stroke count 비교를 우선 체크
        let canvasCount = canvas.drawing.strokes.count
        let bindingCount = drawing.strokes.count
        let needsUpdate = canvasCount != bindingCount || (bindingCount > 0 && canvas.drawing != drawing)
        if needsUpdate {
            canvas.drawing = drawing
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: PKCanvasViewWrapper
        var skipNextUpdate = false

        init(_ parent: PKCanvasViewWrapper) {
            self.parent = parent
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            skipNextUpdate = true
            parent.drawing = canvasView.drawing
        }
    }
}

// MARK: - Annotatable Sheet Music Page View

/// 악보 이미지 한 페이지에 핀 오버레이와 필기(PencilKit)를 합친 뷰.
///
/// 모드:
/// - isAnnotating == true  → PKCanvasView 활성, 핀 레이어 숨김 (드로잉 방해 방지)
/// - isAnnotating == false → 드로잉을 UIImage로 렌더링, 핀 레이어 표시
///
/// 사용처: ImageViewer (Song), SetlistItemImageViewer (SetlistItem), SetlistSheetMusicView (공연)
struct AnnotatableSheetMusicPageView: View {
    let image: UIImage
    let imageIndex: Int
    let pins: [SectionPin]
    let isAnnotating: Bool
    @Binding var drawing: PKDrawing
    /// 참조용 코드 핀 미리보기 (read-only, 필기 편집 중 흐리게 표시)
    var chordPins: [ChordPin] = []
    /// 필기 캔버스 크기(imageRect.size)를 외부로 전달 — 크로스 디바이스 재현용
    var onCanvasSizeResolved: ((CGSize) -> Void)? = nil
    /// 저장된 draw-time 캔버스 크기 — 뷰어 모드에서 정확한 오버레이 위치 재현용
    var storedAnnotationCanvasSize: CGSize? = nil

    /// 마지막으로 캡처된 draw-time 캔버스 크기.
    /// PKToolPicker 등장 전에 onAppear가 발생하므로 onChange(of: geo.size)로 지속 갱신.
    @State private var capturedCanvasSize: CGSize? = nil

    var body: some View {
        GeometryReader { geo in
            let imageRect = renderedImageRect(imageSize: image.size, in: geo.size)

            ZStack {
                Color(.systemGray6)

                // ① 배경 이미지
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // ② 필기 레이어
                if isAnnotating {
                    // 편집 모드: PKCanvasView를 이미지 표시 영역에 정확히 맞춤
                    PKCanvasViewWrapper(drawing: $drawing, isAnnotating: isAnnotating)
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: imageRect.midX, y: imageRect.midY)
                        .onAppear {
                            capturedCanvasSize = imageRect.size
                            onCanvasSizeResolved?(imageRect.size)
                        }
                } else if !drawing.strokes.isEmpty {
                    // 뷰어 모드: 정확한 draw-time 캔버스 기준으로 오버레이
                    let canvasSize = capturedCanvasSize ?? storedAnnotationCanvasSize ?? imageRect.size
                    let drawTimeImageRect = renderedImageRect(imageSize: image.size, in: canvasSize)
                    let annotationImage = drawing.image(
                        from: CGRect(origin: drawTimeImageRect.origin, size: drawTimeImageRect.size),
                        scale: UIScreen.main.scale
                    )
                    Image(uiImage: annotationImage)
                        .resizable()
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: imageRect.midX, y: imageRect.midY)
                        .allowsHitTesting(false)
                }

                // ③ 섹션 핀 레이어 (필기 편집 중에도 참조용으로 표시, 터치는 불가)
                if !pins.isEmpty {
                    ForEach(pins) { pin in
                        PinBadgeView(pin: pin)
                            .position(
                                x: imageRect.minX + pin.normalizedX * imageRect.width,
                                y: imageRect.minY + pin.normalizedY * imageRect.height
                            )
                            .allowsHitTesting(false)
                            .opacity(isAnnotating ? 0.55 : 1.0)
                    }
                }

                // ③ 코드 핀 레이어 (필기 편집 중 참조용으로 표시, 터치는 불가)
                ForEach(chordPins) { pin in
                    ChordPinBadgeView(pin: pin)
                        .position(
                            x: imageRect.minX + pin.normalizedX * imageRect.width,
                            y: imageRect.minY + pin.normalizedY * imageRect.height
                        )
                        .allowsHitTesting(false)
                        .opacity(isAnnotating ? 0.55 : 1.0)
                }
            }
            // PKToolPicker 등장/소멸로 geo.size 변경 시 캔버스 크기 재캡처
            // → onAppear는 ToolPicker 표시 전에 발생하므로 변경 추적이 필수
            .onChange(of: geo.size) { _, newSize in
                if isAnnotating {
                    let newImageRect = renderedImageRect(imageSize: image.size, in: newSize)
                    // 동일한 크기로 중복 호출 방지 (AttributeGraph 사이클 억제)
                    if newImageRect.size != capturedCanvasSize {
                        capturedCanvasSize = newImageRect.size
                        onCanvasSizeResolved?(newImageRect.size)
                    }
                }
            }
        }
        .background(Color(.systemGray6))
    }
}
