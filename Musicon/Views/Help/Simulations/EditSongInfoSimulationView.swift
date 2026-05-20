//
//  EditSongInfoSimulationView.swift
//  Musicon
//
//  "곡 정보(제목·키·BPM 등)를 어떻게 수정하나요?" 4 step 시뮬레이션.
//

import SwiftUI

struct EditSongInfoSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(
                title: "곡 정보 카드의 ✏️ 탭",
                description: "곡 상세 화면에서 곡 정보 한 줄 우측 끝의 펜슬 아이콘을 탭합니다.",
                demo: { Step1Demo() }
            ),
            SimulationStep(
                title: "편집 모드 진입",
                description: "카드 안에서 제목·키·BPM·박자·유튜브·태그·폴더를 자유롭게 수정할 수 있습니다.",
                demo: { Step2Demo() }
            ),
            SimulationStep(
                title: "값 변경",
                description: "필드를 탭해 새 값을 입력하거나 picker 를 돌려 값을 바꿉니다.",
                demo: { Step3Demo() }
            ),
            SimulationStep(
                title: "\"완료\" 탭 → 자동 저장",
                description: "우측 상단의 \"완료\"를 탭하면 변경 사항이 즉시 저장됩니다.",
                demo: { Step4Demo() }
            )
        ])
    }
}

// MARK: - Step 1: 한 줄 행 + pencil 강조

private struct Step1Demo: View {
    var body: some View {
        VStack(spacing: Spacing.sm) {
            // 곡 정보 카드 mock
            HStack(spacing: Spacing.sm) {
                Text("G · 130 BPM · 4/4")
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
                Spacer()
                HStack(spacing: 4) {
                    Circle().fill(Color(hex: "#4ECDC4")).frame(width: 5, height: 5)
                    Text("팀 연습").font(.system(size: 10)).foregroundStyle(Color.textSecondary)
                }
                // 펄스 강조 pencil
                Image(systemName: "pencil")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.brandAccent)
                    .frame(width: 28, height: 28)
                    .background(Color.brandAccent.opacity(0.12))
                    .clipShape(Circle())
                    .pulseHighlight()
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Spacer()
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
    }
}

// MARK: - Step 2: 편집 모드 폼

private struct Step2Demo: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("곡 정보")
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Text("완료")
                    .font(.cardSubtitle.weight(.semibold))
                    .foregroundStyle(Color.brandAccent)
            }
            .padding(.bottom, 4)

            field(label: "제목", value: "예수 우리 왕이여")
            HStack(spacing: 6) {
                miniField("키", "G")
                miniField("BPM", "130")
                miniField("박자", "4/4")
            }
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 200)
    }

    private func field(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 9)).foregroundStyle(Color.textSecondary)
            Text(value)
                .font(.system(size: 13))
                .foregroundStyle(Color.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(Color.surfaceSubtle)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private func miniField(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.system(size: 9)).foregroundStyle(Color.textSecondary)
            Text(value).font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Color.brandAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color.brandAccent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

// MARK: - Step 3: 값 변경 (BPM 130 → 120)

private struct Step3Demo: View {
    @State private var bpm: Int = 130

    var body: some View {
        VStack(spacing: Spacing.sm) {
            HStack(spacing: 6) {
                miniField("키", "G", highlighted: false)
                miniField("BPM", "\(bpm)", highlighted: true)
                miniField("박자", "4/4", highlighted: false)
            }
            .padding(.horizontal, Spacing.md)

            Text("BPM 130 → 120 으로 변경")
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
                .padding(.top, Spacing.md)
        }
        .frame(height: 200)
        .onAppear {
            // 자동 카운트다운
            for i in 0..<11 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4 + Double(i) * 0.08) {
                    bpm = 130 - i
                }
            }
        }
    }

    private func miniField(_ label: String, _ value: String, highlighted: Bool) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.system(size: 9)).foregroundStyle(Color.textSecondary)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(highlighted ? .white : Color.brandAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(highlighted ? AnyShapeStyle(LinearGradient.accentGlow) : AnyShapeStyle(Color.brandAccent.opacity(0.12)))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    highlighted
                        ? RoundedRectangle(cornerRadius: 8).stroke(Color.brandAccent, lineWidth: 1.5).scaleEffect(1.08).opacity(0.5)
                        : nil
                )
        }
    }
}

// MARK: - Step 4: 완료 → 저장 confirmation

private struct Step4Demo: View {
    @State private var scale: CGFloat = 0.6

    var body: some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(Color.brandAccent.opacity(0.18))
                    .frame(width: 76, height: 76)
                Image(systemName: "checkmark")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Color.brandAccent)
            }
            .scaleEffect(scale)

            Text("저장되었어요")
                .font(.cardTitle)
                .foregroundStyle(Color.textPrimary)

            Text("BPM 120 으로 업데이트됨")
                .font(.cardCaption)
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 200)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
                scale = 1.0
            }
        }
    }
}

#Preview {
    EditSongInfoSimulationView().padding()
}
