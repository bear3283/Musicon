//
//  DefaultSectionSettingsView.swift
//  Musicon
//
//  기본 섹션 관리 화면 (빠른 추가 버튼 관리 포함)
//

import SwiftUI
import SwiftData

struct DefaultSectionSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var sectionDefaults: [SectionDefault]

    @State private var editingBasicType: SectionType?
    @State private var showingResetAlert = false
    @State private var showingMaxAlert = false

    // 사용 가능한 기본 섹션 타입 (custom 제외)
    private let basicSections: [SectionType] = SectionType.allCases.filter { $0 != .custom }

    var body: some View {
        List {
            // 빠른 추가 버튼 섹션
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

                        // 빠른 추가 토글
                        Toggle("", isOn: Binding(
                            get: { isQuickAdd(for: type) },
                            set: { newValue in
                                toggleQuickAdd(for: type, isEnabled: newValue)
                            }
                        ))
                        .tint(Color.accentGold)

                        // 설정 버튼
                        Button {
                            editingBasicType = type
                        } label: {
                            Image(systemName: "gear")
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
                Text(String(format: LocalizedString.quickAddButtonHint.localized, QuickAddManager.maxQuickAddButtons))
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
        .navigationTitle(LocalizedString.sectionInfoHeader.localized)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingBasicType) { type in
            EditSectionTypeView(sectionType: type)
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

    private func isQuickAdd(for type: SectionType) -> Bool {
        if let sectionDefault = getSectionDefault(for: type) {
            return sectionDefault.isQuickAdd
        }
        return true // 기본값: 활성화
    }

    private func getSectionDefault(for type: SectionType) -> SectionDefault? {
        sectionDefaults.first { $0.sectionTypeRawValue == type.rawValue }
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

    private func resetAllDefaults() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            SectionDefaultsManager.resetAllDefaults(context: modelContext)
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: SectionDefault.self,
        configurations: config
    )

    return NavigationStack {
        DefaultSectionSettingsView()
            .modelContainer(container)
    }
}
