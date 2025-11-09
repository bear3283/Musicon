//
//  CustomSectionTypesView.swift
//  Musicon
//
//  커스텀 섹션 타입 목록 및 관리
//

import SwiftUI
import SwiftData

struct CustomSectionTypesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomSectionType.order) private var customSections: [CustomSectionType]

    @State private var showingAddSheet = false
    @State private var editingSection: CustomSectionType?
    @State private var showingMaxAlert = false

    var body: some View {
        List {
            if customSections.isEmpty {
                // 빈 상태
                VStack(spacing: Spacing.md) {
                    Image(systemName: "star.circle")
                        .font(.system(size: 60, weight: .light))
                        .foregroundStyle(Color.accentGold.opacity(0.6))

                    Text("커스텀 섹션이 없습니다")
                        .font(.titleMedium)
                        .foregroundStyle(Color.textPrimary)

                    Text("나만의 섹션 타입을 추가해보세요")
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
                Section {
                    ForEach(customSections) { section in
                        HStack(spacing: Spacing.md) {
                            Circle()
                                .fill(section.color)
                                .frame(width: 32, height: 32)

                            Text(section.name)
                                .font(.bodyLarge)
                                .foregroundStyle(Color.textPrimary)

                            Spacer()

                            // 빠른 추가 토글
                            Toggle("", isOn: Binding(
                                get: { section.isQuickAdd },
                                set: { newValue in
                                    toggleQuickAdd(for: section, isEnabled: newValue)
                                }
                            ))
                            .tint(Color.accentGold)

                            // 설정 버튼
                            Button {
                                editingSection = section
                            } label: {
                                Image(systemName: "gear")
                                    .font(.title3)
                                    .foregroundStyle(Color.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onMove { from, to in
                        moveSection(from: from, to: to)
                    }
                } header: {
                    HStack {
                        Text("커스텀 섹션")
                        Spacer()
                        Text("빠른 추가 (\(currentQuickAddCount)/\(QuickAddManager.maxQuickAddButtons))")
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                } footer: {
                    Text("빠른 추가로 설정된 섹션은 곡 구조 편집 시 버튼으로 표시됩니다")
                }
            }
        }
        .navigationTitle("커스텀 섹션")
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

            if !customSections.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                        .foregroundStyle(Color.accentGold)
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddCustomSectionTypeView()
        }
        .sheet(item: $editingSection) { section in
            EditCustomSectionTypeView(section: section)
        }
        .alert("최대 개수 초과", isPresented: $showingMaxAlert) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("빠른 추가 버튼은 최대 \(QuickAddManager.maxQuickAddButtons)개까지만 설정할 수 있습니다")
        }
    }

    // MARK: - Private Methods

    private var currentQuickAddCount: Int {
        QuickAddManager.quickAddCount(context: modelContext)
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

    private func moveSection(from: IndexSet, to: Int) {
        var sections = customSections
        sections.move(fromOffsets: from, toOffset: to)

        for (index, section) in sections.enumerated() {
            section.order = index
        }

        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        CustomSectionTypesView()
            .modelContainer(for: CustomSectionType.self, inMemory: true)
    }
}
