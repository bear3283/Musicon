//
//  CreateSongStructureSection.swift
//  Musicon
//
//  Created by bear on 11/9/25.
//

import SwiftUI
import SwiftData

/// 새 곡 생성 시 사용하는 구조 편집 섹션 (SongStructureSection과 동일한 UI)
struct CreateSongStructureSection: View {
    @Environment(\.modelContext) private var modelContext

    @Binding var sections: [TempSection]
    @Binding var isEditing: Bool

    @Query private var sectionDefaults: [SectionDefault]
    @Query private var customSections: [CustomSectionType]
    @Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]

    @State private var showingAddSection = false
    @State private var showingTemplateSheet = false
    @State private var editingSection: TempSection?
    @State private var deletingSection: TempSection?
    @State private var draggingSection: TempSection?
    @State private var structureWidth: CGFloat = 0   // 편집 모드 박스 폭 동적 계산용

    var sortedSections: [TempSection] {
        sections.sorted { $0.order < $1.order }
    }

    // 빠른 추가로 활성화된 기본 섹션 타입만 필터링
    var quickAddSectionTypes: [SectionType] {
        SectionType.allCases.filter { type in
            if type == .custom {
                return false
            }

            if let sectionDefault = sectionDefaults.first(where: { $0.sectionTypeRawValue == type.rawValue }) {
                return sectionDefault.isQuickAdd
            }

            return true
        }
    }

    // 빠른 추가로 활성화된 커스텀 섹션만 필터링
    var quickAddCustomSections: [CustomSectionType] {
        customSections.filter { $0.isQuickAdd }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 헤더: 제목 + 빠른 추가 버튼
            HStack(spacing: 20) {
                Text(LocalizedString.structureTitle.localized)
                    .font(.headline)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // 세트 적용 버튼 (가장 왼쪽)
                        if !templates.isEmpty {
                            Button {
                                showingTemplateSheet = true
                            } label: {
                                Image(systemName: "square.stack")
                                    .font(DeviceType.isIPad ? .title3 : .callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.accentGold)
                                    .padding(.horizontal, DeviceType.isIPad ? 22 : 8)
                                    .padding(.vertical, DeviceType.isIPad ? 12 : 4)
                                    .background(Color.accentGold.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 10 : 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(LocalizedString.structureApplyTemplate.localized)
                            .accessibilityHint(LocalizedString.structureApplyTemplateHint.localized)
                        }

                        // 기본 섹션 버튼
                        ForEach(quickAddSectionTypes) { type in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                    addQuickSection(type: type)
                                }
                            } label: {
                                let typeColor = type.color(context: modelContext)
                                Text(SectionDefaultsManager.getButtonText(for: type, context: modelContext))
                                    .font(DeviceType.isIPad ? .title3 : .callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(typeColor)
                                    .padding(.horizontal, DeviceType.isIPad ? 22 : 8)
                                    .padding(.vertical, DeviceType.isIPad ? 12 : 4)
                                    .background(typeColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 10 : 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(type.displayName) \(LocalizedString.structureAddFreeSection.localized)")
                            .accessibilityHint("\(LocalizedString.structureAddFreeSectionHint.localized) (\(type.displayName))")
                        }

                        // 커스텀 섹션 버튼
                        ForEach(quickAddCustomSections) { customSection in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                    addQuickCustomSection(customSection: customSection)
                                }
                            } label: {
                                Text(customSection.buttonText ?? customSection.name)
                                    .font(DeviceType.isIPad ? .title3 : .callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(customSection.color)
                                    .padding(.horizontal, DeviceType.isIPad ? 22 : 8)
                                    .padding(.vertical, DeviceType.isIPad ? 12 : 4)
                                    .background(customSection.color.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 10 : 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(customSection.name) \(LocalizedString.structureAddFreeSection.localized)")
                            .accessibilityHint("\(LocalizedString.structureAddFreeSectionHint.localized) (\(customSection.name))")
                        }

                        // 자율 섹션 추가 버튼 (가장 오른쪽)
                        Button {
                            showingAddSection = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(DeviceType.isIPad ? .title3 : .callout)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.accentGold)
                                .padding(.horizontal, DeviceType.isIPad ? 22 : 8)
                                .padding(.vertical, DeviceType.isIPad ? 12 : 4)
                                .background(Color.accentGold.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 10 : 4))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(LocalizedString.structureAddFreeSection.localized)
                        .accessibilityHint(LocalizedString.structureAddFreeSectionHint.localized)
                    }
                }
                .trailingScrollFade()

                // 순서 변경 토글 버튼 (섹션이 2개 이상일 때만 표시)
                if sortedSections.count >= 2 {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            isEditing.toggle()
                        }
                    } label: {
                        Image(systemName: isEditing ? "checkmark" : "arrow.up.arrow.down")
                            .font(DeviceType.isIPad ? .title3 : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(isEditing ? Color.accentGold : .secondary)
                            .padding(.horizontal, DeviceType.isIPad ? 18 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 12 : 4)
                            .background(isEditing ? Color.accentGold.opacity(0.15) : Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 10 : 4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isEditing ? LocalizedString.structureReorderDone.localized : LocalizedString.structureReorder.localized)
                    .accessibilityHint(isEditing ? LocalizedString.structureReorderDoneHint.localized : LocalizedString.structureReorderHint.localized)
                }
            }

            if sortedSections.isEmpty {
                // 빈 상태
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.structureEmpty.localized)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(LocalizedString.structureEmptyHint.localized)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
            } else if isEditing {
                // 편집 모드: FlowLayout + 드래그앤드롭
                VStack(alignment: .leading, spacing: 8) {
                    // 편집 모드 안내
                    HStack(spacing: 6) {
                        Image(systemName: "hand.draw")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(LocalizedString.structureDragHint.localized)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)

                    // FlowLayout으로 자동 줄바꿈
                    let sectionHeight: CGFloat = 44
                    let dropZoneWidth: CGFloat = DeviceType.isIPad ? 44 : 30
                    let itemSpacing: CGFloat = DeviceType.isIPad ? 6 : 4
                    let lineSpacing: CGFloat = 16
                    // iPhone은 가용 폭을 4등분해 박스가 가로를 꽉 채우도록 (iPad는 고정 크기)
                    let sectionWidth: CGFloat = {
                        if DeviceType.isIPad { return 55 }
                        guard structureWidth > 0 else { return 44 }
                        let columnWidth = (structureWidth - itemSpacing * 3) / 4
                        return max(40, floor(columnWidth - dropZoneWidth))
                    }()

                    FlowLayout(spacing: itemSpacing, lineSpacing: lineSpacing) {
                        ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                            HStack(spacing: 0) {
                                // 섹션 버튼 - 드래그 가능
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        editingSection = section
                                    }
                                } label: {
                                    let sectionColor = getSectionColor(for: section)
                                    VStack(spacing: 4) {
                                        Text(section.displayLabel)
                                            .font(.body)
                                            .fontWeight(.bold)
                                            .foregroundStyle(sectionColor)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(1)
                                    }
                                    .frame(width: sectionWidth, height: sectionHeight)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(sectionColor.opacity(0.15))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(.ultraThinMaterial)
                                                    .opacity(0.5)
                                            )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(sectionColor.opacity(0.3), lineWidth: 1)
                                    )
                                    .opacity(draggingSection?.id == section.id ? 0.4 : 1.0)
                                }
                                .buttonStyle(.plain)
                                .overlay(alignment: .topTrailing) {
                                    // 삭제 버튼
                                    Button {
                                        deletingSection = section
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 18))
                                            .foregroundStyle(.white)
                                            .background(
                                                Circle()
                                                    .fill(.red)
                                                    .frame(width: 18, height: 18)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 6, y: -6)
                                    .accessibilityLabel("\(section.displayLabel) \(LocalizedString.sectionDelete.localized)")
                                }
                                .draggable(section.id.uuidString) {
                                    let sectionColor = getSectionColor(for: section)
                                    Text(section.displayLabel)
                                        .font(.body)
                                        .fontWeight(.bold)
                                        .foregroundStyle(sectionColor)
                                        .frame(width: sectionWidth, height: sectionHeight)
                                        .background(sectionColor.opacity(0.3))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .onDrag {
                                    draggingSection = section
                                    return NSItemProvider(object: section.id.uuidString as NSString)
                                }
                                .accessibilityLabel(section.displayLabel)
                                .accessibilityHint(LocalizedString.structureDragHint.localized)

                                // 드롭 영역 (마지막이 아닐 때만)
                                if index < sortedSections.count - 1 {
                                    ZStack {
                                        // 터치 영역 확보를 위한 배경
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.clear)

                                        Image(systemName: "arrow.right")
                                            .font(.caption)
                                            .foregroundStyle(Color.accentGold.opacity(0.6))
                                    }
                                    .frame(width: dropZoneWidth, height: sectionHeight)
                                    .contentShape(Rectangle())
                                    .dropDestination(for: String.self) { droppedItems, location in
                                        guard let droppedId = droppedItems.first,
                                              let droppedUUID = UUID(uuidString: droppedId),
                                              let fromIndex = sortedSections.firstIndex(where: { $0.id == droppedUUID }) else {
                                            draggingSection = nil
                                            return false
                                        }

                                        let toIndex = index + 1
                                        guard fromIndex != toIndex && fromIndex != toIndex - 1 else {
                                            draggingSection = nil
                                            return false
                                        }

                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            var tempSections = sortedSections
                                            let fromSection = tempSections[fromIndex]
                                            tempSections.remove(at: fromIndex)

                                            let adjustedToIndex = fromIndex < toIndex ? toIndex - 1 : toIndex
                                            tempSections.insert(fromSection, at: adjustedToIndex)

                                            for (newIndex, sec) in tempSections.enumerated() {
                                                if let idx = sections.firstIndex(where: { $0.id == sec.id }) {
                                                    sections[idx].order = newIndex
                                                }
                                            }
                                        }

                                        draggingSection = nil
                                        return true
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                    .background(
                        GeometryReader { proxy in
                            Color.clear.preference(key: FlowAvailableWidthKey.self, value: proxy.size.width)
                        }
                    )
                    .onPreferenceChange(FlowAvailableWidthKey.self) { structureWidth = $0 }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                // 일반 모드: 연속 동일 섹션을 묶어 "V ×2" 형태로 표시
                let runs = sortedSections.groupedConsecutive(
                    by: { $0.displayLabel },
                    id: { $0.id }
                )
                FlowLayout(spacing: 4, lineSpacing: 12) {
                    ForEach(Array(runs.enumerated()), id: \.element.representative.id) { index, run in
                        HStack(spacing: 4) {
                            let section = run.representative
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    editingSection = section
                                }
                            } label: {
                                let sectionColor = getSectionColor(for: section)
                                Text(run.displayText(baseLabel: section.displayLabel))
                                    .font(DeviceType.isIPad ? .body : .callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(sectionColor)
                                    .padding(.horizontal, DeviceType.isIPad ? 14 : 13)
                                    .padding(.vertical, DeviceType.isIPad ? 9 : 7)
                                    .background(sectionColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 10 : CornerRadius.small))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(section.displayLabel)
                            .accessibilityHint(LocalizedString.sectionEdit.localized)

                            if index < runs.count - 1 {
                                Image(systemName: "arrow.right")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(.vertical, Spacing.sm)
            }
        }
        .sheet(isPresented: $showingAddSection) {
            CreateSectionView(sections: $sections)
        }
        .sheet(item: $editingSection) { section in
            EditTempSectionView(section: section, sections: $sections)
        }
        .sheet(isPresented: $showingTemplateSheet) {
            ApplyTemplateToCreateView(sections: $sections, templates: templates)
        }
        .alert(LocalizedString.sectionDelete.localized, isPresented: Binding(
            get: { deletingSection != nil },
            set: { if !$0 { deletingSection = nil } }
        )) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                deletingSection = nil
            }
            Button(LocalizedString.actionDelete.localized, role: .destructive) {
                if let section = deletingSection {
                    sections.removeAll { $0.id == section.id }
                    // 순서 재정렬
                    for (index, sec) in sortedSections.enumerated() {
                        if let idx = sections.firstIndex(where: { $0.id == sec.id }) {
                            sections[idx].order = index
                        }
                    }
                    deletingSection = nil
                }
            }
        } message: {
            Text(LocalizedString.sectionDeleteConfirm.localized)
        }
    }

    private func addQuickSection(type: SectionType) {
        // 생성될 섹션 텍스트 가져오기
        let sectionText = SectionDefaultsManager.getActualSectionText(for: type, context: modelContext)

        let section = TempSection(
            type: type,
            order: sections.count,
            customLabel: nil,
            customName: sectionText
        )
        sections.append(section)
    }

    private func addQuickCustomSection(customSection: CustomSectionType) {
        let section = TempSection(
            type: .custom,
            order: sections.count,
            customLabel: nil,
            customName: customSection.name,
            customColor: customSection.colorHex
        )
        sections.append(section)
    }

    private func getSectionColor(for section: TempSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex)
        }
        // 기본 섹션 타입의 경우 SectionDefault를 고려한 색상 사용
        return section.type.color(context: modelContext)
    }
}

#Preview {
    CreateSongStructureSection(sections: .constant([]), isEditing: .constant(false))
        .padding()
        .modelContainer(for: Song.self, inMemory: true)
}
