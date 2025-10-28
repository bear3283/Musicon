//
//  SetlistItemDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//

import SwiftUI
import SwiftData

struct SetlistItemDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let item: SetlistItem

    @State private var isEditing = true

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

                    // 악보 섹션
                    SetlistItemSheetMusicSection(item: item)

                    Divider()

                    // 콘티 메모 섹션
                    SetlistItemNotesSection(item: item)
                }
                .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .tint(.accentGold)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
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

            // 가로 배치된 피커 (축소됨)
            HStack(spacing: 0) {
                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicKey.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .labelSmall)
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
                        .font(DeviceType.isIPad ? .bodyMedium : .labelSmall)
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
                        .font(DeviceType.isIPad ? .bodyMedium : .labelSmall)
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
            .frame(height: 100)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .onAppear {
            loadCurrentValues()
        }
    }

    private func loadCurrentValues() {
        editedKey = item.key ?? "C"
        editedTempo = item.tempo ?? 120
        editedTimeSignature = item.timeSignature ?? "4/4"
    }

    private func saveChanges() {
        item.key = editedKey
        item.tempo = editedTempo
        item.timeSignature = editedTimeSignature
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
    @State private var editingSection: SetlistItemSection?
    @State private var deletingSection: SetlistItemSection?
    @State private var draggingSection: SetlistItemSection?

    var sortedSections: [SetlistItemSection] {
        (item.sections ?? []).sorted { $0.order < $1.order }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 헤더: 제목 + 빠른 추가 버튼
            HStack(spacing: 20) {
                Text(LocalizedString.songStructure.localized)
                    .font(.headline)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(SectionType.allCases) { type in
                            Button {
                                if type == .custom {
                                    showingAddSection = true
                                } else {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                        addQuickSection(type: type)
                                    }
                                }
                            } label: {
                                Group {
                                    if type == .custom {
                                        Image(systemName: "pencil")
                                            .font(DeviceType.isIPad ? .title3 : .callout)
                                            .fontWeight(.semibold)
                                    } else {
                                        Text(type.rawValue)
                                            .font(DeviceType.isIPad ? .title3 : .callout)
                                            .fontWeight(.semibold)
                                    }
                                }
                                .foregroundStyle(Color.accentGold)
                                .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                                .padding(.vertical, DeviceType.isIPad ? 10 : 4)
                                .background(Color.accentGold.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(type.displayName) 섹션 추가")
                            .accessibilityHint("곡 구조에 \(type.displayName) 섹션을 추가합니다")
                        }
                    }
                }
            }

            if sortedSections.isEmpty {
                // 빈 상태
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
            } else if isEditing {
                // 편집 모드: FlowLayout + 순서 번호 + 짧은 화살표
                VStack(alignment: .leading, spacing: 8) {
                    // 편집 모드 안내
                    HStack(spacing: 6) {
                        Image(systemName: "hand.draw")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Drag to reorder")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)

                    // FlowLayout으로 섹션 + 화살표 배치
                    FlowLayout(spacing: 8) {
                        ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                            // 섹션 버튼 (큰 박스)
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    editingSection = section
                                }
                            } label: {
                                let sectionColor = (section.type ?? .verse).color
                                VStack(spacing: 4) {
                                    Text(section.displayLabel)
                                        .font(.body)
                                        .fontWeight(.bold)
                                        .foregroundStyle(sectionColor)
                                        .multilineTextAlignment(.center)
                                        .lineLimit(1)
                                }
                                .frame(width: 60, height: 50)
                                .background(sectionColor.opacity(0.15))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .opacity(draggingSection?.id == section.id ? 0.5 : 1.0)
                            }
                            .buttonStyle(.plain)
                            .overlay(alignment: .topTrailing) {
                                // 삭제 버튼
                                Button {
                                    deletingSection = section
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.white)
                                        .background(Circle().fill(.red))
                                }
                                .buttonStyle(.plain)
                                .offset(x: 4, y: -4)
                                .accessibilityLabel("\(section.displayLabel) 섹션 삭제")
                            }
                            .draggable(section.id.uuidString) {
                                let sectionColor = (section.type ?? .verse).color
                                Text(section.displayLabel)
                                    .font(.body)
                                    .fontWeight(.bold)
                                    .foregroundStyle(sectionColor)
                                    .frame(width: 60, height: 50)
                                    .background(sectionColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .onAppear {
                                        draggingSection = section
                                    }
                            }
                            .accessibilityLabel(section.displayLabel)
                            .accessibilityHint("드래그하여 순서를 변경할 수 있습니다")

                            // 화살표 (마지막이 아닐 때만) - 넓은 드롭 영역
                            if index < sortedSections.count - 1 {
                                // 드롭 영역을 넓게 만들기 위한 컨테이너
                                ZStack {
                                    // 배경 드롭 영역 (투명)
                                    Color.clear
                                        .frame(width: 36, height: 50)

                                    // 화살표 아이콘
                                    Image(systemName: "arrow.right")
                                        .font(.callout)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.secondary)
                                }
                                .dropDestination(for: String.self) { droppedItems, location in
                                    guard let droppedId = droppedItems.first,
                                          let droppedUUID = UUID(uuidString: droppedId),
                                          let fromSection = sortedSections.first(where: { $0.id == droppedUUID }),
                                          let fromIndex = sortedSections.firstIndex(where: { $0.id == droppedUUID }) else {
                                        draggingSection = nil
                                        return false
                                    }

                                    // 화살표 뒤(index + 1)로 삽입
                                    let toIndex = index + 1

                                    guard fromIndex != toIndex && fromIndex != toIndex - 1 else {
                                        draggingSection = nil
                                        return false
                                    }

                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        var sections = sortedSections
                                        sections.remove(at: fromIndex)

                                        // fromIndex가 toIndex보다 작으면 제거 후 인덱스 조정 필요
                                        let adjustedToIndex = fromIndex < toIndex ? toIndex - 1 : toIndex
                                        sections.insert(fromSection, at: adjustedToIndex)

                                        // 순서 재정렬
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
                    .padding(.vertical, 8)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                // 일반 모드: 섹션 플로우 (자동 줄바꿈)
                FlowLayout(spacing: Spacing.md) {
                    ForEach(Array(sortedSections.enumerated()), id: \.element.id) { index, section in
                        HStack(spacing: Spacing.sm) {
                            // 섹션 버튼 (박스 스타일, 색상 적용)
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    editingSection = section
                                }
                            } label: {
                                let sectionColor = (section.type ?? .verse).color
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
                            .accessibilityLabel(section.displayLabel)
                            .accessibilityHint("섹션을 편집하려면 누르세요")

                            // 화살표 (마지막이 아닐 때)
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
        }
        .sheet(isPresented: $showingAddSection) {
            AddSetlistItemSectionView(item: item)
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

        let section = SetlistItemSection(
            type: type,
            order: item.sections?.count ?? 0,
            customLabel: nil,
            customName: nil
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

    @State private var customLabel: String = ""
    @State private var customName: String = ""

    var body: some View {
        NavigationStack {
            Form {
                // Custom 타입일 때 이름 입력
                Section("커스텀 이름") {
                    TextField("예: Drop, Tag, Vamp...", text: $customName)
                        .autocapitalization(.none)
                }

                Section("번호 (선택사항)") {
                    TextField("예: 1, 2, 3...", text: $customLabel)
                        .keyboardType(.numberPad)
                }

                Section {
                    HStack {
                        Text("표시될 이름:")
                        Spacer()
                        Text(previewLabel)
                            .font(.headline)
                            .foregroundStyle(Color.accentGold)
                    }
                } header: {
                    Text("미리보기")
                }
            }
            .navigationTitle("섹션 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("추가") {
                        addSection()
                    }
                }
            }
        }
    }

    private var previewLabel: String {
        let baseName = !customName.isEmpty ? customName : "Custom"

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
            type: .custom,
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

// 콘티 아이템 악보 섹션
struct SetlistItemSheetMusicSection: View {
    let item: SetlistItem

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("악보")
                .font(.titleMedium)

            if item.sheetMusicImages.isEmpty {
                Text("악보가 없습니다")
                    .foregroundStyle(Color.textSecondary)
                    .font(.bodyMedium)
            } else {
                GeometryReader { geometry in
                    ScrollView {
                        VStack(spacing: Spacing.md) {
                            ForEach(Array(item.sheetMusicImages.enumerated()), id: \.offset) { index, imageData in
                                if let uiImage = UIImage(data: imageData) {
                                    // 이미지 비율 계산
                                    let imageAspectRatio = uiImage.size.width / uiImage.size.height
                                    let availableWidth = geometry.size.width

                                    // iPad에서 훨씬 더 크게 표시
                                    let targetHeight: CGFloat = DeviceType.isIPad ? 800 : 500
                                    let calculatedWidth = targetHeight * imageAspectRatio

                                    // 너비가 화면을 넘지 않도록 조정
                                    let finalWidth = min(calculatedWidth, availableWidth)
                                    let finalHeight = finalWidth / imageAspectRatio

                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: finalWidth, height: finalHeight)
                                        .frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                                        .shadow(radius: 2)
                                }
                            }
                        }
                    }
                }
                .frame(height: DeviceType.isIPad ? 850 : 550)
            }
        }
    }
}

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
            Form {
                Section("섹션 타입") {
                    Picker("타입", selection: $selectedType) {
                        ForEach(SectionType.allCases) { type in
                            Text("\(type.displayName) (\(type.rawValue))").tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                // Custom 타입일 때 이름 입력
                if selectedType == .custom {
                    Section("커스텀 이름") {
                        TextField("예: Drop, Tag, Vamp...", text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section("번호 (선택사항)") {
                    TextField("예: 1, 2, 3...", text: $customLabel)
                        .keyboardType(.numberPad)
                }

                Section {
                    HStack {
                        Text("표시될 이름:")
                        Spacer()
                        Text(previewLabel)
                            .font(.headline)
                            .foregroundStyle(Color.accentGold)
                    }
                } header: {
                    Text("미리보기")
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                            Text("섹션 삭제")
                        }
                    }
                }
            }
            .navigationTitle("섹션 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        saveLabel()
                    }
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
                selectedType = section.type ?? .verse // 옵셔널 처리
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
