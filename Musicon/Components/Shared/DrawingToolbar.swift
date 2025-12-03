//
//  DrawingToolbar.swift
//  Musicon
//
//  Created by Claude on 11/10/25.
//
//  ⚠️ TEMPORARILY DISABLED - PencilKit features commented out for this release
//  TO ENABLE: Remove the /* */ comment blocks below

/*
import SwiftUI
import PencilKit

/// 드로잉 툴바
struct DrawingToolbar: View {
    @Binding var selectedTool: PKInkingTool
    @Binding var isErasing: Bool
    let onUndo: () -> Void
    let onRedo: () -> Void
    let onShowSectionStickers: () -> Void
    let onClear: () -> Void

    let canUndo: Bool
    let canRedo: Bool

    // 커스터마이징 가능한 색상 3가지
    @State private var customColors: [UIColor] = [.red, .blue, .black]
    @State private var showingColorPicker: Int? = nil // 0, 1, 2 중 어떤 색상 피커를 보여줄지

    var body: some View {
        HStack(spacing: 12) {
            // 색상 선택
            ForEach(0..<3, id: \.self) { index in
                Button {
                    // 첫 번째 탭: 색상 선택
                    if !isErasing && selectedTool.color == customColors[index] {
                        // 이미 선택된 색상을 다시 누르면 색상 피커 표시
                        showingColorPicker = index
                    } else {
                        isErasing = false
                        selectedTool = PKInkingTool(.pen, color: customColors[index], width: 3)
                    }
                } label: {
                    Circle()
                        .fill(Color(uiColor: customColors[index]))
                        .frame(width: 32, height: 32)
                        .overlay {
                            if !isErasing && selectedTool.color == customColors[index] {
                                Circle()
                                    .strokeBorder(.white, lineWidth: 3)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("펜 색상 \(index + 1)")
            }

            Divider()
                .frame(height: 32)

            // 지우개
            Button {
                isErasing = true
            } label: {
                Image(systemName: "eraser.fill")
                    .font(.title3)
                    .foregroundStyle(isErasing ? Color.accentGold : .white)
                    .frame(width: 40, height: 32)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("지우개")

            Divider()
                .frame(height: 32)

            // 실행취소
            Button(action: onUndo) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.title3)
                    .foregroundStyle(canUndo ? .white : .white.opacity(0.3))
                    .frame(width: 40, height: 32)
            }
            .buttonStyle(.plain)
            .disabled(!canUndo)
            .accessibilityLabel("실행취소")

            // 다시실행
            Button(action: onRedo) {
                Image(systemName: "arrow.uturn.forward")
                    .font(.title3)
                    .foregroundStyle(canRedo ? .white : .white.opacity(0.3))
                    .frame(width: 40, height: 32)
            }
            .buttonStyle(.plain)
            .disabled(!canRedo)
            .accessibilityLabel("다시실행")

            Divider()
                .frame(height: 32)

            // 섹션 스티커
            Button(action: onShowSectionStickers) {
                Image(systemName: "tag.fill")
                    .font(.title3)
                    .foregroundStyle(Color.accentGold)
                    .frame(width: 40, height: 32)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("섹션 스티커 추가")

            Spacer()

            // 전체 지우기
            Button(action: onClear) {
                Image(systemName: "trash")
                    .font(.title3)
                    .foregroundStyle(.red)
                    .frame(width: 40, height: 32)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("전체 지우기")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.3), radius: 8, y: -2)
        .sheet(item: Binding(
            get: { showingColorPicker.map { PenColorPickerIndex(index: $0) } },
            set: { showingColorPicker = $0?.index }
        )) { pickerIndex in
            PenColorPickerSheet(
                initialColor: Color(uiColor: customColors[pickerIndex.index]),
                colorIndex: pickerIndex.index,
                onColorSelected: { newColor in
                    customColors[pickerIndex.index] = UIColor(newColor)
                    // 현재 선택된 도구의 색상도 업데이트
                    isErasing = false
                    selectedTool = PKInkingTool(.pen, color: UIColor(newColor), width: 3)
                }
            )
        }
    }
}

// 색상 피커 인덱스를 Identifiable로 래핑
struct PenColorPickerIndex: Identifiable {
    let id = UUID()
    let index: Int
}

// 펜 색상 피커 시트
struct PenColorPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedColor: Color
    let colorIndex: Int
    let onColorSelected: (Color) -> Void

    init(initialColor: Color, colorIndex: Int, onColorSelected: @escaping (Color) -> Void) {
        self._selectedColor = State(initialValue: initialColor)
        self.colorIndex = colorIndex
        self.onColorSelected = onColorSelected
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("자주 사용하는 색상으로 설정")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top)

                ColorPicker("색상 \(colorIndex + 1)", selection: $selectedColor, supportsOpacity: false)
                    .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("펜 색상 설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        onColorSelected(selectedColor)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    @Previewable @State var tool = PKInkingTool(.pen, color: .black, width: 3)
    @Previewable @State var isErasing = false

    ZStack {
        Color.black

        VStack {
            Spacer()
            DrawingToolbar(
                selectedTool: $tool,
                isErasing: $isErasing,
                onUndo: {},
                onRedo: {},
                onShowSectionStickers: {},
                onClear: {},
                canUndo: true,
                canRedo: false
            )
            .padding()
        }
    }
}
*/
