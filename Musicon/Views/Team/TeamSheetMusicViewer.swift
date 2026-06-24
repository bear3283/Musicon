//
//  TeamSheetMusicViewer.swift
//  Musicon
//
//  팀 곡/콘티 악보 읽기 전용 뷰어 (P3b) — 이미지 배열을 받아 기존 곡 상세와 유사하게
//  가로 스크롤로 크게 표시. 탭하면 전체화면 확대(핀치 줌). 편집 기능 없음(보기 전용).
//  TeamSong·TeamSetlistItem 공용 — 모델이 아니라 [Data]를 받아 재사용.
//

import SwiftUI

struct TeamSheetMusicViewer: View {
    let images: [Data]
    var availableHeight: CGFloat = 600

    @State private var fullscreenIndex: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("악보")
                .font(.headline)
                .foregroundStyle(Color.textPrimary)

            if images.isEmpty {
                emptyState
            } else {
                imageScroller
            }
        }
        .fullScreenCover(item: Binding(
            get: { fullscreenIndex.map { IndexBox(id: $0) } },
            set: { fullscreenIndex = $0?.id }
        )) { box in
            TeamSheetFullscreenView(images: images, startIndex: box.id)
        }
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note.list")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("등록된 악보가 없습니다")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    // MARK: - Scroller

    private var imageScroller: some View {
        // 첫 이미지의 비율로 높이 계산 (기존 SheetMusicSection과 동일한 방식)
        let screenWidth = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
        let estimatedWidth = screenWidth - 32
        let calculatedHeight: CGFloat = {
            if let firstData = images.first, let firstImage = UIImage(data: firstData) {
                let aspect = firstImage.size.height / firstImage.size.width
                return min(max(estimatedWidth * aspect, 300), availableHeight)
            }
            return availableHeight
        }()

        return ScrollView(.horizontal, showsIndicators: images.count > 1) {
            LazyHStack(alignment: .top, spacing: 16) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, data in
                    if let uiImage = UIImage(data: data) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: calculatedHeight)
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                            .overlay(alignment: .topTrailing) {
                                if images.count > 1 {
                                    Text("\(index + 1)/\(images.count)")
                                        .font(.labelSmall)
                                        .padding(.horizontal, 8).padding(.vertical, 3)
                                        .background(Capsule().fill(.black.opacity(0.5)))
                                        .foregroundStyle(.white)
                                        .padding(8)
                                }
                            }
                            .onTapGesture { fullscreenIndex = index }
                    }
                }
            }
        }
        .frame(height: calculatedHeight)
    }
}

// MARK: - Fullscreen

private struct IndexBox: Identifiable { let id: Int }

struct TeamSheetFullscreenView: View {
    @Environment(\.dismiss) private var dismiss
    let images: [Data]
    let startIndex: Int

    @State private var selection: Int = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            TabView(selection: $selection) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, data in
                    if let uiImage = UIImage(data: data) {
                        ZoomableImage(image: uiImage)
                            .tag(index)
                    }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: images.count > 1 ? .automatic : .never))

            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding()
                    }
                }
                Spacer()
            }
        }
        .onAppear { selection = startIndex }
    }
}

// MARK: - Zoomable

private struct ZoomableImage: View {
    let image: UIImage
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1

    var body: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .scaleEffect(scale)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in scale = min(max(lastScale * value, 1), 4) }
                    .onEnded { _ in lastScale = scale }
            )
            .onTapGesture(count: 2) {
                withAnimation { scale = scale > 1 ? 1 : 2; lastScale = scale }
            }
    }
}
