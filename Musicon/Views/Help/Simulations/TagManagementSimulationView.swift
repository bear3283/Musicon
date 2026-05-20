//
//  TagManagementSimulationView.swift
//  Musicon
//
//  "태그로 곡을 어떻게 분류하나요?" 4 step 시뮬레이션.
//

import SwiftUI

struct TagManagementSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "설정 → 태그 관리",
                description: "설정 탭의 \"라이브러리 관리\" 섹션에서 \"태그 관리\" 메뉴로 이동합니다.",
                demo: { Step1Demo() }
            ),
            SimulationStep(
                title: "태그 만들기",
                description: "+ 버튼으로 새 태그를 만들고 이름과 색상을 지정합니다.",
                demo: { Step2Demo() }
            ),
            SimulationStep(
                title: "곡에 태그 적용",
                description: "곡 편집 모드에서 태그 추가 버튼을 탭하면 만든 태그를 적용할 수 있습니다.",
                demo: { Step3Demo() }
            ),
            SimulationStep(
                title: "필터로 빠르게 찾기",
                description: "곡 목록 좌상단 필터로 특정 태그의 곡만 골라볼 수 있어요.",
                demo: { Step4Demo() }
            )
        ])
    }
}

// MARK: - Step 1: 설정 메뉴 → 태그 관리

private struct Step1Demo: View {
    var body: some View {
        VStack(spacing: 6) {
            settingsRow("tag", "태그 관리", highlight: true)
            settingsRow("folder", "폴더 관리", highlight: false)
            settingsRow("music.note.list", "섹션 관리", highlight: false)
            settingsRow("chart.bar", "통계", highlight: false)
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
    }

    private func settingsRow(_ icon: String, _ title: String, highlight: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.brandAccent)
                .frame(width: 28, height: 28)
                .background(Color.brandAccent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            Text(title)
                .font(.cardCaption.weight(.semibold))
                .foregroundStyle(Color.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 9))
                .foregroundStyle(Color.textTertiary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .if(highlight) { $0.pulseHighlight() }
    }
}

// MARK: - Step 2: 태그 만들기 시트

private struct Step2Demo: View {
    @State private var nameText = ""
    private let target = "워십"
    @State private var selectedColor: String = "#7AB6D9"
    private let palette = ["#7AB6D9", "#FF6B6B", "#4ECDC4", "#FFD700", "#9B59B6"]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // name field
            HStack {
                Text(nameText.isEmpty ? "태그 이름" : nameText)
                    .font(.cardSubtitle)
                    .foregroundStyle(nameText.isEmpty ? Color.textTertiary : Color.textPrimary)
                Spacer()
                Rectangle().fill(Color.brandAccent).frame(width: 2, height: 14).opacity(0.6)
            }
            .padding(10)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .pulseHighlight()

            // color swatches
            HStack(spacing: 8) {
                ForEach(palette, id: \.self) { hex in
                    Circle()
                        .fill(Color(hex: hex))
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color.brandAccent, lineWidth: selectedColor == hex ? 2 : 0)
                                .scaleEffect(1.25)
                        )
                }
            }
            .padding(.top, 4)

            // preview chip
            HStack(spacing: 4) {
                Circle()
                    .fill(Color(hex: selectedColor))
                    .frame(width: 6, height: 6)
                Text(nameText.isEmpty ? "미리보기" : nameText)
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color(hex: selectedColor).opacity(0.12))
            .clipShape(Capsule())
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
        .onAppear {
            nameText = ""
            for (i, c) in target.enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.2) {
                    nameText.append(c)
                }
            }
        }
    }
}

// MARK: - Step 3: 곡 편집 모드에서 태그 적용

private struct Step3Demo: View {
    @State private var applied = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("태그")
                .font(.system(size: 9))
                .foregroundStyle(Color.textSecondary)

            HStack(spacing: 6) {
                if applied {
                    chip("워십", "#7AB6D9")
                        .transition(.scale.combined(with: .opacity))
                    chip("찬양", "#4ECDC4")
                        .transition(.scale.combined(with: .opacity))
                }
                Image(systemName: "plus")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.brandAccent)
                    .padding(6)
                    .background(Color.brandAccent.opacity(0.12))
                    .clipShape(Circle())
                    .pulseHighlight()
                Spacer()
            }
            .padding(10)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
        .onAppear {
            applied = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(MusiconMotion.snap) {
                    applied = true
                }
            }
        }
    }

    private func chip(_ name: String, _ hex: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(Color(hex: hex)).frame(width: 7, height: 7)
            Text(name).font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.textPrimary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(hex: hex).opacity(0.15))
        .clipShape(Capsule())
    }
}

// MARK: - Step 4: 곡 목록 필터링

private struct Step4Demo: View {
    @State private var filtered = false

    var body: some View {
        VStack(spacing: 6) {
            // 필터 아이콘 강조
            HStack {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.brandAccent)
                    .padding(4)
                    .pulseHighlight()
                Text(filtered ? "필터: 워십" : "필터")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.brandAccent)
                Spacer()
            }
            .padding(.horizontal, Spacing.md)

            // 곡 카드들
            songRow("예수 우리 왕이여", tag: "워십", visible: true)
            songRow("주의 임재 앞에", tag: "찬양", visible: !filtered)
            songRow("내 영혼이", tag: "워십", visible: true)
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation(MusiconMotion.transition) {
                    filtered = true
                }
            }
        }
    }

    private func songRow(_ title: String, tag: String, visible: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.textPrimary)
                HStack(spacing: 3) {
                    Circle()
                        .fill(tag == "워십" ? Color(hex: "#7AB6D9") : Color(hex: "#4ECDC4"))
                        .frame(width: 5, height: 5)
                    Text(tag)
                        .font(.system(size: 9))
                        .foregroundStyle(Color.textSecondary)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .opacity(visible ? 1 : 0.25)
    }
}

// MARK: - View Extension

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ condition: Bool, transform: (Self) -> T) -> some View {
        if condition { transform(self) } else { self }
    }
}

#Preview {
    TagManagementSimulationView().padding()
}
