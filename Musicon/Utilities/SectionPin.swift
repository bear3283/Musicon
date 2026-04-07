//
//  SectionPin.swift
//  Musicon
//
//  Normalized pin placement for sheet music images.
//  Coordinates stored as 0.0–1.0 fractions of image dimensions
//  so they remain correct across all device sizes and orientations.
//

import SwiftUI
import SwiftData
import Foundation
import PencilKit

// MARK: - SectionPin Model

struct SectionPin: Codable, Identifiable {
    var id: UUID = UUID()
    var imageIndex: Int
    var label: String
    var colorHex: String
    var normalizedX: Double  // 0.0 ~ 1.0 (이미지 너비 기준)
    var normalizedY: Double  // 0.0 ~ 1.0 (이미지 높이 기준)
    var scale: Double = 1.0  // 핀 개별 크기 (1.0 기본)
}

// MARK: - Geometry Helper

/// 필기 편집 뷰어(SetlistItemImageViewer)의 실제 가용 영역 크기 추정.
/// 필기는 뷰어의 geo.size 기반 imageRect 좌표계로 저장되므로,
/// 다른 화면에서 표시할 때도 동일한 reference size를 써야 위치가 정확함.
///
/// ⚠️ 기기별 fallback 전략:
/// - iPad: landscape 기준 고정 (iPad는 주로 가로 방향으로 필기/감상)
/// - iPhone: portrait 기준 고정 (iPhone sheet viewer는 항상 세로 방향)
/// annotationCanvasSizesJSON에 저장된 크기가 있으면 이 함수는 fallback으로만 사용됨.
func annotationCanvasSize() -> CGSize {
    guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
          let window = windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first else {
        let bounds = UIScreen.main.bounds
        if DeviceType.isIPad {
            let w = max(bounds.width, bounds.height)
            let h = min(bounds.width, bounds.height)
            return CGSize(width: w, height: h - 44 - 24)
        } else {
            let w = min(bounds.width, bounds.height)
            let h = max(bounds.width, bounds.height)
            return CGSize(width: w, height: h - 44 - 24)
        }
    }
    let screen = UIScreen.main.bounds
    let topInset = window.safeAreaInsets.top > 0 ? window.safeAreaInsets.top : 24
    let navigationBarHeight: CGFloat = 44

    if DeviceType.isIPad {
        // iPad: landscape 기준 고정 (iPad는 주로 가로 방향으로 필기/감상)
        let landscapeWidth = max(screen.width, screen.height)
        let landscapeHeight = min(screen.width, screen.height)
        return CGSize(width: landscapeWidth, height: landscapeHeight - topInset - navigationBarHeight)
    } else {
        // iPhone: portrait 기준 고정 (iPhone sheet viewer는 항상 세로 방향)
        let portraitWidth = min(screen.width, screen.height)
        let portraitHeight = max(screen.width, screen.height)
        return CGSize(width: portraitWidth, height: portraitHeight - topInset - navigationBarHeight)
    }
}

/// scaledToFit으로 표시할 때 이미지의 실제 렌더링 rect 계산 (컨테이너 좌상단 기준)
func renderedImageRect(imageSize: CGSize, in containerSize: CGSize) -> CGRect {
    guard imageSize.width > 0, imageSize.height > 0,
          containerSize.width > 0, containerSize.height > 0 else {
        return CGRect(origin: .zero, size: containerSize)
    }
    let imageRatio = imageSize.width / imageSize.height
    let containerRatio = containerSize.width / containerSize.height
    let renderedWidth: CGFloat
    let renderedHeight: CGFloat
    if imageRatio > containerRatio {
        renderedWidth = containerSize.width
        renderedHeight = containerSize.width / imageRatio
    } else {
        renderedHeight = containerSize.height
        renderedWidth = containerSize.height * imageRatio
    }
    return CGRect(
        x: (containerSize.width - renderedWidth) / 2,
        y: (containerSize.height - renderedHeight) / 2,
        width: renderedWidth,
        height: renderedHeight
    )
}

// MARK: - Pin Edit Buffer
//
// 편집 세션 동안 핀 변경사항을 누적하는 순수 클래스.
// ObservableObject/@Published가 아니므로 SwiftUI 재렌더링을 유발하지 않음.
// PinEditPageView가 @State displayPins로 UI를 관리하고,
// editBuffer는 모든 페이지의 변경사항을 누적했다가 완료 시 한 번에 저장함.
final class PinEditBuffer {
    var pins: [SectionPin]
    init(pins: [SectionPin] = []) {
        self.pins = pins
    }
}

// MARK: - Song Pin Helpers

extension Song {
    var sectionPins: [SectionPin] {
        get {
            guard let json = sectionPinsJSON,
                  let data = json.data(using: .utf8),
                  let pins = try? JSONDecoder().decode([SectionPin].self, from: data) else {
                return []
            }
            return pins
        }
        set {
            if newValue.isEmpty {
                sectionPinsJSON = nil
                return
            }
            guard let data = try? JSONEncoder().encode(newValue),
                  let json = String(data: data, encoding: .utf8) else { return }
            sectionPinsJSON = json
        }
    }

    func pins(forImageIndex index: Int) -> [SectionPin] {
        sectionPins.filter { $0.imageIndex == index }
    }
}

// MARK: - SetlistItem Pin Helpers

extension SetlistItem {
    var sectionPins: [SectionPin] {
        get {
            guard let json = sectionPinsJSON,
                  let data = json.data(using: .utf8),
                  let pins = try? JSONDecoder().decode([SectionPin].self, from: data) else {
                return []
            }
            return pins
        }
        set {
            if newValue.isEmpty {
                sectionPinsJSON = nil
                return
            }
            guard let data = try? JSONEncoder().encode(newValue),
                  let json = String(data: data, encoding: .utf8) else { return }
            sectionPinsJSON = json
        }
    }

    func pins(forImageIndex index: Int) -> [SectionPin] {
        sectionPins.filter { $0.imageIndex == index }
    }
}

// MARK: - Pin Badge View

struct PinBadgeView: View {
    let pin: SectionPin
    var isEditing: Bool = false
    var isSelected: Bool = false
    /// 썸네일 등 추가 축소 배율 (1.0 = 그대로, 0.6 = 썸네일용 소형)
    var baseScale: CGFloat = 1.0
    /// 삭제 콜백 — isEditing일 때 X 버튼에 연결
    var onDelete: (() -> Void)? = nil

    private var color: Color {
        Color(hex: pin.colorHex) ?? .accentGold
    }

    private var effectiveScale: CGFloat {
        CGFloat(pin.scale) * baseScale
    }

    @State private var showDeleteConfirm = false

    var body: some View {
        // 컬러 박스 + 라벨 — 박스 크기는 텍스트에 의해서만 결정
        Text(pin.label)
            .font(.system(size: max(8, 12 * effectiveScale), weight: .bold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineLimit(nil)
            .padding(.horizontal, 8 * effectiveScale)
            .padding(.vertical, 4 * effectiveScale)
            .background(color.opacity(0.9))
            .clipShape(RoundedRectangle(cornerRadius: 6 * effectiveScale))
            .overlay(
                RoundedRectangle(cornerRadius: 6 * effectiveScale)
                    .stroke(Color.white, lineWidth: isSelected ? 2 * effectiveScale : 0)
            )
            .shadow(
                color: isSelected ? Color.white.opacity(0.6) : .black.opacity(0.4),
                radius: isSelected ? 4 : 2,
                x: 0, y: isSelected ? 0 : 1
            )
            // 삭제 버튼 — 박스 레이아웃에 영향 없이 우측상단 모서리에 플로팅
            .overlay(alignment: .topTrailing) {
                if isEditing {
                    Button {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14 * effectiveScale))
                            .foregroundStyle(.white)
                            .background(Circle().fill(Color.red.opacity(0.9)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(LocalizedString.pinDeleteA11y.localized)
                    .offset(x: 10 * effectiveScale, y: -6 * effectiveScale)
                }
            }
        .frame(maxWidth: 180 * effectiveScale)
        .confirmationDialog(LocalizedString.pinDeleteConfirmMessage.localized, isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                onDelete?()
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        }
    }
}

// MARK: - Pin Type Picker
//
// 프리셋 + 커스텀 섹션 타입 선택 + 텍스트 입력
// ImageViewer / SetlistItemImageViewer 양쪽에서 공유

struct PinTypePicker: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomSectionType.order) private var customSectionTypes: [CustomSectionType]

    @Binding var activePinLabel: String
    @Binding var activePinColorHex: String
    @Binding var pinSize: Double
    /// 곡의 기존 구조 섹션 — 있으면 프리셋보다 먼저 표시됨
    var structureSections: [(label: String, colorHex: String)] = []
    @State private var selectedTypeId: String = ""

    private let presetTypes: [SectionType] = [
        .verse, .preChorus, .chorus, .bridge, .intro, .outro, .instrumental
    ]

    var body: some View {
        VStack(spacing: 0) {
            // ① 힌트 텍스트 (상단 고정)
            Text(LocalizedString.pinEditHint.localized)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .padding(.top, 7)
                .padding(.bottom, 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.ultraThinMaterial)

            // ② 섹션 타입 (가로 스크롤 한 줄)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // 곡 구조 섹션 (있을 때만, 프리셋보다 먼저)
                    if !structureSections.isEmpty {
                        ForEach(Array(structureSections.enumerated()), id: \.offset) { _, item in
                            let itemColor = Color(hex: item.colorHex) ?? .accentGold
                            let isSelected = selectedTypeId == "struct_\(item.label)"
                            Button {
                                selectedTypeId = "struct_\(item.label)"
                                activePinLabel = item.label
                                activePinColorHex = item.colorHex
                            } label: {
                                Text(item.label)
                                    .font(.callout.bold())
                                    .foregroundStyle(isSelected ? .white : itemColor)
                                    .frame(minWidth: 44)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(isSelected ? itemColor : itemColor.opacity(0.2))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isSelected ? Color.clear : itemColor.opacity(0.5), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        // 구분선
                        Color(.separator)
                            .frame(width: 1, height: 28)
                            .padding(.horizontal, 2)
                    }
                    // 프리셋
                    ForEach(presetTypes, id: \.self) { type in
                        let typeColor = type.color(context: modelContext)
                        let isSelected = selectedTypeId == type.rawValue
                        Button {
                            selectedTypeId = type.rawValue
                            activePinLabel = type.rawValue
                            activePinColorHex = typeColor.hexString
                        } label: {
                            Text(type.rawValue)
                                .font(.callout.bold())
                                .foregroundStyle(isSelected ? .white : typeColor)
                                .frame(minWidth: 44)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(isSelected ? typeColor : typeColor.opacity(0.2))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(isSelected ? Color.clear : typeColor.opacity(0.5), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    // 커스텀
                    ForEach(customSectionTypes) { type in
                        let typeColor = type.color
                        let isSelected = selectedTypeId == type.id.uuidString
                        Button {
                            selectedTypeId = type.id.uuidString
                            activePinLabel = type.buttonText ?? type.name
                            activePinColorHex = type.colorHex
                        } label: {
                            Text(type.buttonText ?? type.name)
                                .font(.callout.bold())
                                .foregroundStyle(isSelected ? .white : typeColor)
                                .frame(minWidth: 44)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(isSelected ? typeColor : typeColor.opacity(0.2))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(isSelected ? Color.clear : typeColor.opacity(0.5), lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .background(.ultraThinMaterial)

            // ③ 텍스트 입력 (레이블 직접 입력 / 멘트)
            HStack(spacing: 8) {
                Image(systemName: "pencil")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField(LocalizedString.pinDirectInputPlaceholder.localized, text: $activePinLabel)
                    .font(.subheadline)
                    .submitLabel(.done)
                if !activePinLabel.isEmpty {
                    Button {
                        activePinLabel = ""
                        selectedTypeId = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)

            // ④ 핀 크기 슬라이더
            HStack(spacing: 10) {
                Image(systemName: "textformat.size.smaller")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $pinSize, in: 0.6...2.0, step: 0.1)
                    .tint(.accentGold)
                Image(systemName: "textformat.size.larger")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
        }
    }
}

// MARK: - Pin Edit Page View
//
// 설계 원칙:
// - @State displayPins: 이 뷰 내부에서만 관리 → 핀 조작 시 PinEditPageView만 재렌더링
// - editBuffer: ImageViewer와 공유하는 클래스 참조 → SwiftUI 재렌더링 없이 누적
// - ImageViewer는 완료 시에만 editBuffer.pins를 SwiftData에 저장 (1회)
// - 핀 탭 → 선택(크기 슬라이더 동기화), X 버튼 → 즉시 삭제
struct PinEditPageView: View {
    let image: UIImage
    let imageIndex: Int
    let selectedLabel: String
    let selectedColorHex: String
    @Binding var pinSize: Double   // 부모 @AppStorage와 양방향 동기화
    let editBuffer: PinEditBuffer
    /// 참조용 필기 미리보기 (read-only). 없으면 표시 안 함.
    var previewDrawing: PKDrawing = PKDrawing()
    /// 필기가 그려질 당시의 캔버스 크기 — 크로스모드 정확한 좌표 재현용.
    /// nil이면 현재 imageRect 크기를 fallback으로 사용.
    var previewCanvasSize: CGSize? = nil
    /// 참조용 코드 핀 미리보기 (read-only, 흐리게 표시)
    var previewChordPins: [ChordPin] = []

    // 이 뷰만의 로컬 표시 상태 — 변경 시 ImageViewer 재렌더링 없음
    @State private var displayPins: [SectionPin]
    @State private var draggingPinId: UUID? = nil
    @State private var dragOffset: CGSize = .zero
    @State private var selectedPinId: UUID? = nil  // 선택된 핀 (크기 조절용)

    init(
        image: UIImage,
        imageIndex: Int,
        selectedLabel: String,
        selectedColorHex: String,
        pinSize: Binding<Double>,
        editBuffer: PinEditBuffer,
        previewDrawing: PKDrawing = PKDrawing(),
        previewCanvasSize: CGSize? = nil,
        previewChordPins: [ChordPin] = []
    ) {
        self.image = image
        self.imageIndex = imageIndex
        self.selectedLabel = selectedLabel
        self.selectedColorHex = selectedColorHex
        self._pinSize = pinSize
        self.editBuffer = editBuffer
        self.previewDrawing = previewDrawing
        self.previewCanvasSize = previewCanvasSize
        self.previewChordPins = previewChordPins
        // 이 페이지의 핀만 초기화 (뷰가 재생성될 때도 버퍼에서 최신 상태 복원)
        self._displayPins = State(initialValue: editBuffer.pins.filter { $0.imageIndex == imageIndex })
    }

    var body: some View {
        GeometryReader { geometry in
            let imageRect = renderedImageRect(imageSize: image.size, in: geometry.size)

            ZStack {
                Color.black
                Image(uiImage: image).resizable().scaledToFit()

                // ① 필기 미리보기 레이어 (read-only, 참조용)
                if !previewDrawing.strokes.isEmpty {
                    // previewCanvasSize: 필기 당시 PKToolPicker가 줄인 실제 캔버스 크기
                    // 없으면 현재 imageRect 크기를 fallback (좌표 오차 발생 가능)
                    let canvasForDraw = previewCanvasSize ?? imageRect.size
                    let drawTimeRect = renderedImageRect(imageSize: image.size, in: canvasForDraw)
                    let annotationImage = previewDrawing.image(
                        from: CGRect(origin: drawTimeRect.origin, size: drawTimeRect.size),
                        scale: UIScreen.main.scale
                    )
                    Image(uiImage: annotationImage)
                        .resizable()
                        .frame(width: imageRect.width, height: imageRect.height)
                        .position(x: imageRect.midX, y: imageRect.midY)
                        .opacity(0.55)
                        .allowsHitTesting(false)
                }

                // 코드 핀 미리보기 (read-only, 참조용)
                ForEach(previewChordPins) { pin in
                    ChordPinBadgeView(pin: pin)
                        .position(
                            x: imageRect.minX + pin.normalizedX * imageRect.width,
                            y: imageRect.minY + pin.normalizedY * imageRect.height
                        )
                        .opacity(0.55)
                        .allowsHitTesting(false)
                }

                // ① 빈 영역 탭 — 선택 핀 있으면 선택 해제, 없으면 새 핀 추가
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        guard imageRect.contains(location) else { return }
                        let hitRadius: CGFloat = 22 * CGFloat(pinSize)
                        for pin in displayPins {
                            let px = imageRect.minX + pin.normalizedX * imageRect.width
                            let py = imageRect.minY + pin.normalizedY * imageRect.height
                            if hypot(location.x - px, location.y - py) < hitRadius { return }
                        }
                        if selectedPinId != nil {
                            // 핀 근처가 아닌 빈 곳 탭 → 선택 해제
                            selectedPinId = nil
                        } else if !selectedLabel.isEmpty {
                            // 새 핀 추가
                            let nx = max(0, min(1, (location.x - imageRect.minX) / imageRect.width))
                            let ny = max(0, min(1, (location.y - imageRect.minY) / imageRect.height))
                            let pin = SectionPin(
                                imageIndex: imageIndex,
                                label: selectedLabel,
                                colorHex: selectedColorHex,
                                normalizedX: nx,
                                normalizedY: ny,
                                scale: pinSize
                            )
                            displayPins.append(pin)
                            editBuffer.pins.append(pin)
                        }
                    }

                // ② 핀들 (탭 레이어 위에 위치 → 탭 우선 수신)
                ForEach(displayPins) { pin in
                    let isDragging = draggingPinId == pin.id
                    let isSelected = selectedPinId == pin.id
                    let baseX = imageRect.minX + pin.normalizedX * imageRect.width
                    let baseY = imageRect.minY + pin.normalizedY * imageRect.height
                    let displayX = isDragging ? baseX + dragOffset.width : baseX
                    let displayY = isDragging ? baseY + dragOffset.height : baseY

                    PinBadgeView(
                        pin: pin,
                        isEditing: true,
                        isSelected: isSelected,
                        onDelete: {
                            displayPins.removeAll { $0.id == pin.id }
                            editBuffer.pins.removeAll { $0.id == pin.id }
                            if selectedPinId == pin.id { selectedPinId = nil }
                        }
                    )
                    .scaleEffect(isDragging ? 1.2 : 1.0)
                    .animation(.spring(response: 0.2), value: isDragging)
                    .animation(.spring(response: 0.2), value: isSelected)
                    .position(x: displayX, y: displayY)
                    // 핀 탭 → 선택/해제, 슬라이더를 해당 핀 크기로 동기화
                    .onTapGesture {
                        if isSelected {
                            selectedPinId = nil
                        } else {
                            selectedPinId = pin.id
                            pinSize = pin.scale  // 슬라이더 동기화
                        }
                    }
                    // 드래그 → 이동
                    .gesture(
                        DragGesture(minimumDistance: 5)
                            .onChanged { value in
                                draggingPinId = pin.id
                                dragOffset = value.translation
                            }
                            .onEnded { value in
                                let newNX = max(0, min(1, (baseX + value.translation.width - imageRect.minX) / imageRect.width))
                                let newNY = max(0, min(1, (baseY + value.translation.height - imageRect.minY) / imageRect.height))
                                if let idx = displayPins.firstIndex(where: { $0.id == pin.id }) {
                                    displayPins[idx].normalizedX = newNX
                                    displayPins[idx].normalizedY = newNY
                                }
                                if let idx = editBuffer.pins.firstIndex(where: { $0.id == pin.id }) {
                                    editBuffer.pins[idx].normalizedX = newNX
                                    editBuffer.pins[idx].normalizedY = newNY
                                }
                                draggingPinId = nil
                                dragOffset = .zero
                            }
                    )
                }
            }
        }
        .background(Color.black)
        // 슬라이더(pinSize) 변경 → 선택된 핀 크기 실시간 업데이트
        .onChange(of: pinSize) { _, newValue in
            guard let id = selectedPinId else { return }
            if let idx = displayPins.firstIndex(where: { $0.id == id }) {
                displayPins[idx].scale = newValue
            }
            if let idx = editBuffer.pins.firstIndex(where: { $0.id == id }) {
                editBuffer.pins[idx].scale = newValue
            }
        }
    }
}

// MARK: - Annotation Edit Buffer
//
// 편집 세션 동안 필기 변경사항을 누적하는 순수 클래스.
// PinEditBuffer와 동일한 설계 원칙:
// - ObservableObject/@Published 없음 → SwiftUI 재렌더링 유발 안 함
// - 키: imageIndex (sheetMusicImages 배열 인덱스와 1:1 매핑)
// - 값: PKDrawing.dataRepresentation() — 빈 필기는 nil로 표현
// 완료 시 한 번에 모델에 저장 (saveAnnotations(to:) 헬퍼 사용)
final class AnnotationEditBuffer {
    /// imageIndex → PKDrawing 원시 데이터 (nil = 해당 페이지 필기 없음/삭제됨)
    var drawings: [Int: Data]

    init(drawings: [Int: Data] = [:]) {
        self.drawings = drawings
    }

    /// 지정 페이지의 PKDrawing 반환 (없으면 빈 드로잉)
    func drawing(forImageIndex index: Int) -> PKDrawing {
        guard let data = drawings[index],
              let drawing = try? PKDrawing(data: data) else {
            return PKDrawing()
        }
        return drawing
    }

    /// 지정 페이지의 드로잉 업데이트
    /// 빈 드로잉도 Data()로 저장 (nil 아님) → saveAnnotations에서 기존 필기 삭제 가능
    func setDrawing(_ drawing: PKDrawing, forImageIndex index: Int) {
        drawings[index] = drawing.strokes.isEmpty ? Data() : drawing.dataRepresentation()
    }

    /// 버퍼에 해당 페이지 항목이 명시적으로 존재하는지 확인 (빈 드로잉으로 덮어쓴 경우도 포함)
    func hasEntry(forImageIndex index: Int) -> Bool {
        drawings[index] != nil
    }
}

// MARK: - Annotation Canvas Size Helpers
// 필기 그릴 때의 imageRect.size를 저장/복원 → 크로스 디바이스 정확한 위치 재현

private func encodeCanvasSizes(_ sizes: [Int: CGSize]) -> String? {
    let dict = Dictionary(uniqueKeysWithValues: sizes.map { (String($0.key), "\($0.value.width),\($0.value.height)") })
    guard let data = try? JSONEncoder().encode(dict),
          let json = String(data: data, encoding: .utf8) else { return nil }
    return json
}

private func decodeCanvasSizes(_ json: String) -> [Int: CGSize] {
    guard let data = json.data(using: .utf8),
          let dict = try? JSONDecoder().decode([String: String].self, from: data) else { return [:] }
    var result: [Int: CGSize] = [:]
    for (key, val) in dict {
        guard let idx = Int(key) else { continue }
        let parts = val.split(separator: ",")
        guard parts.count == 2,
              let w = Double(parts[0]), let h = Double(parts[1]) else { continue }
        result[idx] = CGSize(width: w, height: h)
    }
    return result
}

extension Song {
    var annotationCanvasSizes: [Int: CGSize] {
        get { annotationCanvasSizesJSON.flatMap { decodeCanvasSizes($0) } ?? [:] }
        set { annotationCanvasSizesJSON = encodeCanvasSizes(newValue) }
    }

    func annotationCanvasSize(forImageIndex index: Int) -> CGSize? {
        annotationCanvasSizes[index]
    }

    func setAnnotationCanvasSize(_ size: CGSize, forImageIndex index: Int) {
        var sizes = annotationCanvasSizes
        sizes[index] = size
        annotationCanvasSizes = sizes
    }
}

extension SetlistItem {
    var annotationCanvasSizes: [Int: CGSize] {
        get { annotationCanvasSizesJSON.flatMap { decodeCanvasSizes($0) } ?? [:] }
        set { annotationCanvasSizesJSON = encodeCanvasSizes(newValue) }
    }

    func annotationCanvasSize(forImageIndex index: Int) -> CGSize? {
        annotationCanvasSizes[index]
    }

    func setAnnotationCanvasSize(_ size: CGSize, forImageIndex index: Int) {
        var sizes = annotationCanvasSizes
        sizes[index] = size
        annotationCanvasSizes = sizes
    }
}

// MARK: - Song Annotation Helpers

extension Song {
    /// imageIndex에 해당하는 필기 PKDrawing 반환 (없으면 빈 드로잉)
    func annotation(forImageIndex index: Int) -> PKDrawing {
        guard index >= 0, index < annotationDataPerImage.count else {
            return PKDrawing()
        }
        return (try? PKDrawing(data: annotationDataPerImage[index])) ?? PKDrawing()
    }

    /// imageIndex에 필기 저장 (빈 드로잉은 저장하지 않음)
    func setAnnotation(_ drawing: PKDrawing, forImageIndex index: Int) {
        guard index >= 0 else { return }
        // 배열 크기를 imageIndex에 맞게 확장
        while annotationDataPerImage.count <= index {
            annotationDataPerImage.append(Data())
        }
        annotationDataPerImage[index] = drawing.strokes.isEmpty ? Data() : drawing.dataRepresentation()
        updatedAt = Date()
    }

    /// AnnotationEditBuffer의 내용을 모델에 일괄 저장
    func saveAnnotations(from buffer: AnnotationEditBuffer) {
        guard !buffer.drawings.isEmpty else { return }
        var updated = annotationDataPerImage
        for (index, data) in buffer.drawings {
            guard index >= 0 else { continue }
            while updated.count <= index {
                updated.append(Data())
            }
            updated[index] = data
        }
        annotationDataPerImage = updated
        updatedAt = Date()
    }
}

// MARK: - SetlistItem Annotation Helpers

extension SetlistItem {
    /// imageIndex에 해당하는 필기 PKDrawing 반환 (없으면 빈 드로잉)
    func annotation(forImageIndex index: Int) -> PKDrawing {
        guard index >= 0, index < annotationDataPerImage.count else {
            return PKDrawing()
        }
        return (try? PKDrawing(data: annotationDataPerImage[index])) ?? PKDrawing()
    }

    /// imageIndex에 필기 저장 (빈 드로잉은 빈 Data로 저장)
    func setAnnotation(_ drawing: PKDrawing, forImageIndex index: Int) {
        guard index >= 0 else { return }
        while annotationDataPerImage.count <= index {
            annotationDataPerImage.append(Data())
        }
        annotationDataPerImage[index] = drawing.strokes.isEmpty ? Data() : drawing.dataRepresentation()
    }

    /// AnnotationEditBuffer의 내용을 모델에 일괄 저장
    func saveAnnotations(from buffer: AnnotationEditBuffer) {
        guard !buffer.drawings.isEmpty else { return }
        var updated = annotationDataPerImage
        for (index, data) in buffer.drawings {
            guard index >= 0 else { continue }
            while updated.count <= index {
                updated.append(Data())
            }
            updated[index] = data
        }
        annotationDataPerImage = updated
    }
}
