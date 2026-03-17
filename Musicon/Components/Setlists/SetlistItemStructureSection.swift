//
//  SetlistItemStructureSection.swift
//  Musicon
//
//  Extracted from SetlistItemDetailView.swift
//  Structure section + Add/Edit section views for setlist items
//

import SwiftUI
import SwiftData

// MARK: - SetlistItemStructureSection

struct SetlistItemStructureSection: View {
    @Environment(\.modelContext) private var modelContext
    let item: SetlistItem
    @Binding var isEditing: Bool

    @State private var showingAddSection = false
    @State private var showingTemplateSheet = false
    @State private var editingSection: SetlistItemSection?
    @State private var deletingSection: SetlistItemSection?
    @State private var draggingSection: SetlistItemSection?
    @State private var showingClearAllAlert = false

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

            let sectionWidth: CGFloat = 55
            let sectionHeight: CGFloat = 44
            let dropZoneWidth: CGFloat = 32
            let itemSpacing: CGFloat = 6
            let lineSpacing: CGFloat = 16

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
        }
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    var normalModeView: some View {
        FlowLayout(spacing: Spacing.md) {
            ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                HStack(spacing: Spacing.sm) {
                    let sectionColor = getSectionColor(for: section)

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            editingSection = section
                        }
                    } label: {
                        Text(section.displayLabel)
                            .font(.callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(sectionColor)
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.sm)
                            .background(sectionColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                    }
                    .buttonStyle(.plain)

                    if index < sortedSections.count - 1 {
                        Image(systemName: "arrow.right")
                            .font(.callout)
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
                            .font(DeviceType.isIPad ? .title3 : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentGold)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 10 : 4)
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
                            .font(DeviceType.isIPad ? .title3 : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(typeColor)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 10 : 4)
                            .background(typeColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                    }
                    .buttonStyle(.plain)
                }

                ForEach(quickAddCustomSections) { customSection in
                    let buttonColor = Color(hex: customSection.colorHex) ?? Color.accentGold
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            addQuickCustomSection(customSection: customSection)
                        }
                    } label: {
                        Text(customSection.buttonText ?? customSection.name)
                            .font(DeviceType.isIPad ? .title3 : .callout)
                            .fontWeight(.semibold)
                            .foregroundStyle(buttonColor)
                            .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                            .padding(.vertical, DeviceType.isIPad ? 10 : 4)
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
            return Color(hex: customSection.colorHex) ?? .accentGold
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

// MARK: - AddSetlistItemSectionView

struct AddSetlistItemSectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem

    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 큰 프리뷰
                    VStack(spacing: 12) {
                        Text(LocalizedString.sectionPreview.localized)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            let previewColor = selectedType.color(context: modelContext)
                            Image(systemName: selectedType.icon)
                                .font(.title)
                                .foregroundStyle(previewColor)
                            Text(previewLabel)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(previewColor)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(selectedType.color(context: modelContext).opacity(0.15))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(selectedType.color(context: modelContext).opacity(0.3), lineWidth: 2)
                                )
                        )
                    }
                    .padding()
                    .background(Color(.systemGray6).opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    VStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(LocalizedString.sectionType.localized)
                                .font(.headline)

                            Menu {
                                ForEach(SectionType.allCases) { type in
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedType = type
                                        }
                                    } label: {
                                        Label {
                                            Text(type.displayName)
                                        } icon: {
                                            Image(systemName: type.icon)
                                                .foregroundStyle(type.color(context: modelContext))
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: selectedType.icon)
                                        .foregroundStyle(selectedType.color(context: modelContext))
                                    Text(selectedType.displayName)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        if selectedType == .custom {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(LocalizedString.sectionCustomName.localized)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                                    .textFieldStyle(.roundedBorder)
                                    .autocapitalization(.none)
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(LocalizedString.sectionLabel.localized)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            TextField("예: 1, 2, A, B, x2", text: $customLabel)
                                .textFieldStyle(.roundedBorder)
                                .autocapitalization(.none)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(LocalizedString.sectionAdd.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) { addSection() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func addSection() {
        if item.sections == nil { item.sections = [] }
        let section = SetlistItemSection(
            type: selectedType,
            order: item.sections?.count ?? 0,
            customLabel: customLabel.isEmpty ? nil : customLabel,
            customName: customName.isEmpty ? nil : customName
        )
        section.setlistItem = item
        item.sections?.append(section)
        modelContext.insert(section)
        item.setlist?.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - EditSetlistItemSectionLabelView

struct EditSetlistItemSectionLabelView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let section: SetlistItemSection
    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""
    @State private var showingDeleteAlert = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(spacing: 12) {
                        Text(LocalizedString.sectionPreview.localized)
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            let previewColor = selectedType.color(context: modelContext)
                            Image(systemName: selectedType.icon)
                                .font(.title)
                                .foregroundStyle(previewColor)
                            Text(previewLabel)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundStyle(previewColor)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(selectedType.color(context: modelContext).opacity(0.15))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(selectedType.color(context: modelContext).opacity(0.3), lineWidth: 2)
                                )
                        )
                    }
                    .padding()
                    .background(Color(.systemGray6).opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    VStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(LocalizedString.sectionType.localized)
                                .font(.headline)

                            Menu {
                                ForEach(SectionType.allCases) { type in
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedType = type
                                        }
                                    } label: {
                                        Label {
                                            Text(type.displayName)
                                        } icon: {
                                            Image(systemName: type.icon)
                                                .foregroundStyle(type.color(context: modelContext))
                                        }
                                    }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: selectedType.icon)
                                        .foregroundStyle(selectedType.color(context: modelContext))
                                    Text(selectedType.displayName)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(Color(.systemGray6))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }

                        if selectedType == .custom {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(LocalizedString.sectionCustomName.localized)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $customName)
                                    .textFieldStyle(.roundedBorder)
                                    .autocapitalization(.none)
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(LocalizedString.sectionLabel.localized)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            TextField("예: 1, 2, A, B, x2", text: $customLabel)
                                .textFieldStyle(.roundedBorder)
                                .autocapitalization(.none)
                        }

                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            Label(LocalizedString.sectionDelete.localized, systemImage: "trash")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red.opacity(0.1))
                                .foregroundStyle(.red)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(LocalizedString.sectionEdit.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) { saveLabel() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentGold)
                }
            }
            .alert(LocalizedString.sectionDelete.localized, isPresented: $showingDeleteAlert) {
                Button(LocalizedString.actionCancel.localized, role: .cancel) { }
                Button(LocalizedString.actionDelete.localized, role: .destructive) { deleteSection() }
            } message: {
                Text(LocalizedString.sectionDeleteConfirm.localized)
            }
            .onAppear {
                selectedType = section.type ?? .verse
                customLabel = section.customLabel ?? ""
                customName = section.customName ?? ""
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue
        return customLabel.isEmpty ? baseName : "\(baseName)\(customLabel)"
    }

    private func saveLabel() {
        section.type = selectedType
        section.customLabel = customLabel.isEmpty ? nil : customLabel
        section.customName = customName.isEmpty ? nil : customName
        section.setlistItem?.setlist?.updatedAt = Date()
        try? modelContext.save()
        dismiss()
    }

    private func deleteSection() {
        guard let item = section.setlistItem else {
            dismiss()
            return
        }

        if let index = item.sections?.firstIndex(where: { $0.id == section.id }) {
            item.sections?.remove(at: index)
            modelContext.delete(section)
            let sortedSections = (item.sections ?? []).sorted { $0.order < $1.order }
            for (index, section) in sortedSections.enumerated() {
                section.order = index
            }
            item.setlist?.updatedAt = Date()
            try? modelContext.save()
        }

        dismiss()
    }
}
