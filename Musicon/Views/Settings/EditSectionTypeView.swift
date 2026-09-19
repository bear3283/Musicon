//
//  EditSectionTypeView.swift
//  Musicon
//
//  기본 섹션 타입 커스터마이제이션 화면
//

import SwiftUI
import SwiftData

struct EditSectionTypeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let sectionType: SectionType

    @State private var buttonText: String = ""
    @State private var sectionText: String = ""
    @State private var customColor: Color
    @State private var showingColorPicker = false

    init(sectionType: SectionType) {
        self.sectionType = sectionType
        self._customColor = State(initialValue: sectionType.color)
    }

    var body: some View {
        NavigationStack {
            List {
                // 섹션 정보 + 미리보기
                Section {
                    HStack(spacing: Spacing.md) {
                        // 왼쪽: 섹션 정보
                        HStack(spacing: Spacing.md) {
                            Button {
                                showingColorPicker = true
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(customColor)
                                        .frame(width: 40, height: 40)

                                    // 색상 변경 아이콘 오버레이
                                    Circle()
                                        .fill(Color.black.opacity(0.3))
                                        .frame(width: 40, height: 40)
                                        .overlay {
                                            Image(systemName: "paintbrush.fill")
                                                .font(.caption)
                                                .foregroundStyle(.white)
                                        }
                                        .opacity(0.8)
                                }
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(sectionType.displayName)
                                    .font(.title3)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.textPrimary)

                                Text(String(format: LocalizedString.sectionOriginalValue.localized, sectionType.rawValue))
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }

                        Spacer()

                        // 오른쪽: 미리보기
                        VStack(alignment: .trailing, spacing: 6) {
                            // 버튼 미리보기
                            HStack(spacing: 4) {
                                Text(LocalizedString.sectionButtonPreview.localized)
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)

                                Text(previewButtonText)
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(customColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(customColor.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }

                            // 생성될 섹션 미리보기
                            HStack(spacing: 4) {
                                Text(LocalizedString.sectionCreatedPreview.localized)
                                    .font(.caption2)
                                    .foregroundStyle(Color.textTertiary)

                                Text(previewSectionText)
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundStyle(customColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(customColor.opacity(0.15))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }
                        }
                    }
                    .padding(.vertical, Spacing.sm)
                } header: {
                    Text(LocalizedString.sectionInfoHeader.localized)
                } footer: {
                    Text(LocalizedString.sectionColorTapHint.localized)
                }

                // 버튼 텍스트 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.sectionButtonDisplayDescription.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $buttonText)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        if buttonText.isEmpty {
                            Text(String(format: LocalizedString.sectionUseDefaultIfEmpty.localized, sectionType.rawValue))
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text(LocalizedString.sectionButtonDisplayText.localized)
                }

                // 생성될 섹션 텍스트 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text(LocalizedString.sectionCreatedTextDescription.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField(LocalizedString.sectionCustomNamePlaceholder.localized, text: $sectionText)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        if sectionText.isEmpty {
                            Text(LocalizedString.sectionUseSameAsButton.localized)
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text(LocalizedString.sectionCreatedText.localized)
                }

                // 초기화
                Section {
                    Button(role: .destructive) {
                        resetCustomization()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text(LocalizedString.actionReset.localized)
                        }
                    }
                }
            }
            .navigationTitle(LocalizedString.sectionEdit.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        saveCustomization()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
            .onAppear {
                loadCustomization()
            }
            .sheet(isPresented: $showingColorPicker) {
                ColorPickerSheet(selectedColor: $customColor)
            }
        }
    }

    // MARK: - Computed Properties

    private var previewButtonText: String {
        if !buttonText.isEmpty {
            return buttonText
        }
        return sectionType.rawValue
    }

    private var previewSectionText: String {
        if !sectionText.isEmpty {
            return sectionText
        }
        return previewButtonText
    }

    // MARK: - Private Methods

    private func loadCustomization() {
        buttonText = SectionDefaultsManager.getButtonText(for: sectionType, context: modelContext)
        if buttonText == sectionType.rawValue {
            buttonText = ""
        }
        sectionText = SectionDefaultsManager.getSectionText(for: sectionType, context: modelContext) ?? ""

        // 커스텀 색상 로드
        if let colorHex = SectionDefaultsManager.getColorHex(for: sectionType, context: modelContext) {
            customColor = Color(hex: colorHex)
        }
    }

    private func saveCustomization() {
        SectionDefaultsManager.setButtonText(for: sectionType, text: buttonText.isEmpty ? nil : buttonText, context: modelContext)
        SectionDefaultsManager.setSectionText(for: sectionType, text: sectionText.isEmpty ? nil : sectionText, context: modelContext)

        // 커스텀 색상 저장 (기본 색상과 다른 경우만)
        let defaultColorHex = sectionType.color.hexString
        let customColorHex = customColor.hexString
        if customColorHex != defaultColorHex {
            SectionDefaultsManager.setColorHex(for: sectionType, colorHex: customColorHex, context: modelContext)
        } else {
            SectionDefaultsManager.setColorHex(for: sectionType, colorHex: nil, context: modelContext)
        }
    }

    private func resetCustomization() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            buttonText = ""
            sectionText = ""
            customColor = sectionType.color
            SectionDefaultsManager.resetCustomization(for: sectionType, context: modelContext)
        }
    }
}

// MARK: - Color Picker Sheet

struct ColorPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedColor: Color

    /// 색상 팔레트 — 한 줄이 한 계열, 왼쪽에서 오른쪽으로 점점 진해진다.
    ///
    /// ⚠️ 설계 제약 두 가지:
    /// 1. 섹션 색은 칩의 **글자색**으로 쓰이고 배경은 같은 색의 15% 틴트다
    ///    (SongStructureSection 등). 파스텔/연한 톤은 글자가 안 읽히므로 의도적으로 제외.
    /// 2. `.red` 같은 SwiftUI 시맨틱 색은 라이트/다크에서 실제 RGB가 달라져,
    ///    hexString으로 저장·비교하는 이 화면에서 선택 표시가 어긋난다. 전부 고정 hex 사용.
    private let colorPalette: [Color] = [
        // 빨강
        "#EF9A9A", "#E57373", "#EF5350", "#F44336", "#D32F2F", "#B71C1C",
        // 주황
        "#FF9800", "#FB8C00", "#F57C00", "#EF6C00", "#E65100", "#BF360C",
        // 골드 / 황토 — 밝은 노랑은 글자로 읽히지 않아 제외했다.
        // 맨 앞 #E6B333은 앱 기본 코러스 색(대비 1.93으로 가장 낮지만, 기본값 복원용으로 남김).
        "#E6B333", "#D4A017", "#C08A00", "#A9791B", "#8B6914", "#6B4F0F",
        // 초록
        "#81C784", "#66BB6A", "#4CAF50", "#43A047", "#388E3C", "#1B5E20",
        // 청록
        "#4DB6AC", "#26A69A", "#009688", "#00897B", "#00796B", "#004D40",
        // 하늘 / 파랑
        "#64B5F6", "#42A5F5", "#2196F3", "#1E88E5", "#1976D2", "#0D47A1",
        // 남색
        "#7986CB", "#5C6BC0", "#3F51B5", "#3949AB", "#303F9F", "#1A237E",
        // 보라
        "#BA68C8", "#AB47BC", "#9C27B0", "#8E24AA", "#7B1FA2", "#4A148C",
        // 분홍
        "#F06292", "#EC407A", "#E91E63", "#D81B60", "#C2185B", "#880E4F",
        // 갈색
        "#A1887F", "#8D6E63", "#795548", "#6D4C41", "#5D4037", "#3E2723",
        // 무채색
        "#9E9E9E", "#8A8A8A", "#757575", "#616161", "#424242", "#212121",
    ].map { Color(hex: $0) }

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                // 현재 선택된 색상 미리보기
                VStack(spacing: Spacing.md) {
                    Circle()
                        .fill(selectedColor)
                        .frame(width: 100, height: 100)
                        .shadow(color: selectedColor.opacity(0.3), radius: 10)

                    Text(LocalizedString.folderColor.localized)
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(.top, Spacing.lg)

                // 색상 팔레트
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.md), count: 6), spacing: Spacing.md) {
                        ForEach(colorPalette.indices, id: \.self) { index in
                            let color = colorPalette[index]
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedColor = color
                                }
                            } label: {
                                Circle()
                                    .fill(color)
                                    .frame(width: 44, height: 44)
                                    .overlay {
                                        if color.hexString == selectedColor.hexString {
                                            Circle()
                                                .strokeBorder(Color.accentGold, lineWidth: 3)
                                            Image(systemName: "checkmark")
                                                .foregroundStyle(.white)
                                                .fontWeight(.bold)
                                        }
                                    }
                                    .shadow(color: color.opacity(0.3), radius: 4)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, Spacing.lg)
                }

                // 커스텀 색상 피커
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(LocalizedString.sectionColorHeader.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    ColorPicker(LocalizedString.tagColor.localized, selection: $selectedColor, supportsOpacity: false)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.lg)
            }
            .navigationTitle(LocalizedString.tagColor.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.actionDone.localized) {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    EditSectionTypeView(sectionType: .verse)
        .modelContainer(for: SectionDefault.self, inMemory: true)
}
