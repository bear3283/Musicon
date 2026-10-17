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
        Color(hex: pin.colorHex)
    }

    private var effectiveScale: CGFloat {
        CGFloat(pin.scale) * baseScale
    }

    @State private var showDeleteConfirm = false

    /// 선택 표시는 **두 겹 링**이다.
    ///
    /// 예전엔 흰 테두리 하나였는데, 악보가 대부분 흰 배경이라 종이에 묻혀 안 보였다.
    /// 안쪽 흰 링은 핀 색과 분리해 주고, 바깥 골드 링은 흰 종이와 분리해 준다.
    /// 어느 한 색만 쓰면 반드시 지는 조합이 생긴다 —
    /// 골드 단독은 코러스(골드) 핀에서, 흰색 단독은 흰 악보에서 사라진다.
    @ViewBuilder
    private func selectionRings(radius: CGFloat) -> some View {
        let width = isSelected ? 2 * effectiveScale : 0
        ZStack {
            RoundedRectangle(cornerRadius: radius)
                .stroke(Color.white, lineWidth: width)

            RoundedRectangle(cornerRadius: radius + 2 * effectiveScale)
                .stroke(Color.accentGold, lineWidth: width)
                .padding(-2 * effectiveScale)
        }
    }

    /// 라벨 박스 — 색 정체성을 위해 Glass 화하지 않고 미세 그래디언트 + ambient glow
    private var labelBox: some View {
        let radius = 8 * effectiveScale
        let gradient = LinearGradient(
            colors: [color, color.opacity(0.85)],
            startPoint: .top, endPoint: .bottom
        )
        let hairline = RoundedRectangle(cornerRadius: radius)
            .stroke(Color.white.opacity(0.2), lineWidth: 0.5)

        return Text(pin.label)
            .font(.system(size: max(8, 12 * effectiveScale), weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .lineLimit(nil)
            .padding(.horizontal, 8 * effectiveScale)
            .padding(.vertical, 4 * effectiveScale)
            .background(gradient)
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(hairline)
            .overlay(selectionRings(radius: radius))
    }

    @ViewBuilder
    private var deleteButton: some View {
        if isEditing {
            Button {
                showDeleteConfirm = true
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 14 * effectiveScale))
                    .foregroundStyle(.white)
                    .background(Circle().fill(Color.destructiveRed.opacity(0.95)))
                    .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(LocalizedString.pinDeleteA11y.localized)
            .offset(x: 10 * effectiveScale, y: -6 * effectiveScale)
        }
    }

    var body: some View {
        labelBox
            // 글로우도 흰색이면 흰 악보에서 같이 사라진다. 골드로 맞춘다.
            .shadow(
                color: isSelected ? Color.accentGold.opacity(0.65) : color.opacity(0.4),
                radius: isSelected ? 6 : 4, x: 0, y: isSelected ? 0 : 2
            )
            .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
            .scaleEffect(isSelected ? 1.05 : 1.0)
            .animation(MusiconMotion.snap, value: isSelected)
            .overlay(alignment: .topTrailing) { deleteButton }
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
        .verse, .preChorus, .chorus, .bridge, .intro, .outro, .instrumental, .tag
    ]

    /// V2 칩 스타일 — rounded 폰트 + 미세 그래디언트
    @ViewBuilder
    private func chip(label: String, color: Color, isSelected: Bool, action: @escaping () -> Void) -> some View {
        let bg: AnyShapeStyle = isSelected
            ? AnyShapeStyle(LinearGradient(colors: [color, color.opacity(0.85)], startPoint: .top, endPoint: .bottom))
            : AnyShapeStyle(color.opacity(0.15))

        Button(action: action) {
            Text(label)
                .font(.system(.callout, design: .rounded).bold())
                .foregroundStyle(isSelected ? .white : color)
                // 라벨 길이에 맞춰 늘어나되, 한 글자짜리("V", "C")가 과하게 넓어지지 않도록
                // 최소 폭을 줄였다. 최소 30 + 좌우 8씩 = 46pt라 탭 영역(44pt)은 유지된다.
                .frame(minWidth: 30)
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .background(bg)
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                .overlay(
                    RoundedRectangle(cornerRadius: CornerRadius.small)
                        .stroke(isSelected ? Color.clear : color.opacity(0.45), lineWidth: 1)
                )
                .shadow(color: isSelected ? color.opacity(0.3) : .clear, radius: 4, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        VStack(spacing: 0) {
            // ① 힌트 텍스트 (상단 고정)
            Text(LocalizedString.pinEditHint.localized)
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
                .padding(.horizontal, Spacing.md)
                .padding(.top, 7)
                .padding(.bottom, 3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .musicGlass(radius: 0)

            // ② 섹션 타입 (가로 스크롤 한 줄)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // 곡 구조 섹션 (있을 때만, 프리셋보다 먼저)
                    if !structureSections.isEmpty {
                        ForEach(Array(structureSections.enumerated()), id: \.offset) { _, item in
                            chip(
                                label: item.label,
                                color: Color(hex: item.colorHex),
                                isSelected: selectedTypeId == "struct_\(item.label)"
                            ) {
                                selectedTypeId = "struct_\(item.label)"
                                activePinLabel = item.label
                                activePinColorHex = item.colorHex
                            }
                        }
                        Color.borderLight
                            .frame(width: 1, height: 28)
                            .padding(.horizontal, 2)
                    }
                    // 프리셋
                    ForEach(presetTypes, id: \.self) { type in
                        let typeColor = type.color(context: modelContext)
                        // 설정에서 바꾼 버튼 이름을 칩과 핀 라벨에 반영 (선택 ID는 rawValue 유지)
                        let buttonText = SectionDefaultsManager.getButtonText(for: type, context: modelContext)
                        chip(
                            label: buttonText,
                            color: typeColor,
                            isSelected: selectedTypeId == type.rawValue
                        ) {
                            selectedTypeId = type.rawValue
                            activePinLabel = buttonText
                            activePinColorHex = typeColor.hexString
                        }
                    }
                    // 커스텀
                    ForEach(customSectionTypes) { type in
                        chip(
                            label: type.buttonText ?? type.name,
                            color: type.color,
                            isSelected: selectedTypeId == type.id.uuidString
                        ) {
                            selectedTypeId = type.id.uuidString
                            activePinLabel = type.buttonText ?? type.name
                            activePinColorHex = type.colorHex
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
            }
            .musicGlass(radius: 0)
            .sensoryFeedback(MusiconHaptic.selection, trigger: selectedTypeId)

            // ③ 텍스트 입력
            HStack(spacing: 8) {
                Image(systemName: "pencil")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                TextField(LocalizedString.pinDirectInputPlaceholder.localized, text: $activePinLabel)
                    .font(.bodyMedium)
                    .submitLabel(.done)
                if !activePinLabel.isEmpty {
                    Button {
                        activePinLabel = ""
                        selectedTypeId = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .musicGlass(radius: 0)

            // ④ 핀 크기 슬라이더
            HStack(spacing: 10) {
                Image(systemName: "textformat.size.smaller")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                Slider(value: $pinSize, in: 0.6...2.0, step: 0.1)
                    .tint(.brandAccent)
                Image(systemName: "textformat.size.larger")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.sm)
            .musicGlass(radius: 0)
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
    @State private var selectedPinId: UUID? = nil  // 크기 조절 대상 핀 (단일)
    @State private var showClearPageConfirm = false
    @State private var showDeleteSelectedConfirm = false

    /// 다중 선택 모드. 켜면 핀 탭이 크기 조절 대신 체크 토글로 동작한다.
    @State private var isMultiSelecting = false
    @State private var multiSelectedPinIds: Set<UUID> = []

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
                Color(.systemGray6)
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
                        // 다중 선택 중에는 빈 곳을 눌러도 새 핀을 만들지 않는다.
                        // 지우려고 들어온 모드에서 핀이 늘어나면 당황스럽다.
                        guard !isMultiSelecting else { return }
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
                    // 다중 선택 중에는 체크된 핀을, 평소에는 크기 조절 대상 핀을 강조한다.
                    let isSelected = isMultiSelecting
                        ? multiSelectedPinIds.contains(pin.id)
                        : (selectedPinId == pin.id)
                    let baseX = imageRect.minX + pin.normalizedX * imageRect.width
                    let baseY = imageRect.minY + pin.normalizedY * imageRect.height
                    let displayX = isDragging ? baseX + dragOffset.width : baseX
                    let displayY = isDragging ? baseY + dragOffset.height : baseY

                    PinBadgeView(
                        pin: pin,
                        // 다중 선택 중에는 핀마다 X를 띄우지 않는다. 체크 표시와 겹쳐 시끄럽고,
                        // 어차피 하단의 "선택 삭제"로 한 번에 지우는 흐름이다.
                        isEditing: !isMultiSelecting,
                        isSelected: isSelected,
                        onDelete: {
                            displayPins.removeAll { $0.id == pin.id }
                            editBuffer.pins.removeAll { $0.id == pin.id }
                            if selectedPinId == pin.id { selectedPinId = nil }
                            multiSelectedPinIds.remove(pin.id)
                        }
                    )
                    .scaleEffect(isDragging ? 1.2 : 1.0)
                    .animation(.spring(response: 0.2), value: isDragging)
                    .animation(.spring(response: 0.2), value: isSelected)
                    .position(x: displayX, y: displayY)
                    // 다중 선택 중 → 체크 토글 / 평소 → 크기 조절 대상 선택
                    .onTapGesture {
                        if isMultiSelecting {
                            if multiSelectedPinIds.contains(pin.id) {
                                multiSelectedPinIds.remove(pin.id)
                            } else {
                                multiSelectedPinIds.insert(pin.id)
                            }
                        } else if isSelected {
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
        .background(Color(.systemGray6))
        .overlay(alignment: .bottom) { pinDeleteBar }
        .confirmationDialog(
            LocalizedString.pinDeleteAllConfirm.localized(displayPins.count),
            isPresented: $showClearPageConfirm,
            titleVisibility: .visible
        ) {
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                deleteAllPinsOnPage()
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        }
        .confirmationDialog(
            LocalizedString.pinDeleteSelectedConfirm.localized(multiSelectedPinIds.count),
            isPresented: $showDeleteSelectedConfirm,
            titleVisibility: .visible
        ) {
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                deleteSelectedPins()
            }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        }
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

    // MARK: - 핀 삭제 바
    //
    // 핀마다 붙는 X 버튼은 하나씩 지울 때만 쓸 만하다. 핀이 많으면 일일이 누르기 번거로워
    // 선택 삭제 / 이 페이지 전체 삭제를 아래쪽 플로팅 바로 제공한다.
    // 상위 뷰어(ImageViewer 등)가 아니라 여기에 두는 이유:
    // displayPins와 selectedPinId가 이 뷰의 @State라 바깥에서는 건드릴 수 없고,
    // 여기 두면 이 편집기를 쓰는 4개 화면에 자동으로 똑같이 적용된다.
    @ViewBuilder
    private var pinDeleteBar: some View {
        if !displayPins.isEmpty {
            HStack(spacing: 8) {
                selectionButton

                deleteBarButton(
                    title: LocalizedString.pinDeleteAll.localized(displayPins.count),
                    systemImage: "trash",
                    tint: Color.destructiveRed
                ) {
                    showClearPageConfirm = true
                }
            }
            .padding(.bottom, 16)
            .animation(MusiconMotion.snap, value: isMultiSelecting)
            .animation(MusiconMotion.snap, value: multiSelectedPinIds.count)
        }
    }

    /// 버튼 하나가 세 가지 상태를 오간다 — 버튼을 늘리면 좁은 화면에서 바가 넘친다.
    ///   꺼짐        → "선택"            (다중 선택 시작)
    ///   켜짐·0개    → "선택 취소"        (빠져나갈 길)
    ///   켜짐·n개    → "선택 삭제(n개)"   (실행)
    @ViewBuilder
    private var selectionButton: some View {
        if !isMultiSelecting {
            deleteBarButton(
                title: LocalizedString.pinSelect.localized,
                systemImage: "checkmark.circle",
                tint: Color.black.opacity(0.55)
            ) {
                isMultiSelecting = true
                selectedPinId = nil  // 크기 조절 선택과 섞이지 않게 해제
            }
        } else if multiSelectedPinIds.isEmpty {
            deleteBarButton(
                title: LocalizedString.pinSelectCancel.localized,
                systemImage: "xmark.circle",
                tint: Color.black.opacity(0.55)
            ) {
                exitMultiSelect()
            }
        } else {
            deleteBarButton(
                title: LocalizedString.pinDeleteSelected.localized(multiSelectedPinIds.count),
                systemImage: "trash",
                tint: Color.destructiveRed
            ) {
                showDeleteSelectedConfirm = true
            }
        }
    }

    private func deleteBarButton(
        title: String,
        systemImage: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.system(.footnote, design: .rounded).weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(tint)
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.2), radius: 3, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 삭제 동작
    //
    // displayPins(화면)와 editBuffer.pins(저장 버퍼)를 항상 같이 손봐야 한다.
    // editBuffer만 지우면 화면에 남고, displayPins만 지우면 완료 시 되살아난다.

    private func deleteSelectedPins() {
        let ids = multiSelectedPinIds
        guard !ids.isEmpty else { return }

        withAnimation(MusiconMotion.snap) {
            displayPins.removeAll { ids.contains($0.id) }
        }
        editBuffer.pins.removeAll { ids.contains($0.id) }

        if let selected = selectedPinId, ids.contains(selected) { selectedPinId = nil }
        exitMultiSelect()
    }

    private func exitMultiSelect() {
        withAnimation(MusiconMotion.snap) {
            isMultiSelecting = false
            multiSelectedPinIds.removeAll()
        }
    }

    private func deleteAllPinsOnPage() {
        // 이 페이지의 핀만 지운다. 다른 페이지 핀까지 날리면 되돌릴 방법이 없다.
        withAnimation(MusiconMotion.snap) {
            displayPins.removeAll()
        }
        editBuffer.pins.removeAll { $0.imageIndex == imageIndex }
        selectedPinId = nil
        exitMultiSelect()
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
