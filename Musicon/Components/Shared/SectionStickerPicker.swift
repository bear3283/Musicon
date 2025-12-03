//
//  SectionStickerPicker.swift
//  Musicon
//
//  Created by Claude on 11/10/25.
//
//  섹션 스티커 선택 UI

import SwiftUI
import SwiftData

/// 섹션 스티커 선택 시트
struct SectionStickerPicker: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query private var customSections: [CustomSectionType]

    let sections: [SetlistItemSection]
    let onStickerSelected: (String, String) -> Void // label, colorHex

    var sortedSections: [SetlistItemSection] {
        sections.sorted { $0.order < $1.order }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // 안내
                    VStack(alignment: .leading, spacing: 8) {
                        Text("태그 배치")
                            .font(.headline)

                        Text("악보에 배치할 섹션 태그를 선택하세요")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)

                    // 곡 구조 섹션들
                    if !sortedSections.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("곡 구조")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)

                            FlowLayout(spacing: 12) {
                                ForEach(sortedSections, id: \.id) { section in
                                    Button {
                                        let sectionColor = getSectionColor(for: section)
                                        let colorHex = sectionColor.toHex() ?? "D9A521"
                                        onStickerSelected(section.displayLabel, colorHex)
                                        // dismiss는 부모 뷰에서 처리
                                    } label: {
                                        Text(section.displayLabel)
                                            .font(.body)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 10)
                                            .background(getSectionColor(for: section))
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }

                    // 기본 섹션 타입들
                    VStack(alignment: .leading, spacing: 12) {
                        Text("기본 섹션")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)

                        FlowLayout(spacing: 12) {
                            ForEach(SectionType.allCases.filter { $0 != .custom }, id: \.self) { type in
                                Button {
                                    let sectionColor = type.color(context: modelContext)
                                    let colorHex = sectionColor.toHex() ?? "D9A521"
                                    onStickerSelected(type.displayName, colorHex)
                                    // dismiss는 부모 뷰에서 처리
                                } label: {
                                    Text(type.displayName)
                                        .font(.body)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(type.color(context: modelContext))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }

                    // 커스텀 섹션들
                    if !customSections.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("커스텀 섹션")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)

                            FlowLayout(spacing: 12) {
                                ForEach(customSections, id: \.id) { customSection in
                                    Button {
                                        onStickerSelected(customSection.name, customSection.colorHex)
                                        // dismiss는 부모 뷰에서 처리
                                    } label: {
                                        Text(customSection.name)
                                            .font(.body)
                                            .fontWeight(.semibold)
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 10)
                                            .background(customSection.color)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("섹션 태그")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func getSectionColor(for section: SetlistItemSection) -> Color {
        if section.type == .custom, let customName = section.customName,
           let customSection = customSections.first(where: { $0.name == customName }) {
            return Color(hex: customSection.colorHex) ?? .accentGold
        }
        return (section.type ?? .verse).color(context: modelContext)
    }
}

// Color extension for hex conversion
extension Color {
    func toHex() -> String? {
        guard let components = UIColor(self).cgColor.components else { return nil }
        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])
        return String(format: "%02lX%02lX%02lX",
                     lroundf(r * 255),
                     lroundf(g * 255),
                     lroundf(b * 255))
    }
}
