//
//  ChordPin.swift
//  Musicon
//
//  악보 이미지 위에 배치하는 코드 진행 핀.
//  SectionPin과 동일한 좌표 시스템(0.0~1.0 normalized) 사용.
//  섹션과 무관하게 악보 어느 위치에나 배치 가능.
//

import SwiftUI
import SwiftData
import PencilKit

// MARK: - ChordPin Model

struct ChordPin: Codable, Identifiable {
    var id: UUID = UUID()
    var imageIndex: Int
    var chords: [String]        // e.g. ["Am", "F", "C", "G"]
    var normalizedX: Double     // 0.0 ~ 1.0 (이미지 너비 기준)
    var normalizedY: Double     // 0.0 ~ 1.0 (이미지 높이 기준)
    var scale: Double = 1.0     // 배지 크기 배율
}

// MARK: - ChordPin Edit Buffer

final class ChordPinEditBuffer {
    var pins: [ChordPin]
    init(pins: [ChordPin] = []) {
        self.pins = pins
    }
}

// MARK: - Song ChordPin Helpers

extension Song {
    var chordPins: [ChordPin] {
        get {
            guard let json = chordPinsJSON,
                  let data = json.data(using: .utf8),
                  let pins = try? JSONDecoder().decode([ChordPin].self, from: data) else {
                return []
            }
            return pins
        }
        set {
            if newValue.isEmpty {
                chordPinsJSON = nil
                return
            }
            guard let data = try? JSONEncoder().encode(newValue),
                  let json = String(data: data, encoding: .utf8) else { return }
            chordPinsJSON = json
        }
    }

    func chordPins(forImageIndex index: Int) -> [ChordPin] {
        chordPins.filter { $0.imageIndex == index }
    }
}

// MARK: - SetlistItem ChordPin Helpers

extension SetlistItem {
    var chordPins: [ChordPin] {
        get {
            guard let json = chordPinsJSON,
                  let data = json.data(using: .utf8),
                  let pins = try? JSONDecoder().decode([ChordPin].self, from: data) else {
                return []
            }
            return pins
        }
        set {
            if newValue.isEmpty {
                chordPinsJSON = nil
                return
            }
            guard let data = try? JSONEncoder().encode(newValue),
                  let json = String(data: data, encoding: .utf8) else { return }
            chordPinsJSON = json
        }
    }

    func chordPins(forImageIndex index: Int) -> [ChordPin] {
        chordPins.filter { $0.imageIndex == index }
    }
}

// MARK: - ChordPin Badge View
//
// 악보 위에 표시되는 코드 진행 배지.
// 음표 아이콘 + 코드명 나열 형태.

struct ChordPinBadgeView: View {
    let pin: ChordPin
    var isEditing: Bool = false
    /// 썸네일 등 추가 축소 배율
    var baseScale: CGFloat = 1.0
    var onDelete: (() -> Void)? = nil
    var onTap: (() -> Void)? = nil

    @State private var showDeleteConfirm = false

    private var effectiveScale: CGFloat {
        CGFloat(pin.scale) * baseScale
    }

    var body: some View {
        HStack(spacing: 5 * effectiveScale) {
            ForEach(Array(pin.chords.enumerated()), id: \.offset) { index, chord in
                if index > 0 {
                    Text("·")
                        .font(.system(size: max(7, 11 * effectiveScale), weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.55))
                }
                Text(chord)
                    .font(.system(size: max(8, 12 * effectiveScale), weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize()
            }
        }
        .padding(.horizontal, 10 * effectiveScale)
        .padding(.vertical, 5 * effectiveScale)
        .background(
            LinearGradient(
                colors: [Color.brandAccent, Color.brandAccent.opacity(0.85)],
                startPoint: .top, endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 10 * effectiveScale))
        .overlay(
            RoundedRectangle(cornerRadius: 10 * effectiveScale)
                .stroke(Color.white.opacity(0.25), lineWidth: 0.5)
        )
        .shadow(color: Color.brandAccent.opacity(0.45), radius: 4, x: 0, y: 2)
        .shadow(color: .black.opacity(0.15), radius: 2, x: 0, y: 1)
        .overlay(alignment: .topTrailing) {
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
                .offset(x: 10 * effectiveScale, y: -6 * effectiveScale)
            }
        }
        .onTapGesture {
            onTap?()
        }
        .confirmationDialog(LocalizedString.chordPinDelete.localized, isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button(LocalizedString.actionDelete.localized, role: .destructive) { onDelete?() }
            Button(LocalizedString.actionCancel.localized, role: .cancel) { }
        }
    }
}

// MARK: - ChordPin Edit Page View
//
// 코드 핀 편집 모드의 이미지 페이지 뷰.
// 빈 곳 탭 → ChordPickerSheet (코드 선택) → 핀 배치
// 기존 핀 탭 → ChordPickerSheet (코드 편집)
// 핀 드래그 → 위치 이동

struct ChordPinEditPageView: View {
    let image: UIImage
    let imageIndex: Int
    let songKey: String?
    let editBuffer: ChordPinEditBuffer
    var previewDrawing: PKDrawing = PKDrawing()
    var previewCanvasSize: CGSize? = nil
    /// 참조용 섹션 핀 미리보기 (read-only, 흐리게 표시)
    var previewSectionPins: [SectionPin] = []
    /// TabView 내 이 페이지의 절대 인덱스 (자동 피커 트리거 매칭용)
    var pageIndex: Int = 0
    /// 부모(툴바 버튼)가 코드 핀 추가를 요청한 페이지. 이 페이지와 일치하면 진입 시 피커를 바로 띄움.
    @Binding var autoOpenPickerForPage: Int?

    @State private var displayPins: [ChordPin]
    @State private var draggingPinId: UUID? = nil
    @State private var dragOffset: CGSize = .zero
    @State private var pendingNX: Double = 0
    @State private var pendingNY: Double = 0
    @State private var editingPin: ChordPin? = nil
    @State private var showChordPicker = false
    /// 버튼으로 띄운 피커(위치 없이 코드 먼저 선택) 진행 중 여부
    @State private var placingMode = false
    /// 코드 핀 크기 배율. 새 핀의 기본값이자 마지막으로 쓴 값.
    /// 섹션 핀의 "sectionPinSize"와 같은 역할이지만 키는 따로 둔다 — 두 핀의 적정 크기가 다르다.
    @AppStorage("chordPinSize") private var chordPinSize: Double = 1.0
    /// 코드를 먼저 고른 뒤 탭으로 배치 대기 중인 코드들 (nil 이면 대기 없음)
    @State private var pendingPlacementChords: [String]? = nil

    init(
        image: UIImage,
        imageIndex: Int,
        songKey: String?,
        editBuffer: ChordPinEditBuffer,
        previewDrawing: PKDrawing = PKDrawing(),
        previewCanvasSize: CGSize? = nil,
        previewSectionPins: [SectionPin] = [],
        pageIndex: Int = 0,
        autoOpenPickerForPage: Binding<Int?> = .constant(nil)
    ) {
        self.image = image
        self.imageIndex = imageIndex
        self.songKey = songKey
        self.editBuffer = editBuffer
        self.previewDrawing = previewDrawing
        self.previewCanvasSize = previewCanvasSize
        self.previewSectionPins = previewSectionPins
        self.pageIndex = pageIndex
        self._autoOpenPickerForPage = autoOpenPickerForPage
        self._displayPins = State(initialValue: editBuffer.pins.filter { $0.imageIndex == imageIndex })
    }

    var body: some View {
        GeometryReader { geometry in
            let imageRect = renderedImageRect(imageSize: image.size, in: geometry.size)

            ZStack {
                Color(.systemGray6)
                Image(uiImage: image).resizable().scaledToFit()

                // 필기 미리보기
                if !previewDrawing.strokes.isEmpty {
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

                // 섹션 핀 미리보기 (read-only, 참조용)
                ForEach(previewSectionPins) { pin in
                    PinBadgeView(pin: pin)
                        .position(
                            x: imageRect.minX + pin.normalizedX * imageRect.width,
                            y: imageRect.minY + pin.normalizedY * imageRect.height
                        )
                        .opacity(0.55)
                        .allowsHitTesting(false)
                }

                // 빈 영역 탭 → 코드 핀 배치
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        guard imageRect.contains(location) else { return }
                        // 기존 핀 근처 탭은 무시
                        let hitRadius: CGFloat = 32.0
                        for pin in displayPins {
                            let px = imageRect.minX + pin.normalizedX * imageRect.width
                            let py = imageRect.minY + pin.normalizedY * imageRect.height
                            if hypot(location.x - px, location.y - py) < hitRadius { return }
                        }
                        let nx = max(0, min(1, (location.x - imageRect.minX) / imageRect.width))
                        let ny = max(0, min(1, (location.y - imageRect.minY) / imageRect.height))
                        if let chords = pendingPlacementChords {
                            // 새 흐름: 미리 고른 코드로 이 위치에 핀 즉시 배치
                            let pin = ChordPin(imageIndex: imageIndex, chords: chords, normalizedX: nx, normalizedY: ny, scale: chordPinSize)
                            displayPins.append(pin)
                            editBuffer.pins.append(pin)
                            pendingPlacementChords = nil
                        } else {
                            // 기존 흐름: 위치 저장 후 피커 표시
                            pendingNX = nx
                            pendingNY = ny
                            editingPin = nil
                            placingMode = false
                            showChordPicker = true
                        }
                    }

                // 기존 코드 핀들
                ForEach(displayPins) { pin in
                    let isDragging = draggingPinId == pin.id
                    let baseX = imageRect.minX + pin.normalizedX * imageRect.width
                    let baseY = imageRect.minY + pin.normalizedY * imageRect.height
                    let displayX = isDragging ? baseX + dragOffset.width : baseX
                    let displayY = isDragging ? baseY + dragOffset.height : baseY

                    ChordPinBadgeView(
                        pin: pin,
                        isEditing: true,
                        onDelete: {
                            displayPins.removeAll { $0.id == pin.id }
                            editBuffer.pins.removeAll { $0.id == pin.id }
                        },
                        onTap: {
                            editingPin = pin
                            // 슬라이더를 이 핀의 현재 크기로 맞춰서 연다.
                            // 안 맞추면 편집할 때마다 직전에 쓰던 기본값으로 크기가 튄다.
                            chordPinSize = pin.scale
                            placingMode = false
                            pendingPlacementChords = nil
                            showChordPicker = true
                        }
                    )
                    .scaleEffect(isDragging ? 1.1 : 1.0)
                    .animation(.spring(response: 0.2), value: isDragging)
                    .position(x: displayX, y: displayY)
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
        // 코드 먼저 고른 뒤 배치 대기 중 안내 배너
        .overlay(alignment: .top) {
            if pendingPlacementChords != nil {
                Text(LocalizedString.sheetMusicChordPinPlaceHint.localized)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.accentGold, in: Capsule())
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.3), value: pendingPlacementChords != nil)
        // 툴바 버튼으로 진입 시: 이 페이지면 피커를 바로 표시
        .onAppear {
            if autoOpenPickerForPage == pageIndex {
                autoOpenPickerForPage = nil
                editingPin = nil
                pendingPlacementChords = nil
                placingMode = true
                showChordPicker = true
            }
        }
        .sheet(isPresented: $showChordPicker) {
            ChordPickerSheet(
                songKey: songKey,
                existingChords: editingPin?.chords ?? [],
                pinScale: $chordPinSize,
                onConfirm: { chords in
                    guard !chords.isEmpty else {
                        placingMode = false
                        return
                    }
                    if let existing = editingPin {
                        // 기존 핀 수정 — 코드와 크기를 함께 반영
                        if let idx = displayPins.firstIndex(where: { $0.id == existing.id }) {
                            displayPins[idx].chords = chords
                            displayPins[idx].scale = chordPinSize
                        }
                        if let idx = editBuffer.pins.firstIndex(where: { $0.id == existing.id }) {
                            editBuffer.pins[idx].chords = chords
                            editBuffer.pins[idx].scale = chordPinSize
                        }
                        editingPin = nil
                    } else if placingMode {
                        // 새 흐름: 코드만 먼저 받고, 다음 탭에서 위치 배치
                        pendingPlacementChords = chords
                        placingMode = false
                    } else {
                        // 기존 흐름: 탭한 위치에 바로 핀 추가
                        let pin = ChordPin(
                            imageIndex: imageIndex,
                            chords: chords,
                            normalizedX: pendingNX,
                            normalizedY: pendingNY,
                            scale: chordPinSize
                        )
                        displayPins.append(pin)
                        editBuffer.pins.append(pin)
                    }
                }
            )
        }
    }
}
