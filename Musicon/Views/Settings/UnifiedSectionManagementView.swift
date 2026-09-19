//
//  UnifiedSectionManagementView.swift
//  Musicon
//
//  통합 섹션 관리 화면 (기본 섹션 + 커스텀 섹션)
//

import SwiftUI
import SwiftData

struct UnifiedSectionManagementView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var sectionDefaults: [SectionDefault]
    @Query(sort: \CustomSectionType.order) private var customSections: [CustomSectionType]

    @State private var editingBasicType: SectionType?
    @State private var editingSection: CustomSectionType?
    @State private var showingAddSheet = false
    @State private var showingResetAlert = false
    @State private var showingMaxAlert = false

    // 사용 가능한 기본 섹션 타입 (custom 제외)
    private let basicSections: [SectionType] = SectionType.allCases.filter { $0 != .custom }

    var body: some View {
        List {
            // 기본 섹션
            Section {
                ForEach(basicSections, id: \.self) { type in
                    HStack(spacing: Spacing.md) {
                        // 색상 인디케이터
                        Circle()
                            .fill(type.color(context: modelContext))
                            .frame(width: 32, height: 32)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(type.displayName)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            let buttonText = SectionDefaultsManager.getButtonText(for: type, context: modelContext)
                            Text("\(LocalizedString.sectionButtonPreview.localized) \(buttonText)")
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                        }

                        Spacer()

                        // 빠른 추가 순서 버튼
                        Button {
                            toggleQuickAdd(for: type, isEnabled: !isQuickAdd(for: type))
                        } label: {
                            if let displayOrder = getDisplayOrder(for: type) {
                                Text("\(displayOrder)")
                                    .font(.bodyMedium)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.accentGold)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .strokeBorder(Color.textTertiary, lineWidth: 1.5)
                                    .frame(width: 32, height: 32)
                            }
                        }
                        .buttonStyle(.plain)

                        // 편집 버튼 (펜 아이콘)
                        Button {
                            editingBasicType = type
                        } label: {
                            Image(systemName: "pencil")
                                .font(.title3)
                                .foregroundStyle(Color.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } header: {
                HStack {
                    Text(LocalizedString.sectionInfoHeader.localized)
                    Spacer()
                    Text(String(format: LocalizedString.quickAddTitle.localized, currentQuickAddCount, QuickAddManager.maxQuickAddButtons))
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
            } footer: {
                Text(LocalizedString.settingsSectionManageDesc.localized)
            }

            // 커스텀 섹션
            Section {
                if customSections.isEmpty {
                    // 빈 상태
                    VStack(spacing: Spacing.sm) {
                        Text(LocalizedString.customSectionEmpty.localized)
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textSecondary)

                        Text(LocalizedString.customSectionEmptyHint.localized)
                            .font(.caption)
                            .foregroundStyle(Color.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Spacing.md)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(customSections) { section in
                        HStack(spacing: Spacing.md) {
                            Circle()
                                .fill(section.color)
                                .frame(width: 32, height: 32)

                            Text(section.name)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Spacer()

                            // 빠른 추가 순서 버튼
                            Button {
                                toggleQuickAdd(for: section, isEnabled: !section.isQuickAdd)
                            } label: {
                                if let displayOrder = getDisplayOrder(for: section) {
                                    Text("\(displayOrder)")
                                        .font(.bodyMedium)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(Color.white)
                                        .frame(width: 32, height: 32)
                                        .background(Color.accentGold)
                                        .clipShape(Circle())
                                } else {
                                    Circle()
                                        .strokeBorder(Color.textTertiary, lineWidth: 1.5)
                                        .frame(width: 32, height: 32)
                                }
                            }
                            .buttonStyle(.plain)

                            // 편집 버튼 (펜 아이콘)
                            Button {
                                editingSection = section
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.title3)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } header: {
                Text(LocalizedString.sectionCustom.localized)
            } footer: {
                Text(LocalizedString.customSectionEmptyHint.localized)
            }

            // 안내 섹션
            Section {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(Color.accentGold)
                        Text(LocalizedString.quickAddLabel.localized)
                            .font(.bodyMedium)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.textPrimary)
                    }

                    Text(String(format: LocalizedString.quickAddButtonHint.localized, QuickAddManager.maxQuickAddButtons))
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, Spacing.xs)
            }

            // 전체 초기화
            Section {
                Button(role: .destructive) {
                    showingResetAlert = true
                } label: {
                    HStack {
                        Image(systemName: "arrow.counterclockwise")
                        Text(LocalizedString.sectionResetDefault.localized)
                    }
                }
            } footer: {
                Text(LocalizedString.sectionResetDefaultFooter.localized)
            }
        }
        .navigationTitle(LocalizedString.settingsSectionManage.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .sheet(item: $editingBasicType) { type in
            EditSectionTypeView(sectionType: type)
        }
        .sheet(item: $editingSection) { section in
            EditCustomSectionTypeView(section: section)
        }
        .sheet(isPresented: $showingAddSheet) {
            AddCustomSectionTypeView()
        }
        .alert(LocalizedString.quickAddMaxExceeded.localized, isPresented: $showingMaxAlert) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(String(format: LocalizedString.quickAddMaxMessage.localized, QuickAddManager.maxQuickAddButtons))
        }
        .alert(LocalizedString.sectionResetDefaultConfirm.localized, isPresented: $showingResetAlert) {
            Button(LocalizedString.actionCancel.localized, role: .cancel) {}
            Button(LocalizedString.actionReset.localized, role: .destructive) {
                resetAllDefaults()
            }
        } message: {
            Text(LocalizedString.sectionResetDefaultMessage.localized)
        }
    }

    // MARK: - Private Methods

    private var currentQuickAddCount: Int {
        QuickAddManager.quickAddCount(context: modelContext)
    }

    /// 전체 빠른 추가 섹션 목록 (순서대로 정렬됨)
    private var allQuickAddSections: [(id: String, name: String, color: String, order: Int, isCustom: Bool)] {
        QuickAddManager.getQuickAddSections(context: modelContext)
    }

    private func isQuickAdd(for type: SectionType) -> Bool {
        if let sectionDefault = getSectionDefault(for: type) {
            return sectionDefault.isQuickAdd
        }
        return true // 기본값: 활성화
    }

    private func getSectionDefault(for type: SectionType) -> SectionDefault? {
        sectionDefaults.first { $0.sectionTypeRawValue == type.rawValue }
    }

    /// 기본 섹션의 빠른 추가 버튼 표시 순서
    ///
    /// ⚠️ SectionDefault 레코드 유무로 판단하면 안 된다 — 레코드가 없는 기본 타입도
    /// 버튼 바에는 활성으로 그려진다. isQuickAdd(for:)와 같은 기준을 쓸 것.
    private func getDisplayOrder(for type: SectionType) -> Int? {
        guard isQuickAdd(for: type) else { return nil }

        let buttonText = SectionDefaultsManager.getButtonText(for: type, context: modelContext)

        // 전체 빠른 추가 섹션 중에서 이 섹션의 실제 위치 찾기
        if let index = allQuickAddSections.firstIndex(where: {
            !$0.isCustom && $0.name == buttonText
        }) {
            return index + 1  // 1부터 시작
        }
        return nil
    }

    /// 커스텀 섹션의 빠른 추가 버튼 표시 순서 (1-6)
    private func getDisplayOrder(for section: CustomSectionType) -> Int? {
        guard section.isQuickAdd else {
            return nil
        }

        // 전체 빠른 추가 섹션 중에서 이 섹션의 실제 위치 찾기
        if let index = allQuickAddSections.firstIndex(where: {
            $0.isCustom && $0.id == section.id.uuidString
        }) {
            return index + 1  // 1부터 시작
        }
        return nil
    }

    private func toggleQuickAdd(for type: SectionType, isEnabled: Bool) {
        if isEnabled {
            // 활성화: 최대 개수 확인
            if currentQuickAddCount >= QuickAddManager.maxQuickAddButtons {
                showingMaxAlert = true
                return
            }
        }

        // SectionDefault 가져오거나 생성
        if let existing = getSectionDefault(for: type) {
            existing.isQuickAdd = isEnabled
            if isEnabled {
                existing.order = currentQuickAddCount
            }
        } else {
            let newDefault = SectionDefault(
                sectionTypeRawValue: type.rawValue,
                isQuickAdd: isEnabled,
                order: isEnabled ? currentQuickAddCount : 0
            )
            modelContext.insert(newDefault)
        }

        try? modelContext.save()
    }

    private func toggleQuickAdd(for section: CustomSectionType, isEnabled: Bool) {
        if isEnabled {
            // 활성화: 최대 개수 확인
            if currentQuickAddCount >= QuickAddManager.maxQuickAddButtons {
                showingMaxAlert = true
                return
            }
            section.order = currentQuickAddCount
        }

        section.isQuickAdd = isEnabled
        try? modelContext.save()
    }

    private func moveCustomSection(from: IndexSet, to: Int) {
        var sections = customSections
        sections.move(fromOffsets: from, toOffset: to)

        for (index, section) in sections.enumerated() {
            section.order = index
        }

        try? modelContext.save()
    }

    private func resetAllDefaults() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            SectionDefaultsManager.resetAllDefaults(context: modelContext)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: SectionDefault.self, CustomSectionType.self,
        configurations: config
    )

    return NavigationStack {
        UnifiedSectionManagementView()
            .modelContainer(container)
    }
}
