//
//  CreateSongImageViewer.swift
//  Musicon
//
//  곡 생성 중 악보 이미지에 핀을 추가할 수 있는 뷰어.
//  ImageViewer(Song 기반)와 달리 @Binding으로 핀 데이터를 관리하므로
//  아직 저장되지 않은 Song에서도 사용 가능.
//
//  지원: 섹션 핀 추가/이동/삭제, 뷰어 모드 (확대/축소)
//  미지원: 필기, 코드 핀 (생성 후 SongDetailView에서 추가 가능)
//

import SwiftUI
import SwiftData

struct CreateSongImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let images: [Data]
    @Binding var sectionPins: [SectionPin]
    /// 곡 구조 섹션 — 핀 라벨 프리셋에 표시됨
    let sections: [TempSection]
    @State var currentIndex: Int

    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    // 섹션 핀 편집
    @State private var isEditingPins = false
    @State private var activePinLabel: String = ""
    @State private var activePinColorHex: String = "#808080"
    @State private var pinEditBuffer = PinEditBuffer()
    @AppStorage("sectionPinSize") private var pinSize: Double = 1.0

    private var structureSections: [(label: String, colorHex: String)] {
        guard !sections.isEmpty else { return [] }
        return sections.sorted { $0.order < $1.order }.map { section in
            let colorHex: String
            if section.type == .custom, let hex = section.customColor {
                colorHex = hex
            } else {
                colorHex = section.type.color(context: modelContext).hexString
            }
            return (label: section.displayLabel(context: modelContext), colorHex: colorHex)
        }
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $currentIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, imageData in
                    if let uiImage = UIImage(data: imageData) {
                        if isEditingPins {
                            PinEditPageView(
                                image: uiImage,
                                imageIndex: index,
                                selectedLabel: activePinLabel,
                                selectedColorHex: activePinColorHex,
                                pinSize: $pinSize,
                                editBuffer: pinEditBuffer
                            )
                            .tag(index)
                        } else {
                            ZoomableImageView(
                                image: uiImage,
                                pins: sectionPins.filter { $0.imageIndex == index }
                            )
                            .tag(index)
                        }
                    }
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .never))
            .navigationTitle(String(format: LocalizedString.sheetMusicImageOf.localized, currentIndex + 1, images.count))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        saveAndDismiss()
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        if !isEditingPins {
                            pinEditBuffer.pins = sectionPins
                        }
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditingPins.toggle()
                        }
                    } label: {
                        Image(systemName: isEditingPins ? "checkmark.circle.fill" : "pin.circle")
                            .foregroundStyle(isEditingPins ? Color.accentGold : .secondary)
                    }
                    .accessibilityLabel(isEditingPins ? LocalizedString.sheetMusicPinEditDone.localized : LocalizedString.sheetMusicPinAdd.localized)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if isEditingPins {
                    PinTypePicker(
                        activePinLabel: $activePinLabel,
                        activePinColorHex: $activePinColorHex,
                        pinSize: $pinSize,
                        structureSections: structureSections
                    )
                }
            }
            .overlay(alignment: .bottom) {
                if showPageIndicator && !isEditingPins && images.count > 1 {
                    HStack(spacing: 8) {
                        ForEach(0..<images.count, id: \.self) { idx in
                            Circle()
                                .fill(idx == currentIndex ? Color.white : Color.white.opacity(0.5))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Capsule())
                    .padding(.bottom, 16)
                    .transition(.opacity)
                }
            }
            .onChange(of: isEditingPins) { _, newValue in
                if !newValue {
                    sectionPins = pinEditBuffer.pins
                }
            }
            .onChange(of: currentIndex) { _, _ in
                showIndicatorTemporarily()
            }
            .onAppear {
                pinEditBuffer.pins = sectionPins
                showIndicatorTemporarily()
            }
        }
    }

    private func saveAndDismiss() {
        if isEditingPins {
            sectionPins = pinEditBuffer.pins
        }
        dismiss()
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation { showPageIndicator = true }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation { showPageIndicator = false }
            }
        }
    }
}
