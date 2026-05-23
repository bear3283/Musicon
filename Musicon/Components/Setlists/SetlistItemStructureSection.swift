//
//  SetlistItemStructureSection.swift
//  Musicon
//
//  Extracted from SetlistItemDetailView.swift
//  Updated on 2026-03-26 — isEditing 내부 상태로 이동, AddSetlistItemSectionView/EditSetlistItemSectionLabelView 분리
//
//  Sub-views (separate files):
//  - AddSetlistItemSectionView.swift
//  - EditSetlistItemSectionLabelView.swift
//

import SwiftUI
import SwiftData

struct SetlistItemStructureSection: View {
    @Environment(\.modelContext) private var modelContext
    let item: SetlistItem

    @State private var isEditing = false   // 곡 구조와 동일: 읽기 우선 + 헤더 토글로 편집 진입
    @State private var showingAddSection = false
    @State private var showingTemplateSheet = false
    @State private var editingSection: SetlistItemSection?
    @State private var deletingSection: SetlistItemSection?
    @State private var draggingSection: SetlistItemSection?
    @State private var showingClearAllAlert = false
    @State private var structureWidth: CGFloat = 0   // 편집 모드 박스 폭 동적 계산용

    @Query private var sectionDefaults: [SectionDefault]
    @Query private var customSections: [CustomSectionType]
    @Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var quickAddSectionTypes: [SectionType] {
        SectionType.allCases.filter { type in
            if type == .custom { return false }
            if let sectionDefault = sectionDefaults.first(where: { $0.sectionTypeRawValue == type.rawValue }) {
                return sectionDefault.isQuickAdd
            }
            return true
        }
    }

    var quickAddCustomSections: [CustomSectionType] {
        customSections.filter { $0.isQuickAdd }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 20) {
                Text(LocalizedString.songStructure.localized)
                    .font(.headline)
                quickAddButtonsSection

                // 순서 변경 토글 (곡 구조와 동일) — 칩 위 고정, 섹션 2개 이상일 때
                if sortedSections.count >= 2 {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            isEditing.toggle()
                        }
                    } label: {
                        Image(systemName: isEditing ? "checkmark" : "arrow.up.arrow.down")
                            .font(DeviceType.isIPad ? .body : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(isEditing ? Color.brandAccent : .secondary)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 8 : 4)
                            .background(isEditing ? Color.brandAccent.opacity(0.15) : Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isEditing ? LocalizedString.structureReorderDone.localized : LocalizedString.structureReorder.localized)
                }
            }

            if sortedSections.isEmpty {
                emptySectionsView
            } else if isEditing {
                editingModeView
            } else {
                normalModeView
            }

            if !sortedSections.isEmpty && isEditing {
                Button {
                    showingClearAllAlert = true
                } label: {
                    HStack {
                        Image(systemName: "trash.fill")
                            .font(.callout)
                        Text(LocalizedString.structureClearAll.localized)
                            .font(.callout)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(.red)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedString.structureClearAll.localized)
                .accessibilityHint(LocalizedString.structureClearAllHint.localized)
            }
        }
        .sheet(isPresented: $showingAddSection) {
            AddSetlistItemSectionView(item: item)
        }
        .sheet(isPresented: $showingTemplateSheet) {
            ApplyTemplateToSetlistItemView(item: item, templates: templates)
        }
        .sheet(item: $editingSection) { section in
            EditSetlistItemSectionLabelView(section: section)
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
                    deleteSection(section)
                    deletingSection = nil
                }
            }
        } message: {
            Text(LocalizedString.sectionDeleteConfirm.localized)
        }
        .alert(LocalizedString.structureClearAllAlertTitle.localized, isPresented: $showingClearAllAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                showingClearAllAlert = false
            }
            Button(LocalizedString.structureClearAllAlertAction.localized, role: .destructive) {
                clearAllSections()
                showingClearAllAlert = false
            }
        } message: {
            Text(LocalizedString.structureClearAllAlertMessage.localized)
        }
    }

    private func clearAllSections() {
        if let sections = item.sections {
            for section in sections {
                modelContext.delete(section)
            }
            item.sections = []
        }
        item.setlist?.updatedAt = Date()
        try? modelContext.save()
    }

    var emptySectionsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note.list")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(LocalizedString.songStructureEmpty.localized)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(LocalizedString.songStructureEmpty.localized)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    var editingModeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "hand.draw")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(LocalizedString.structureDragHintMessage.localized)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            let sectionHeight: CGFloat = 44
            let dropZoneWidth: CGFloat = DeviceType.isIPad ? 32 : 30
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
                            .accessibilityLabel(LocalizedString.structureSectionDeleteA11y.localized(section.displayLabel))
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
                        .accessibilityHint(LocalizedString.structureDragHintMessage.localized)

                        if index < sortedSections.count - 1 {
                            ZStack {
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
                                    var sections = sortedSections
                                    let fromSection = sections[fromIndex]
                                    sections.remove(at: fromIndex)
                                    let adjustedToIndex = fromIndex < toIndex ? toIndex - 1 : toIndex
                                    sections.insert(fromSection, at: adjustedToIndex)
                                    for (newIndex, sec) in sections.enumerated() {
                                        sec.order = newIndex
                                    }
                                    item.setlist?.updatedAt = Date()
                                    try? modelContext.save()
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
    }

    var normalModeView: some View {
        let runs = sortedSections.groupedConsecutive(
            by: { $0.displayLabel },
            id: { $0.id }
        )
        return FlowLayout(spacing: 4, lineSpacing: 12) {
            ForEach(Array(runs.enumerated()), id: \.element.representative.id) { index, run in
                HStack(spacing: 4) {
                    let section = run.representative
                    let sectionColor = getSectionColor(for: section)

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            editingSection = section
                        }
                    } label: {
                        Text(run.displayText(baseLabel: section.displayLabel))
                            .font(DeviceType.isIPad ? .title3 : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(sectionColor)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 13)
                            .padding(.vertical, DeviceType.isIPad ? 9 : 7)
                            .background(sectionColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                    }
                    .buttonStyle(.plain)

                    if index < runs.count - 1 {
                        Image(systemName: "arrow.right")
                            .font(DeviceType.isIPad ? .body : .callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, Spacing.sm)
    }

    var quickAddButtonsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                if !templates.isEmpty {
                    Button {
                        showingTemplateSheet = true
                    } label: {
                        Image(systemName: "square.stack")
                            .font(DeviceType.isIPad ? .body : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentGold)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 7 : 4)
                            .background(Color.accentGold.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(quickAddSectionTypes) { type in
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            addQuickSection(type: type)
                        }
                    } label: {
                        let typeColor = type.color(context: modelContext)
                        Text(getSectionDefaultButtonText(for: type))
                            .font(DeviceType.isIPad ? .body : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(typeColor)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 7 : 4)
                            .background(typeColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(quickAddCustomSections) { customSection in
                    let buttonColor = Color(hex: customSection.colorHex)
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            addQuickCustomSection(customSection: customSection)
                        }
                    } label: {
                        Text(customSection.buttonText ?? customSection.name)
                            .font(DeviceType.isIPad ? .body : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(buttonColor)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 7 : 4)
                            .background(buttonColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    showingAddSection = true
                } label: {
                    Image(systemName: "pencil")
                        .font(DeviceType.isIPad ? .title3 : .callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentGold)
                        .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                        .padding(.vertical, DeviceType.isIPad ? 10 : 4)
                        .background(Color.accentGold.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedString.structureFreeSectionAdd.localized)
                .accessibilityHint(LocalizedString.structureFreeSectionAddHint.localized)
            }
        }
    }

    private func getSectionDefaultButtonText(for type: SectionType) -> String {
        if let sectionDefault = sectionDefaults.first(where: { $0.sectionTypeRawValue == type.rawValue }),
           let buttonText = sectionDefault.buttonText, !buttonText.isEmpty {
            return buttonText
        }
        return type.rawValue
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex)
        }
        return (section.type ?? .verse).color(context: modelContext)
    }

    private func deleteSection(_ section: SetlistItemSection) {
        if let index = item.sections?.firstIndex(where: { $0.id == section.id }) {
            item.sections?.remove(at: index)
            modelContext.delete(section)
            for (newOrder, sec) in sortedSections.enumerated() {
                sec.order = newOrder
            }
            item.setlist?.updatedAt = Date()
            try? modelContext.save()
        }
    }

    private func addQuickSection(type: SectionType) {
        if item.sections == nil { item.sections = [] }
        let sectionText = SectionDefaultsManager.getActualSectionText(for: type, context: modelContext)
        let section = SetlistItemSection(
            type: type,
            order: item.sections?.count ?? 0,
            customLabel: nil,
            customName: sectionText
        )
        section.setlistItem = item
        item.sections?.append(section)
        modelContext.insert(section)
        item.setlist?.updatedAt = Date()
        try? modelContext.save()
    }

    private func addQuickCustomSection(customSection: CustomSectionType) {
        if item.sections == nil { item.sections = [] }
        let section = SetlistItemSection(
            type: .custom,
            order: item.sections?.count ?? 0,
            customLabel: nil,
            customName: customSection.name
        )
        section.setlistItem = item
        item.sections?.append(section)
        modelContext.insert(section)
        item.setlist?.updatedAt = Date()
        try? modelContext.save()
    }
}
