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
                            Text("버튼: \(buttonText)")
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
                    Text("기본 섹션")
                    Spacer()
                    Text("빠른 추가 (\(currentQuickAddCount)/\(QuickAddManager.maxQuickAddButtons))")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
            } footer: {
                Text("V, C, B 등 기본 섹션의 버튼 텍스트를 설정할 수 있습니다")
            }

            // 커스텀 섹션
            Section {
                if customSections.isEmpty {
                    // 빈 상태
                    VStack(spacing: Spacing.sm) {
                        Text("커스텀 섹션이 없습니다")
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textSecondary)

                        Text("하단의 + 버튼으로 추가해보세요")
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
                Text("커스텀 섹션")
            } footer: {
                Text("나만의 섹션 타입을 추가하고 관리할 수 있습니다")
            }

            // 안내 섹션
            Section {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    HStack(spacing: Spacing.xs) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(Color.accentGold)
                        Text("빠른 추가 버튼")
                            .font(.bodyMedium)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.textPrimary)
                    }

                    Text("빠른 추가로 설정된 섹션은 곡 구조 편집 시 버튼으로 표시됩니다 (최대 7개)")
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
                        Text("기본 섹션 초기화")
                    }
                }
            } footer: {
                Text("기본 섹션의 커스터마이제이션을 모두 초기화합니다 (커스텀 섹션은 유지됨)")
            }
        }
        .navigationTitle("섹션 관리")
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
        .alert("최대 개수 초과", isPresented: $showingMaxAlert) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("빠른 추가 버튼은 최대 \(QuickAddManager.maxQuickAddButtons)개까지만 설정할 수 있습니다")
        }
        .alert("기본 섹션 초기화", isPresented: $showingResetAlert) {
            Button("취소", role: .cancel) {}
            Button("초기화", role: .destructive) {
                resetAllDefaults()
            }
        } message: {
            Text("모든 기본 섹션의 커스터마이제이션이 초기화됩니다. 계속하시겠습니까?")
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

    /// 기본 섹션의 빠른 추가 버튼 표시 순서 (1-6)
    private func getDisplayOrder(for type: SectionType) -> Int? {
        guard let sectionDefault = getSectionDefault(for: type), sectionDefault.isQuickAdd else {
            return nil
        }

        // 전체 빠른 추가 섹션 중에서 이 섹션의 실제 위치 찾기
        if let index = allQuickAddSections.firstIndex(where: {
            !$0.isCustom && $0.name == (sectionDefault.buttonText ?? type.rawValue)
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
