//
//  SetlistSongDetailCard.swift
//  Musicon
//
//  Extracted on 2025-11-01
//  Detailed song card with number, info, structure, and sheet music
//

import SwiftUI
import SwiftData

struct SetlistSongDetailCard: View {
    @Environment(\.modelContext) private var modelContext
    let index: Int
    let item: SetlistItem
    let isEditing: Bool
    let onDelete: () -> Void
    var isIPad: Bool = false
    var availableHeight: CGFloat = 1000

    @State private var showingItemDetail = false
    @State private var showingDeleteAlert = false

    @Query private var customSections: [CustomSectionType]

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
                .accessibilityLabel("곡 편집")
                .accessibilityHint("코드, 템포, 구조, 메모를 변경할 수 있습니다")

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
                    .accessibilityLabel("곡 삭제")
                    .accessibilityHint("\(item.title)을(를) 콘티에서 삭제합니다")
                }
            }

            // 곡 정보
            HStack(spacing: Spacing.sm) {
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
                    Text("구조")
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
                    Text("악보")
                        .font(isIPad ? .headline : .subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)

                    GeometryReader { geometry in
                        let imageWidth: CGFloat = geometry.size.width
                        let spacing: CGFloat = 16

                        ScrollView(.horizontal, showsIndicators: false) {
                            LazyHStack(alignment: .top, spacing: spacing) {
                                ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                    if let uiImage = UIImage(data: imageData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: imageWidth)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .scrollTransition { content, phase in
                                                content
                                                    .scaleEffect(phase.isIdentity ? 1 : 0.95)
                                            }
                                    }
                                }
                            }
                            .scrollTargetLayout()
                        }
                        .scrollTargetBehavior(.viewAligned)
                    }
                    .frame(height: isIPad ? 700 : 550)

                    // 메모 (악보 바로 아래)
                    if let notes = item.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("메모")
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
                // iPad: 전체화면 모달
                Color.clear
                    .fullScreenCover(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
            } else {
                // iPhone: sheet
                Color.clear
                    .sheet(isPresented: $showingItemDetail) {
                        SetlistItemDetailView(item: item)
                    }
            }
        }
        .alert("곡 삭제", isPresented: $showingDeleteAlert) {
            Button("취소", role: .cancel) {}
            Button("삭제", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("이 곡을 콘티에서 삭제하시겠습니까?")
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex) ?? .accentGold
        }
        // 기본 섹션 타입의 경우 SectionDefault를 고려한 색상 사용
        return (section.type ?? .verse).color(context: modelContext)
    }
}
