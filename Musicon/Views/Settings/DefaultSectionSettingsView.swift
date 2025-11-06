//
//  DefaultSectionSettingsView.swift
//  Musicon
//
//  통합 섹션 관리 화면 (기본 섹션 + 커스텀 섹션)
//

import SwiftUI
import SwiftData

struct DefaultSectionSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CustomSectionType.order) private var customSections: [CustomSectionType]

    @State private var editingSection: CustomSectionType?
    @State private var editingBasicType: SectionType?
    @State private var showingResetAlert = false

    // 사용 가능한 기본 섹션 타입 (custom 제외)
    private let basicSections: [SectionType] = SectionType.allCases.filter { $0 != .custom }

    var body: some View {
        NavigationStack {
            List {
                // 전체 섹션 관리 (기본 + 커스텀 통합)
                Section {
                    // 기본 섹션들
                    ForEach(basicSections, id: \.self) { type in
                        Button {
                            editingBasicType = type
                        } label: {
                            HStack(spacing: Spacing.md) {
                                // 색상 인디케이터 (커스텀 색상 적용)
                                Circle()
                                    .fill(type.color(context: modelContext))
                                    .frame(width: 32, height: 32)

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(type.displayName)
                                        .font(.bodyLarge)
                                        .foregroundStyle(Color.textPrimary)

                                    // 커스터마이제이션 정보
                                    let buttonText = SectionDefaultsManager.getButtonText(for: type, context: modelContext)
                                    let sectionText = SectionDefaultsManager.getActualSectionText(for: type, context: modelContext)

                                    HStack(spacing: Spacing.xs) {
                                        Text("버튼:")
                                            .font(.caption)
                                            .foregroundStyle(Color.textTertiary)
                                        Text(buttonText)
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(type.color(context: modelContext))

                                        Text("→")
                                            .font(.caption)
                                            .foregroundStyle(Color.textTertiary)

                                        Text("생성: \(sectionText)")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(type.color(context: modelContext))
                                    }
                                }

                                Spacer()

                                Image(systemName: "chevron.right")
                                    .font(.labelSmall)
                                    .foregroundStyle(Color.textTertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    // 커스텀 섹션들
                    if !customSections.isEmpty {
                        ForEach(customSections) { section in
                            Button {
                                editingSection = section
                            } label: {
                                HStack(spacing: Spacing.md) {
                                    // 색상 인디케이터
                                    Circle()
                                        .fill(section.color)
                                        .frame(width: 32, height: 32)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(section.name)
                                            .font(.bodyLarge)
                                            .foregroundStyle(Color.textPrimary)

                                        Text("커스텀 섹션")
                                            .font(.caption)
                                            .foregroundStyle(Color.textTertiary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.labelSmall)
                                        .foregroundStyle(Color.textTertiary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete(perform: deleteCustomSection)
                        .onMove(perform: moveCustomSection)
                    }
                } header: {
                    Text("섹션 관리")
                } footer: {
                    Text("모든 섹션의 버튼 텍스트와 생성될 섹션을 설정할 수 있습니다")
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
                    Text("기본 섹션의 커스터마이제이션을 모두 초기화합니다")
                }
            }
            .navigationTitle("섹션 관리")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !customSections.isEmpty {
                        EditButton()
                            .foregroundStyle(Color.accentGold)
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .sheet(item: $editingSection) { section in
                EditCustomSectionTypeView(section: section)
            }
            .sheet(item: $editingBasicType) { type in
                EditSectionTypeView(sectionType: type)
            }
            .alert("기본 섹션 초기화", isPresented: $showingResetAlert) {
                Button("취소", role: .cancel) { }
                Button("초기화", role: .destructive) {
                    resetAllDefaults()
                }
            } message: {
                Text("모든 기본 섹션의 커스터마이제이션이 초기화됩니다. 계속하시겠습니까?")
            }
        }
    }

    // MARK: - Private Methods

    private func deleteCustomSection(at offsets: IndexSet) {
        for index in offsets {
            let section = customSections[index]
            modelContext.delete(section)
        }

        // 순서 재정렬
        for (index, section) in customSections.enumerated() {
            section.order = index
        }

        try? modelContext.save()
    }

    private func moveCustomSection(from source: IndexSet, to destination: Int) {
        var sections = customSections
        sections.move(fromOffsets: source, toOffset: destination)

        // 순서 업데이트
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
        for: CustomSectionType.self, SectionDefault.self,
        configurations: config
    )

    return DefaultSectionSettingsView()
        .modelContainer(container)
}
