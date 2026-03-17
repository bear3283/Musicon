//
//  SectionTemplateListView.swift
//  Musicon
//
//  섹션 세트 목록 및 관리 화면
//

import SwiftUI
import SwiftData

struct SectionTemplateListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SectionTemplate.order) private var templates: [SectionTemplate]

    @State private var showingAddSheet = false
    @State private var editingTemplate: SectionTemplate?
    @State private var deletingTemplate: SectionTemplate?

    var body: some View {
        List {
            if templates.isEmpty {
                // 빈 상태
                VStack(spacing: Spacing.md) {
                    Image(systemName: "square.stack")
                        .font(.system(size: 60, weight: .light))
                        .foregroundStyle(Color.accentGold.opacity(0.6))

                    Text(LocalizedString.templateApplyEmpty.localized)
                        .font(.titleMedium)
                        .foregroundStyle(Color.textPrimary)

                    Text(LocalizedString.templateApplyEmptyHint.localized)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
                Section {
                    ForEach(templates) { template in
                        templateRow(template)
                    }
                    .onMove { from, to in
                        moveTemplate(from: from, to: to)
                    }
                    .onDelete { indexSet in
                        deleteTemplates(at: indexSet)
                    }
                } header: {
                    HStack {
                        Text(LocalizedString.settingsSectionTemplate.localized)
                        Spacer()
                        Text(String(format: LocalizedString.templateCountFormat.localized, templates.count))
                            .font(.caption)
                            .foregroundStyle(Color.textSecondary)
                    }
                } footer: {
                    Text(LocalizedString.templateDragHint.localized)
                }
            }
        }
        .navigationTitle(LocalizedString.settingsSectionTemplate.localized)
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
        .sheet(isPresented: $showingAddSheet) {
            AddEditSectionTemplateView(template: nil)
        }
        .sheet(item: $editingTemplate) { template in
            AddEditSectionTemplateView(template: template)
        }
    }

    // MARK: - Template Row

    private func templateRow(_ template: SectionTemplate) -> some View {
        Button {
            editingTemplate = template
        } label: {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack {
                    Image(systemName: "square.stack")
                        .foregroundStyle(Color.accentGold)
                        .font(.title3)

                    Text(template.name)
                        .font(.bodyLarge)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.textPrimary)

                    Spacer()

                    Text(String(format: LocalizedString.templateCountFormat.localized, template.itemCount))
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }

                Text(template.previewText)
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(2)
            }
            .padding(.vertical, Spacing.xs)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Private Methods

    private func moveTemplate(from: IndexSet, to: Int) {
        var templatesArray = templates
        templatesArray.move(fromOffsets: from, toOffset: to)

        for (index, template) in templatesArray.enumerated() {
            template.order = index
        }

        try? modelContext.save()
    }

    private func deleteTemplates(at indexSet: IndexSet) {
        for index in indexSet {
            let template = templates[index]
            modelContext.delete(template)
        }
        try? modelContext.save()
    }
}

#Preview {
    NavigationStack {
        SectionTemplateListView()
            .modelContainer(for: [SectionTemplate.self, TemplateSectionItem.self], inMemory: true)
    }
}
