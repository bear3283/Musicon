//
//  FloatingChordPreviewView.swift
//  Musicon
//
//  PiP 스타일 드래그 가능 코드 미리듣기 카드
//  - 툴바 버튼으로 열기 / 닫기 버튼으로 닫기
//  - 화면 어디서나 드래그 이동 가능
//  - 미래: 피아노 건반 / 기타 운지법 탭 추가 예정
//

import SwiftUI

struct FloatingChordPreviewView: View {
    @Binding var isPresented: Bool
    var initialRoot: String = "C"

    @State private var storedOffset: CGSize = .zero
    @State private var dragOffset: CGSize = .zero

    private var totalOffset: CGSize {
        CGSize(
            width: storedOffset.width + dragOffset.width,
            height: storedOffset.height + dragOffset.height
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            // MARK: - Header (drag handle)
            HStack(spacing: Spacing.sm) {
                Image(systemName: "line.3.horizontal")
                    .font(.caption2)
                    .foregroundStyle(Color.textSecondary)

                Spacer()

                Text(LocalizedString.chordPreviewTitle.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        isPresented = false
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.textSecondary)
                }
                .accessibilityLabel("닫기")
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(Color(.systemGray5))
            // 헤더 전체 영역을 드래그 핸들로 사용
            .contentShape(Rectangle())

            // MARK: - Content
            ChordPreviewView(initialRoot: initialRoot)
                .padding(.horizontal, Spacing.sm)
                .padding(.top, Spacing.xs)
                .padding(.bottom, Spacing.sm)
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.2), radius: 16, x: 0, y: 6)
        .frame(width: min(UIScreen.main.bounds.width - 32, 360))
        .offset(totalOffset)
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    dragOffset = value.translation
                }
                .onEnded { value in
                    storedOffset = CGSize(
                        width: storedOffset.width + value.translation.width,
                        height: storedOffset.height + value.translation.height
                    )
                    dragOffset = .zero
                }
        )
        .transition(.scale(scale: 0.85).combined(with: .opacity))
    }
}

#Preview {
    ZStack {
        Color(.systemGroupedBackground).ignoresSafeArea()

        FloatingChordPreviewView(isPresented: .constant(true), initialRoot: "Am")
    }
}
