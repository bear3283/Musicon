//
//  SetlistSongDetailCard.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Detailed song card with number, info, structure, and sheet music
//

import SwiftUI
import SwiftData
import PencilKit

struct SetlistSongDetailCard: View {
    @Environment(\.modelContext) private var modelContext
    let index: Int
    let item: SetlistItem
    let isEditing: Bool
    let onDelete: () -> Void
    var isIPad: Bool = false

    @State private var showingItemDetail = false
    @State private var showingDeleteAlert = false

    @Query private var customSections: [CustomSectionType]

    // 첫 번째 악보 이미지 비율로 높이 동적 계산
    private var sheetMusicDisplayHeight: CGFloat {
        guard let firstData = item.sheetMusicImages.first,
              let uiImage = UIImage(data: firstData) else { return 300 }
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        let screenWidth = scene?.screen.bounds.width ?? 390
        let cardPadding: CGFloat = 32 // .padding() = 16 each side
        let paddingOffset: CGFloat = isIPad ? Spacing.xxl : Spacing.lg
        let imageWidth = screenWidth - cardPadding - (paddingOffset * 2)
        let aspectRatio = uiImage.size.width / uiImage.size.height
        return imageWidth / aspectRatio
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            // 헤더: 번호, 제목, 삭제 버튼
            HStack(alignment: .center, spacing: Spacing.md) {
                // 번호
                Text("\(index)")
                    .font(isIPad ? .largeTitle : .displaySmall)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.accentGold)
                    .frame(width: isIPad ? 60 : 40)

                // 곡 제목
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(isIPad ? .title3 : .titleSmall)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                // 편집 버튼
                Button {
                    showingItemDetail = true
                } label: {
                    Image(systemName: "pencil")
                        .font(isIPad ? .title2 : .body)
                        .foregroundStyle(Color.accentGold)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedString.setlistSongEditLabel.localized)
                .accessibilityHint(LocalizedString.setlistSongEditHint.localized)

                // 삭제 버튼 (편집 모드에서만)
                if isEditing {
                    Button {
                        showingDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                            .font(isIPad ? .title2 : .body)
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(LocalizedString.setlistSongDeleteLabel.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistItemDeleteHint.localized(item.title))
                }
            }

            // 곡 정보
            HStack(spacing: Spacing.sm) {
                if let youtubeLink = item.youtubeLink, !youtubeLink.isEmpty,
                   let youtubeURL = URL(string: youtubeLink) {
                    Link(destination: youtubeURL) {
                        Image(systemName: "play.circle.fill")
                            .font(isIPad ? .title3 : .callout)
                            .foregroundStyle(.red)
                    }
                }

                if let key = item.key {
                    Badge(key, style: .code, isLarge: isIPad)
                }

                if let tempo = item.tempo {
                    Badge("\(tempo) BPM", style: .tempo, isLarge: isIPad)
                }

                if let timeSignature = item.timeSignature {
                    Badge(timeSignature, style: .signature, isLarge: isIPad)
                }

                if item.notes != nil {
                    Image(systemName: "note.text")
                        .font(isIPad ? .title3 : .labelMedium)
                        .foregroundStyle(Color.textSecondary)
                }
            }

            // 곡 구조
            if !(item.sections ?? []).isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(LocalizedString.songStructure.localized)
                        .font(isIPad ? .headline : .subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    let sortedSections = (item.sections ?? []).sorted(by: { $0.order < $1.order })

                    FlowLayout(spacing: isIPad ? 8 : 6) {
                        ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                            HStack(spacing: isIPad ? 4 : 3) {
                                let sectionColor = getSectionColor(for: section)
                                Text(section.displayLabel)
                                    .font(isIPad ? .body : .caption)
                                    .fontWeight(.medium)
                                    .foregroundStyle(sectionColor)
                                    .padding(.horizontal, isIPad ? 12 : 8)
                                    .padding(.vertical, isIPad ? 6 : 4)
                                    .background(sectionColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: isIPad ? 8 : 6))

                                if index < sortedSections.count - 1 {
                                    Image(systemName: "arrow.right")
                                        .font(isIPad ? .callout : .caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            // 악보 이미지
            if !item.sheetMusicImages.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(LocalizedString.sheetMusicSectionTitle.localized)
                        .font(isIPad ? .headline : .subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    let paddingOffset: CGFloat = isIPad ? Spacing.xxl : Spacing.lg

                    GeometryReader { geometry in
                        let availableWidth = geometry.size.width
                        let imageWidth = availableWidth - (paddingOffset * 2)

                        ScrollView(.horizontal, showsIndicators: false) {
                            LazyHStack(alignment: .top, spacing: 16) {
                                ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                    if let uiImage = UIImage(data: imageData) {
                                        let displaySize = calculateDisplaySize(
                                            imageSize: CGSize(width: uiImage.size.width, height: uiImage.size.height),
                                            imageWidth: imageWidth
                                        )

                                        ZStack(alignment: .topLeading) {
                                            Image(uiImage: uiImage)
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: displaySize.width, height: displaySize.height)
                                                .overlay {
                                                    let imagePins = item.pins(forImageIndex: index)
                                                    let annotationDrawing = item.annotation(forImageIndex: index)
                                                    if !imagePins.isEmpty || !annotationDrawing.strokes.isEmpty {
                                                        GeometryReader { geo in
                                                            let rect = renderedImageRect(imageSize: uiImage.size, in: geo.size)

                                                            // 필기 오버레이
                                                            // 드로잉은 전체화면 뷰어 좌표계로 저장됨.
                                                            // UIScreen 크기 기반으로 원래 캔버스 크기를 추정한 뒤
                                                            // 썸네일 rect에 맞게 스케일링해 표시한다.
                                                            if !annotationDrawing.strokes.isEmpty {
                                                                let screenSize = UIScreen.main.bounds.size
                                                                let drawingCanvasSize = renderedImageRect(imageSize: uiImage.size, in: screenSize).size
                                                                let annotationImage = annotationDrawing.image(
                                                                    from: CGRect(origin: .zero, size: drawingCanvasSize),
                                                                    scale: UIScreen.main.scale
                                                                )
                                                                Image(uiImage: annotationImage)
                                                                    .resizable()
                                                                    .frame(width: rect.width, height: rect.height)
                                                                    .position(x: rect.midX, y: rect.midY)
                                                                    .allowsHitTesting(false)
                                                            }

                                                            // 핀 오버레이
                                                            ForEach(imagePins) { pin in
                                                                PinBadgeView(pin: pin, baseScale: 0.7)
                                                                    .position(
                                                                        x: rect.minX + pin.normalizedX * rect.width,
                                                                        y: rect.minY + pin.normalizedY * rect.height
                                                                    )
                                                                    .allowsHitTesting(false)
                                                            }
                                                        }
                                                    }
                                                }
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                        .frame(width: displaySize.width, height: displaySize.height)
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
                    .frame(height: sheetMusicDisplayHeight)

                    // 메모 (악보 바로 아래)
                    if let notes = item.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(LocalizedString.setlistItemNotes.localized)
                                .font(isIPad ? .headline : .subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)

                            Text(notes.detectLinks())
                                .font(isIPad ? .body : .caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(isIPad ? 12 : 8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .background {
            if DeviceType.isIPad {
                Color.clear
                    .fullScreenCover(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
            } else {
                Color.clear
                    .sheet(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
            }
        }
        .alert(LocalizedString.setlistCardDeleteTitle.localized, isPresented: $showingDeleteAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {}
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                onDelete()
            }
        } message: {
            Text(LocalizedString.setlistCardDeleteMessage.localized)
        }
    }

    // MARK: - Helper Functions

    private func calculateDisplaySize(imageSize: CGSize, imageWidth: CGFloat) -> CGSize {
        let aspectRatio = imageSize.width / imageSize.height
        let width = imageWidth
        let height = width / aspectRatio
        return CGSize(width: width, height: height)
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex) ?? .accentGold
        }
        return (section.type ?? .verse).color(context: modelContext)
    }
}
