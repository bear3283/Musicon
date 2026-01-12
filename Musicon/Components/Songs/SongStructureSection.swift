//
//  SongStructureSection.swift
//  Musicon
//
//  Created by bear on 10/12/25.
//

import SwiftUI
import SwiftData

struct SongStructureSection: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song
    @Binding var isEditing: Bool

    @Query private var sectionDefaults: [SectionDefault]
    @Query private var customSections: [CustomSectionType]
    @Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]

    @State private var showingAddSection = false
    @State private var showingTemplateSheet = false
    @State private var editingSection: SongSection?
    @State private var deletingSection: SongSection?
    @State private var draggingSection: SongSection?
    @State private var showingClearAllAlert = false

    var sortedSections: [SongSection] {
        (song.sections ?? []).sorted { $0.order < $1.order }
    }

    // 빠른 추가로 활성화된 기본 섹션 타입만 필터링
    var quickAddSectionTypes: [SectionType] {
        SectionType.allCases.filter { type in
            if type == .custom {
                // custom은 제외 (커스텀 섹션은 별도로 표시)
                return false
            }

            // 해당 타입에 대한 SectionDefault 확인
            if let sectionDefault = sectionDefaults.first(where: { $0.sectionTypeRawValue == type.rawValue }) {
                return sectionDefault.isQuickAdd
            }

            // 설정이 없으면 기본값으로 표시 (true)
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
                Text("구조")
                    .font(.headline)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // 세트 적용 버튼 (가장 왼쪽)
                        if !templates.isEmpty {
                            Button {
                                showingTemplateSheet = true
                            } label: {
                                Image(systemName: "square.stack")
                                    .font(.callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.accentGold)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.accentGold.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("세트 적용")
                            .accessibilityHint("저장된 섹션 세트를 적용합니다")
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
                                    .font(.callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(typeColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(typeColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(type.displayName) 섹션 추가")
                            .accessibilityHint("곡 구조에 \(type.displayName) 섹션을 추가합니다")
                        }

                        // 커스텀 섹션 버튼
                        ForEach(quickAddCustomSections) { customSection in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                    addQuickCustomSection(customSection: customSection)
                                }
                            } label: {
                                Text(customSection.buttonText ?? customSection.name)
                                    .font(DeviceType.isIPad ? .body : .callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(customSection.color)
                                    .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                                    .padding(.vertical, DeviceType.isIPad ? 8 : 4)
                                    .background(customSection.color.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(customSection.name) 섹션 추가")
                            .accessibilityHint("곡 구조에 \(customSection.name) 섹션을 추가합니다")
                        }

                        // 자율 섹션 추가 버튼 (가장 오른쪽)
                        Button {
                            showingAddSection = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(DeviceType.isIPad ? .body : .callout)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.accentGold)
                                .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                                .padding(.vertical, DeviceType.isIPad ? 8 : 4)
                                .background(Color.accentGold.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("자율 섹션 추가")
                        .accessibilityHint("새로운 섹션을 자유롭게 추가합니다")
                    }
                }
            }

            if sortedSections.isEmpty {
                // 빈 상태
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)

                    Text("곡 구조가 없습니다")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("섹션을 추가하여 곡의 구조를 만들어보세요")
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
                                    // 섹션 버튼 - 드래그만 가능
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            editingSection = section
                                        }
                                    } label: {
                                        let sectionColor = section.color(context: modelContext)
                                        VStack(spacing: 4) {
                                            Text(section.displayLabel(context: modelContext))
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
                                        .accessibilityLabel("\(section.displayLabel(context: modelContext)) 섹션 삭제")
                                    }
                                    .draggable(section.id.uuidString) {
                                        let sectionColor = section.color(context: modelContext)
                                        Text(section.displayLabel(context: modelContext))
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
                                    .accessibilityLabel(section.displayLabel(context: modelContext))
                                    .accessibilityHint("드래그하여 화살표 영역에 드롭하세요")

                                    // 드롭 영역 (마지막이 아닐 때만) - 섹션 높이와 동일
                                    if index < sortedSections.count - 1 {
                                        // 화살표만 표시 (점선 제거)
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

                                                song.updatedAt = Date()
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
                                let sectionColor = section.color(context: modelContext)
                                Text(section.displayLabel(context: modelContext))
                                    .font(.callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(sectionColor)
                                    .padding(.horizontal, Spacing.md)
                                    .padding(.vertical, Spacing.sm)
                                    .background(sectionColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(section.displayLabel(context: modelContext))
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
            AddSectionView(song: song, initialType: .custom)
        }
        .sheet(item: $editingSection) { section in
            EditSectionLabelView(section: section)
        }
        .sheet(isPresented: $showingTemplateSheet) {
            ApplyTemplateSheet(song: song)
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
        if let sections = song.sections {
            for section in sections {
                modelContext.delete(section)
            }
            song.sections = []
        }

        song.updatedAt = Date()
        try? modelContext.save()
    }

    private func deleteSection(_ section: SongSection) {
        if let index = song.sections?.firstIndex(where: { $0.id == section.id }) {
            song.sections?.remove(at: index)
            modelContext.delete(section)

            // 순서 재정렬
            for (index, section) in sortedSections.enumerated() {
                section.order = index
            }

            song.updatedAt = Date()
            try? modelContext.save()
        }
    }

    private func addQuickSection(type: SectionType) {
        // 옵셔널 배열 초기화
        if song.sections == nil {
            song.sections = []
        }

        // 생성될 섹션 텍스트 가져오기
        let sectionText = SectionDefaultsManager.getActualSectionText(for: type, context: modelContext)

        let section = SongSection(
            type: type,
            order: song.sections?.count ?? 0,
            customLabel: nil,
            customName: sectionText
        )
        section.song = song
        song.sections?.append(section)

        modelContext.insert(section)
        song.updatedAt = Date()

        try? modelContext.save()
    }

    private func addQuickCustomSection(customSection: CustomSectionType) {
        // 옵셔널 배열 초기화
        if song.sections == nil {
            song.sections = []
        }

        let section = SongSection(
            type: .custom,
            order: song.sections?.count ?? 0,
            customLabel: nil,
            customName: customSection.name
        )
        section.song = song
        song.sections?.append(section)

        modelContext.insert(section)
        song.updatedAt = Date()

        try? modelContext.save()
    }
}

struct EditSectionLabelView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let section: SongSection
    @State private var selectedType: SectionType = .verse
    @State private var customLabel: String = ""
    @State private var customName: String = ""
    @State private var showingDeleteAlert = false

    var body: some View {
        NavigationStack {
            if DeviceType.isIPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .onAppear {
            selectedType = section.type ?? .verse
            customLabel = section.customLabel ?? ""
            customName = section.customName ?? ""
        }
    }

    // MARK: - iPhone Layout (옵션 2: 인터랙티브 프리뷰)
    private var iPhoneLayout: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 큰 프리뷰
                VStack(spacing: 12) {
                    Text("미리보기")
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
                        Text("섹션 타입")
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
                            Text("커스텀 이름")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            TextField("예: Drop, Tag, Vamp...", text: $customName)
                                .textFieldStyle(.roundedBorder)
                                .autocapitalization(.none)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("번호 (선택사항)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField("예: 1, 2, A, B, x2...", text: $customLabel)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                    }

                    // 삭제 버튼
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label("섹션 삭제", systemImage: "trash")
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
    }

    // MARK: - iPad Layout (옵션 4: 스플릿 뷰)
    private var iPadLayout: some View {
        HStack(spacing: 0) {
            // 왼쪽: 편집 폼
            Form {
                Section("섹션 타입") {
                    Picker("타입", selection: $selectedType) {
                        ForEach(SectionType.allCases) { type in
                            Label {
                                Text(type.displayName)
                            } icon: {
                                Image(systemName: type.icon)
                                    .foregroundStyle(type.color(context: modelContext))
                            }
                            .tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if selectedType == .custom {
                    Section("커스텀 이름") {
                        TextField("이름", text: $customName)
                            .autocapitalization(.none)
                    }
                }

                Section {
                    TextField("예: 1, 2, A, B, x2", text: $customLabel)
                        .autocapitalization(.none)
                } header: {
                    Text("번호 (선택사항)")
                } footer: {
                    Text("숫자나 문자를 입력할 수 있습니다")
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label("섹션 삭제", systemImage: "trash")
                    }
                }
            }
            .frame(maxWidth: .infinity)

            Divider()

            // 오른쪽: 실시간 미리보기
            VStack {
                Text("미리보기")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                VStack(spacing: 16) {
                    let previewColor = selectedType.color(context: modelContext)

                    Image(systemName: selectedType.icon)
                        .font(.system(size: 60))
                        .foregroundStyle(previewColor)

                    Text(previewLabel)
                        .font(.system(size: 48, weight: .bold))
                        .foregroundStyle(previewColor)
                }
                .padding(32)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(selectedType.color(context: modelContext).opacity(0.15))
                )

                Spacer()
            }
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6).opacity(0.3))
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
    }

    // MARK: - Helper Methods
    private var previewLabel: String {
        // 커스텀 이름 또는 설정에서 지정한 기본값 사용
        let baseName: String
        if selectedType == .custom && !customName.isEmpty {
            baseName = customName
        } else {
            // 설정에서 지정한 기본값 사용 (없으면 rawValue)
            baseName = SectionDefaultsManager.getButtonText(for: selectedType, context: modelContext)
        }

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
        section.song?.updatedAt = Date()

        try? modelContext.save()
        dismiss()
    }

    private func deleteSection() {
        guard let song = section.song else {
            dismiss()
            return
        }

        if let index = song.sections?.firstIndex(where: { $0.id == section.id }) {
            song.sections?.remove(at: index)
            modelContext.delete(section)

            // 순서 재정렬
            let sortedSections = (song.sections ?? []).sorted { $0.order < $1.order }
            for (index, section) in sortedSections.enumerated() {
                section.order = index
            }

            song.updatedAt = Date()
            try? modelContext.save()
        }

        dismiss()
    }
}

#Preview {
    SongStructureSection(song: Song(title: "Test"), isEditing: .constant(false))
        .padding()
        .modelContainer(for: Song.self, inMemory: true)
}
