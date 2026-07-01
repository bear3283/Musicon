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

    // 텍스트 필드가 있는 시트(섹션 편집·추가)는 부모(SongDetailView)에서 GeometryReader 바깥에 표시한다.
    // → 키보드가 올라올 때 GeometryReader 재계산으로 시트가 닫히는 문제 방지
    @Binding var showingAddSection: Bool
    @Binding var editingSection: SongSection?
    /// 읽기 전용(팀 곡 표시 등) — 추가/순서변경 버튼 숨김. 기본 false.
    var isReadOnly: Bool = false
    /// 팀 모드 — 읽기전용이어도 구조 편집 허용(팀 곡 편집권자). 반영은 상위 뷰에서 처리. 기본 false.
    var teamMode: Bool = false
    @State private var showingTemplateSheet = false
    @State private var deletingSection: SongSection?
    @State private var draggingSection: SongSection?
    @State private var showingClearAllAlert = false
    @State private var structureWidth: CGFloat = 0   // 편집 모드 박스 폭 동적 계산용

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
                Text(LocalizedString.structureTitle.localized)
                    .font(.headline)

                if !isReadOnly || teamMode {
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
                                    .foregroundStyle(Color.brandAccent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.brandAccent.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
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
                                    .font(.callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(typeColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(typeColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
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
                                    .font(DeviceType.isIPad ? .body : .callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(customSection.color)
                                    .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                                    .padding(.vertical, DeviceType.isIPad ? 8 : 4)
                                    .background(customSection.color.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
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
                                .font(DeviceType.isIPad ? .body : .callout)
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.brandAccent)
                                .padding(.horizontal, DeviceType.isIPad ? 16 : 8)
                                .padding(.vertical, DeviceType.isIPad ? 8 : 4)
                                .background(Color.brandAccent.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: DeviceType.isIPad ? 8 : 4))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(LocalizedString.structureAddFreeSection.localized)
                        .accessibilityHint(LocalizedString.structureAddFreeSectionHint.localized)
                    }
                }
                }  // if !isReadOnly — 추가 팔레트 숨김(읽기 전용)

                // 순서 변경 토글 버튼 (섹션이 2개 이상일 때만 표시, 읽기 전용 제외)
                if (!isReadOnly || teamMode) && sortedSections.count >= 2 {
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
                // 편집 모드: FlowLayout + 순서 번호 + 짧은 화살표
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
                                        .accessibilityLabel("\(section.displayLabel(context: modelContext)) \(LocalizedString.sectionDelete.localized)")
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
                                    .accessibilityHint(LocalizedString.structureDragHint.localized)

                                    // 드롭 영역 (마지막이 아닐 때만) - 섹션 높이와 동일
                                    if index < sortedSections.count - 1 {
                                        // 화살표만 표시 (점선 제거)
                                        ZStack {
                                            // 터치 영역 확보를 위한 배경
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(Color.clear)

                                            Image(systemName: "arrow.right")
                                                .font(.caption)
                                                .foregroundStyle(Color.brandAccent.opacity(0.6))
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
                    by: { $0.displayLabel(context: modelContext) },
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
                                let sectionColor = section.color(context: modelContext)
                                Text(run.displayText(baseLabel: section.displayLabel(context: modelContext)))
                                    .font(.callout)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(sectionColor)
                                    .padding(.horizontal, 13)
                                    .padding(.vertical, 7)
                                    .background(sectionColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(section.displayLabel(context: modelContext))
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

            // 모든 섹션 초기화 버튼 (편집 모드이고 섹션이 있을 때만 표시)
            if !sortedSections.isEmpty && isEditing {
                Button {
                    showingClearAllAlert = true
                } label: {
                    HStack {
                        Image(systemName: "trash.fill")
                            .font(.callout)
                        Text(LocalizedString.sectionClearAll.localized)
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
                .accessibilityLabel(LocalizedString.sectionClearAll.localized)
                .accessibilityHint(LocalizedString.sectionClearAllHint.localized)
            }
        }
        // 섹션 추가·편집 시트는 부모(SongDetailView)에서 GeometryReader 바깥에 표시 — 키보드로 인한 시트 닫힘 방지
        .sheet(isPresented: $showingTemplateSheet) {
            ApplyTemplateSheet(song: song)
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
        .alert(LocalizedString.sectionClearAllTitle.localized, isPresented: $showingClearAllAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {
                showingClearAllAlert = false
            }
            Button(LocalizedString.sectionClearAllAction.localized, role: .destructive) {
                clearAllSections()
                showingClearAllAlert = false
            }
        } message: {
            Text(LocalizedString.sectionClearAllMessage.localized)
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

#Preview {
    SongStructureSection(
        song: Song(title: "Test"),
        isEditing: .constant(false),
        showingAddSection: .constant(false),
        editingSection: .constant(nil)
    )
        .padding()
        .modelContainer(for: Song.self, inMemory: true)
}
