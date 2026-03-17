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

                    Text(LocalizedString.customSectionEmpty.localized)
                        .font(.titleMedium)
                        .foregroundStyle(Color.textPrimary)

                    Text(LocalizedString.customSectionEmptyHint.localized)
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
                        Text(LocalizedString.sectionCustom.localized)
                        Spacer()
                        Text(String(format: LocalizedString.quickAddTitle.localized, currentQuickAddCount, QuickAddManager.maxQuickAddButtons))
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                } footer: {
                    Text(String(format: LocalizedString.quickAddButtonHint.localized, QuickAddManager.maxQuickAddButtons))
                }
            }
        }
        .navigationTitle(LocalizedString.sectionCustom.localized)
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
        .alert(LocalizedString.quickAddMaxExceeded.localized, isPresented: $showingMaxAlert) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(String(format: LocalizedString.quickAddMaxMessage.localized, QuickAddManager.maxQuickAddButtons))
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
