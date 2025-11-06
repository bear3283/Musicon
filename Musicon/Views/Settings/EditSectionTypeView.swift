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

                                Text("원본: \(sectionType.rawValue)")
                                    .font(.labelMedium)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        }

                        Spacer()

                        // 오른쪽: 미리보기
                        VStack(alignment: .trailing, spacing: 6) {
                            // 버튼 미리보기
                            HStack(spacing: 4) {
                                Text("버튼:")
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
                                Text("생성:")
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
                    Text("섹션 정보")
                } footer: {
                    Text("색상 원을 탭하여 색상을 변경할 수 있습니다")
                }

                // 버튼 텍스트 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("빠른 추가 버튼에 표시될 텍스트")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField("예: V, Verse, Inter...", text: $buttonText)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        if buttonText.isEmpty {
                            Text("비워두면 기본값(\(sectionType.rawValue)) 사용")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("버튼 표시 텍스트")
                }

                // 생성될 섹션 텍스트 설정
                Section {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("버튼을 눌렀을 때 실제로 생성될 섹션 텍스트")
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)

                        TextField("예: V8, Inter, Verse1...", text: $sectionText)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)

                        if sectionText.isEmpty {
                            Text("비워두면 버튼 텍스트와 동일하게 생성됨")
                                .font(.caption)
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("생성될 섹션")
                }

                // 초기화
                Section {
                    Button(role: .destructive) {
                        resetCustomization()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.counterclockwise")
                            Text("기본값으로 초기화")
                        }
                    }
                }
            }
            .navigationTitle("섹션 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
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
        if let colorHex = SectionDefaultsManager.getColorHex(for: sectionType, context: modelContext),
           let color = Color(hex: colorHex) {
            customColor = color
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

    // 미리 정의된 색상 팔레트 - 빨주노초파남보 순서
    private let colorPalette: [Color] = [
        // 빨강 계열
        .red,
        Color(hex: "#FF6B6B") ?? .red,     // Chorus (밝은 빨강)
        Color(hex: "#FF1744") ?? .red,     // 진한 빨강

        // 주황 계열
        .orange,
        Color(hex: "#FFA07A") ?? .orange,  // Intro (연한 주황)
        Color(hex: "#FF6F00") ?? .orange,  // 진한 주황

        // 노랑 계열
        .yellow,
        Color(hex: "#FFD700") ?? .yellow,  // Verse (골드)
        Color(hex: "#FFF59D") ?? .yellow,  // 연한 노랑

        // 초록 계열
        .green,
        Color(hex: "#95E1D3") ?? .green,   // Pre-Chorus (민트 그린)
        Color(hex: "#00C853") ?? .green,   // 진한 초록

        // 파랑 계열
        .cyan,
        Color(hex: "#87CEEB") ?? .blue,    // Interlude (하늘색)
        .blue,

        // 남색 계열
        .indigo,
        Color(hex: "#3949AB") ?? .indigo,  // 진한 남색
        Color(hex: "#1A237E") ?? .indigo,  // 매우 진한 남색

        // 보라 계열
        .purple,
        Color(hex: "#DDA0DD") ?? .purple,  // Outro (연한 보라)
        Color(hex: "#9C27B0") ?? .purple,  // 진한 보라

        // 기타
        .pink,
        Color(hex: "#4ECDC4") ?? .teal,    // Bridge (청록)
        .mint,
        .brown,
        .gray
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.lg) {
                // 현재 선택된 색상 미리보기
                VStack(spacing: Spacing.md) {
                    Circle()
                        .fill(selectedColor)
                        .frame(width: 100, height: 100)
                        .shadow(color: selectedColor.opacity(0.3), radius: 10)

                    Text("선택된 색상")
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
                    Text("커스텀 색상")
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)

                    ColorPicker("색상 선택", selection: $selectedColor, supportsOpacity: false)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.lg)
            }
            .navigationTitle("색상 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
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
