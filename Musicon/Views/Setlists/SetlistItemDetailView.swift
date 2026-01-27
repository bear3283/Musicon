//
//  SetlistItemDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//  Updated on 2025-11-01 - Componentized and fixed scroll UX
//

import SwiftUI
import SwiftData

// Component now imported from Components/Setlists/
// - SetlistItemSheetMusicSection (with scroll UX fix)

struct SetlistItemDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem

    @State private var isEditing = true
    @State private var showingOriginalSong = false

    var sortedItems: [SetlistItem] {
        (item.setlist?.items ?? []).sorted { $0.order < $1.order }
    }

    var currentOrder: Int {
        sortedItems.firstIndex(where: { $0.id == item.id }).map { $0 + 1 } ?? 1
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    // 패딩이 필요한 상단 섹션들
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        // 순서 + 곡 정보 (한 행에 배치)
                        SetlistItemOrderAndInfoSection(
                            order: currentOrder,
                            total: sortedItems.count,
                            item: item,
                            isEditing: $isEditing
                        )

                        Divider()

                        // 곡 구조 섹션
                        SetlistItemStructureSection(item: item, isEditing: $isEditing)

                        Divider()
                    }
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)

                    // 악보 섹션 - 전체 너비 사용 (패딩 없음)
                    // Note: availableHeight is deprecated, using internal dynamic calculation
                    SetlistItemSheetMusicSection(item: item)

                    // 패딩이 필요한 하단 섹션들
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        Divider()

                        // 콘티 메모 섹션
                        SetlistItemNotesSection(item: item)
                    }
                    .padding(.horizontal, DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .tint(.accentGold)
            .toolbar {
                // 원곡 바로가기 버튼 (원곡이 있을 때만)
                if item.originalSong != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showingOriginalSong = true
                        } label: {
                            Label("원곡 보기", systemImage: "music.note")
                                .labelStyle(.titleAndIcon)
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel("원곡 보기")
                        .accessibilityHint("원본 곡 상세 화면으로 이동합니다")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .navigationDestination(isPresented: $showingOriginalSong) {
                if let song = item.originalSong {
                    SongDetailView(song: song)
                }
            }
        }
    }
}

// 순서 + 곡 정보 통합 섹션
struct SetlistItemOrderAndInfoSection: View {
    @Environment(\.modelContext) private var modelContext
    let order: Int
    let total: Int
    let item: SetlistItem
    @Binding var isEditing: Bool

    @State private var editedKey: String = "C"
    @State private var editedTempo: Int = 120
    @State private var editedTimeSignature: String = "4/4"
    @State private var editedYoutubeLink: String = ""

    let keys = [
        "C", "C#", "Db", "D", "D#", "Eb", "E", "Fb", "F", "F#", "Gb", "G", "G#", "Ab", "A", "A#", "Bb", "B", "Cb"
    ]
    let tempoOptions = Array(stride(from: 40, through: 200, by: 1))
    let timeSignatures = ["4/4", "3/4", "6/8", "2/4", "5/4", "7/8", "12/8"]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            // 순서 정보 + 곡 정보 제목 (한 줄)
            HStack(alignment: .center) {
                // 순서
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(LocalizedString.setlistItemOrder.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                    Text("\(order) / \(total)")
                        .font(.titleLarge)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.accentGold)
                }

                Spacer()

                // 곡 정보 레이블
                Text(LocalizedString.songInfo.localized)
                    .font(.titleMedium)
            }

            // 가로 배치된 피커
            HStack(spacing: DeviceType.isIPad ? 8 : 4) {
                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicKey.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.musicKey.localized, selection: $editedKey) {
                        ForEach(keys, id: \.self) { keyOption in
                            Text(keyOption).tag(keyOption)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                    .onChange(of: editedKey) { _, _ in
                        saveChanges()
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicTempo.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.musicTempo.localized, selection: $editedTempo) {
                        ForEach(tempoOptions, id: \.self) { bpm in
                            Text("\(bpm)").tag(bpm)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                    .onChange(of: editedTempo) { _, _ in
                        saveChanges()
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicTimeSignature.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.musicTimeSignature.localized, selection: $editedTimeSignature) {
                        ForEach(timeSignatures, id: \.self) { signature in
                            Text(signature).tag(signature)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                    .onChange(of: editedTimeSignature) { _, _ in
                        saveChanges()
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .frame(height: DeviceType.isIPad ? 120 : 100)
            .padding(.horizontal, DeviceType.isIPad ? 12 : 6)
            .padding(.vertical, DeviceType.isIPad ? 12 : 8)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))

            // 유튜브 링크 입력
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("YouTube 링크")
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                TextField("이곳에 링크를 넣어주세요", text: $editedYoutubeLink)
                    .font(.bodyMedium)
                    .textFieldStyle(.plain)
                    .padding(Spacing.md)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                    .tint(.accentGold)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
                    .onChange(of: editedYoutubeLink) { _, _ in
                        saveChanges()
                    }
                    .accessibilityLabel("유튜브 링크")
                    .accessibilityHint("곡의 유튜브 링크를 입력하세요")
            }
        }
        .onAppear {
            loadCurrentValues()
        }
    }

    private func loadCurrentValues() {
        editedKey = item.key ?? "C"
        editedTempo = item.tempo ?? 120
        editedTimeSignature = item.timeSignature ?? "4/4"
        editedYoutubeLink = item.youtubeLink ?? ""
    }

    private func saveChanges() {
        item.key = editedKey
        item.tempo = editedTempo
        item.timeSignature = editedTimeSignature

        let trimmedLink = editedYoutubeLink.trimmingCharacters(in: .whitespacesAndNewlines)
        item.youtubeLink = trimmedLink.isEmpty ? nil : trimmedLink

        item.setlist?.updatedAt = Date()
        try? modelContext.save()
    }
}

// 콘티 메모 섹션
struct SetlistItemNotesSection: View {
    @Environment(\.modelContext) private var modelContext
    let item: SetlistItem

    @State private var notes: String = ""
    @FocusState private var isNotesFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(LocalizedString.setlistItemNotes.localized)
                .font(.titleMedium)

            TextEditor(text: $notes)
                .frame(minHeight: 100)
                .padding(Spacing.sm)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                .overlay(
                    RoundedRectangle(cornerRadius: CornerRadius.small)
                        .stroke(Color(.systemGray4), lineWidth: 0.5)
                )
                .focused($isNotesFocused)
                .tint(.accentGold)
                .onChange(of: isNotesFocused) { _, isFocused in
                    if !isFocused {
                        saveNotes()
                    }
                }
                .accessibilityLabel(LocalizedString.setlistItemNotes.localized)
                .accessibilityHint(LocalizedString.setlistItemNotesPlaceholder.localized)
        }
        .onAppear {
            notes = item.notes ?? ""
        }
    }

    private func saveNotes() {
        item.notes = notes.isEmpty ? nil : notes
        item.setlist?.updatedAt = Date()
        try? modelContext.save()
    }
}

// 콘티 아이템 구조 섹션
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

            // 모든 섹션 초기화 버튼 (편집 모드이고 섹션이 있을 때만 표시)
            if !sortedSections.isEmpty && isEditing {
                Button {
                    showingClearAllAlert = true
                } label: {
                    HStack {
                        Image(systemName: "trash.fill")
                            .font(.callout)
                        Text("모든 섹션 초기화")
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
                .accessibilityLabel("모든 섹션 초기화")
                .accessibilityHint("모든 섹션을 한번에 삭제합니다")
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
        .alert("섹션 삭제", isPresented: Binding(
            get: { deletingSection != nil },
            set: { if !$0 { deletingSection = nil } }
        )) {
            Button("취소", role: .cancel) {
                deletingSection = nil
            }
            Button("삭제", role: .destructive) {
                if let section = deletingSection {
                    deleteSection(section)
                    deletingSection = nil
                }
            }
        } message: {
            Text("이 섹션을 삭제하시겠습니까?")
        }
        .alert("모든 섹션 초기화", isPresented: $showingClearAllAlert) {
            Button("취소", role: .cancel) {
                showingClearAllAlert = false
            }
            Button("모두 삭제", role: .destructive) {
                clearAllSections()
                showingClearAllAlert = false
            }
        } message: {
            Text("모든 섹션을 삭제하시겠습니까? 이 작업은 되돌릴 수 없습니다.")
        }
    }

    private func clearAllSections() {
        // 모든 섹션 삭제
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
            // 편집 모드 안내
            HStack(spacing: 6) {
                Image(systemName: "hand.draw")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("드래그하여 순서를 변경하세요")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            // FlowLayout으로 자동 줄바꿈
            let sectionWidth: CGFloat = 55
            let sectionHeight: CGFloat = 44
            let dropZoneWidth: CGFloat = 32
            let itemSpacing: CGFloat = 6
            let lineSpacing: CGFloat = 16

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
                            .accessibilityLabel("\(section.displayLabel) 섹션 삭제")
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
                        .accessibilityHint("드래그하여 화살표 영역에 드롭하세요")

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
                // 세트 적용 버튼 (가장 왼쪽)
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

                // 빠른 추가 활성화된 기본 섹션 버튼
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

                // 빠른 추가 활성화된 커스텀 섹션 버튼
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

                // 자율 섹션 추가 버튼 (가장 오른쪽)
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
                .accessibilityLabel("자율 섹션 추가")
                .accessibilityHint("새로운 섹션을 자유롭게 추가합니다")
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
        // 기본 섹션 타입의 경우 SectionDefault를 고려한 색상 사용
        return (section.type ?? .verse).color(context: modelContext)
    }

    private func deleteSection(_ section: SetlistItemSection) {
        if let index = item.sections?.firstIndex(where: { $0.id == section.id }) {
            item.sections?.remove(at: index)
            modelContext.delete(section)

            // 순서 재정렬
            for (newOrder, sec) in sortedSections.enumerated() {
                sec.order = newOrder
            }

            item.setlist?.updatedAt = Date()
            try? modelContext.save()
        }
    }

    private func addQuickSection(type: SectionType) {
        // 옵셔널 배열 초기화
        if item.sections == nil {
            item.sections = []
        }

        // 생성될 섹션 텍스트 가져오기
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
        if item.sections == nil {
            item.sections = []
        }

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

// 콘티 아이템 섹션 추가 뷰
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

                    // 편집 폼
                    VStack(spacing: 24) {
                        // 섹션 타입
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

                        // 커스텀 입력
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
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionAdd.localized) {
                        addSection()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
        }
    }

    private var previewLabel: String {
        let baseName = selectedType == .custom && !customName.isEmpty ? customName : selectedType.rawValue

        if customLabel.isEmpty {
            return baseName
        } else {
            return "\(baseName)\(customLabel)"
        }
    }

    private func addSection() {
        // 옵셔널 배열 초기화
        if item.sections == nil {
            item.sections = []
        }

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

// Component extracted to Components/Setlists/SetlistItemSheetMusicSection.swift

// 섹션 라벨 편집 뷰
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

                    // 편집 폼
                    VStack(spacing: 24) {
                        // 섹션 타입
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

                        // 커스텀 입력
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

                        // 삭제 버튼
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
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        saveLabel()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .alert("섹션 삭제", isPresented: $showingDeleteAlert) {
                Button("취소", role: .cancel) { }
                Button("삭제", role: .destructive) {
                    deleteSection()
                }
            } message: {
                Text("이 섹션을 삭제하시겠습니까?")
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

        if customLabel.isEmpty {
            return baseName
        } else {
            return "\(baseName)\(customLabel)"
        }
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

            // 순서 재정렬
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

#Preview {
    let song = Song(title: "Amazing Grace", tempo: 120, key: "C", timeSignature: "4/4")
    let item = SetlistItem(order: 0, cloneFrom: song)

    return SetlistItemDetailView(item: item)
        .modelContainer(for: [Song.self, Setlist.self, SetlistItem.self, SetlistItemSection.self], inMemory: true)
}
