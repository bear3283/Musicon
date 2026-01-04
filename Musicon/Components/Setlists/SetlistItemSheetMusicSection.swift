//
//  SetlistItemSheetMusicSection.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Sheet music section for setlist items
//

import SwiftUI

struct SetlistItemSheetMusicSection: View {
    let item: SetlistItem
    var availableHeight: CGFloat? = nil

    @State private var selectedImageIndex: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 헤더
            Text("악보")
                .font(.headline)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

            if item.sheetMusicImages.isEmpty {
                // 빈 상태
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text("악보 이미지가 없습니다")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("원본 곡에서 악보를 추가해주세요")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            } else {
                // 악보 이미지 ScrollView
                let paddingOffset: CGFloat = DeviceType.isIPad ? Spacing.xxl : Spacing.lg

                // 첫 번째 이미지의 aspect ratio를 기준으로 높이 계산
                let calculatedHeight: CGFloat = {
                    if let firstImageData = item.sheetMusicImages.first,
                       let firstImage = UIImage(data: firstImageData) {
                        let aspectRatio = firstImage.size.height / firstImage.size.width
                        // 화면 너비에서 padding을 뺀 값을 기준으로 높이 계산
                        let estimatedWidth = UIScreen.main.bounds.width - (paddingOffset * 2) - 32 // 추가 여백 고려
                        let calculatedImageHeight = estimatedWidth * aspectRatio
                        // 최소/최대 높이 제한
                        return min(max(calculatedImageHeight, 300), availableHeight ?? 600)
                    }
                    return availableHeight ?? 600
                }()

                GeometryReader { geometry in
                    let availableWidth = geometry.size.width
                    let imageWidth = availableWidth - (paddingOffset * 2)

                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(alignment: .top, spacing: 16) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    Button {
                                        selectedImageIndex = index
                                    } label: {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: imageWidth)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("악보 이미지 \(index + 1)")
                                    .accessibilityHint("크게 보려면 누르세요")
                                    .scrollTransition { content, phase in
                                        content
                                            .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, paddingOffset)
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                }
                .frame(height: calculatedHeight)
            }
        }
        .background {
            if DeviceType.isIPad {
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(item: Binding(
                        get: { selectedImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(
                                item: item,
                                images: item.sheetMusicImages,
                                currentIndex: editIndex.index
                            )
                        }
                    }
            } else {
                // iPhone: sheet with large detent
                Color.clear
                    .sheet(item: Binding(
                        get: { selectedImageIndex.map { SheetMusicEditIndex(index: $0) } },
                        set: { selectedImageIndex = $0?.index }
                    )) { editIndex in
                        if editIndex.index < item.sheetMusicImages.count {
                            SetlistItemImageViewer(
                                item: item,
                                images: item.sheetMusicImages,
                                currentIndex: editIndex.index
                            )
                            .presentationDetents([.large])
                            .presentationDragIndicator(.hidden)
                        }
                    }
            }
        }
    }
}

// Helper struct for sheet presentation
struct SheetMusicEditIndex: Identifiable {
    let id = UUID()
    let index: Int
}

// iPhone용 이미지 뷰어 (보기만 가능)
struct SetlistItemImageViewer: View {
    @Environment(\.dismiss) private var dismiss
    let item: SetlistItem
    let images: [Data]
    @State var currentIndex: Int
    @State private var showPageIndicator = true
    @State private var hideTask: Task<Void, Never>?

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $currentIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, imageData in
                    if let uiImage = UIImage(data: imageData) {
                        ZoomableImageView(image: uiImage)
                            .tag(index)
                    }
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .never))
            .navigationTitle("악보 \(currentIndex + 1)/\(images.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") {
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if !sortedSections.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("구조")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)

                            FlowLayout(spacing: 6) {
                                ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                                    HStack(spacing: 3) {
                                        Text(section.displayLabel)
                                            .font(.caption)
                                            .fontWeight(.medium)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color(.systemGray5))
                                            .clipShape(RoundedRectangle(cornerRadius: 6))

                                        if index < sortedSections.count - 1 {
                                            Image(systemName: "arrow.right")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                    .frame(maxHeight: 120)
                    .background(Color(.systemBackground).opacity(0.95))
                }
            }
            .overlay(alignment: .bottom) {
                if showPageIndicator {
                    HStack(spacing: 8) {
                        ForEach(0..<images.count, id: \.self) { index in
                            Circle()
                                .fill(index == currentIndex ? Color.white : Color.white.opacity(0.5))
                                .frame(width: 8, height: 8)
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(Color.black.opacity(0.5))
                    .clipShape(Capsule())
                    .padding(.bottom, 20)
                    .transition(.opacity)
                }
            }
            .onChange(of: currentIndex) { _, _ in
                showIndicatorTemporarily()
            }
            .onAppear {
                showIndicatorTemporarily()
            }
        }
    }

    private func showIndicatorTemporarily() {
        hideTask?.cancel()
        withAnimation {
            showPageIndicator = true
        }
        hideTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled {
                withAnimation {
                    showPageIndicator = false
                }
            }
        }
    }
}

// ZoomableImageView는 SheetMusicSection.swift에 정의되어 있음
