//
//  DraggableSectionSticker.swift
//  Musicon
//
//  Created by Claude on 11/10/25.
//
//  드래그 및 크기 조절 가능한 섹션 스티커 뷰

import SwiftUI
import SwiftData

/// 드래그 및 크기 조절 가능한 섹션 스티커 뷰
struct DraggableSectionSticker: View {
    @Binding var sticker: SectionSticker
    let imageSize: CGSize // 이미지가 실제로 표시되는 크기
    let imageOffset: CGPoint // 이미지가 시작되는 오프셋
    let onDelete: () -> Void
    let onChangeSection: () -> Void
    var isEditMode: Bool = true // 편집 모드 여부
    @Binding var selectedStickerID: UUID?
    let onStickerChanged: () -> Void // 변경사항 알림

    @State private var isDragging = false

    private var isSelected: Bool {
        selectedStickerID == sticker.id
    }

    var body: some View {
        ZStack {
            // 스티커 본체
            stickerBody
                .scaleEffect(sticker.scale * (isDragging ? 1.05 : 1.0))
                .offset(
                    x: imageOffset.x + (sticker.normalizedX * imageSize.width),
                    y: imageOffset.y + (sticker.normalizedY * imageSize.height)
                )
                .gesture(dragGesture)
                .onTapGesture {
                    if isEditMode {
                        // 스티커 선택/해제
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            if isSelected {
                                selectedStickerID = nil
                            } else {
                                selectedStickerID = sticker.id
                            }
                        }
                    }
                }

            // 선택된 스티커의 컨트롤
            if isSelected && isEditMode {
                stickerControls
            }
        }
    }

    // MARK: - 스티커 본체

    private var stickerBody: some View {
        ZStack {
            // 스티커 배경 및 텍스트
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

            // 선택 시 경계선
            if isSelected {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.accentGold, lineWidth: 3)
                    .padding(-4)
            }
        }
    }

    // MARK: - 스티커 컨트롤 (플로팅 버튼 + 크기 조절 핸들)

    private var stickerControls: some View {
        GeometryReader { geometry in
            let stickerSize = geometry.size

            ZStack {
                // 4모서리 크기 조절 핸들
                resizeHandles(stickerSize: stickerSize)

                // 플로팅 액션 버튼들 (상단)
                floatingButtons
                    .offset(y: -(stickerSize.height / 2 + 50))
            }
        }
        .offset(
            x: imageOffset.x + (sticker.normalizedX * imageSize.width),
            y: imageOffset.y + (sticker.normalizedY * imageSize.height)
        )
    }

    // MARK: - 4모서리 크기 조절 핸들

    private func resizeHandles(stickerSize: CGSize) -> some View {
        Group {
            // 왼쪽 상단
            resizeHandle(position: .topLeading, stickerSize: stickerSize)
            // 오른쪽 상단
            resizeHandle(position: .topTrailing, stickerSize: stickerSize)
            // 왼쪽 하단
            resizeHandle(position: .bottomLeading, stickerSize: stickerSize)
            // 오른쪽 하단
            resizeHandle(position: .bottomTrailing, stickerSize: stickerSize)
        }
    }

    private func resizeHandle(position: Alignment, stickerSize: CGSize) -> some View {
        let offset = handleOffset(for: position, stickerSize: stickerSize)

        return Circle()
            .fill(Color.accentGold)
            .frame(width: 24, height: 24)
            .overlay(
                Circle()
                    .stroke(Color.white, lineWidth: 2)
            )
            .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
            .offset(x: offset.x, y: offset.y)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        // 크기 조절 (최소 0.5배 ~ 최대 3배)
                        sticker.scale = min(max(value * sticker.scale, 0.5), 3.0)
                        onStickerChanged()
                    }
            )
    }

    private func handleOffset(for position: Alignment, stickerSize: CGSize) -> CGPoint {
        let halfWidth = stickerSize.width / 2
        let halfHeight = stickerSize.height / 2

        switch position {
        case .topLeading:
            return CGPoint(x: -halfWidth - 4, y: -halfHeight - 4)
        case .topTrailing:
            return CGPoint(x: halfWidth + 4, y: -halfHeight - 4)
        case .bottomLeading:
            return CGPoint(x: -halfWidth - 4, y: halfHeight + 4)
        case .bottomTrailing:
            return CGPoint(x: halfWidth + 4, y: halfHeight + 4)
        default:
            return .zero
        }
    }

    // MARK: - 플로팅 액션 버튼

    private var floatingButtons: some View {
        HStack(spacing: 12) {
            // 삭제 버튼
            Button(action: onDelete) {
                Label("삭제", systemImage: "trash.fill")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.red)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
            }
            .buttonStyle(.plain)

            // 변경 버튼
            Button(action: onChangeSection) {
                Label("변경", systemImage: "arrow.triangle.2.circlepath")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.accentGold)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
            }
            .buttonStyle(.plain)
        }
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - 제스처

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard isEditMode else { return }
                isDragging = true

                // 드래그 위치를 이미지 좌표계로 변환
                let localX = value.location.x - imageOffset.x
                let localY = value.location.y - imageOffset.y

                // 이미지 영역 내로 제한 (0.0 ~ 1.0)
                sticker.normalizedX = min(max(localX / imageSize.width, 0), 1)
                sticker.normalizedY = min(max(localY / imageSize.height, 0), 1)

                onStickerChanged()
            }
            .onEnded { _ in
                isDragging = false
            }
    }
}
