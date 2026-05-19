//
//  FolderOrganizeSimulationView.swift
//

import SwiftUI

struct FolderOrganizeSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "설정 → 폴더 관리",
                           description: "라이브러리 관리 섹션의 \"폴더 관리\" 메뉴에서 폴더를 만들 수 있습니다.",
                           demo: { S1() }),
            SimulationStep(title: "폴더 생성 (최대 2단 계층)",
                           description: "이름·아이콘·색상을 선택하고, 필요하면 하위 폴더도 만들 수 있습니다.",
                           demo: { S2() }),
            SimulationStep(title: "곡/콘티에 폴더 지정",
                           description: "곡/콘티 편집 모드에서 폴더를 지정하면 분류가 완료됩니다.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "folder")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.brandAccent)
                        .frame(width: 28, height: 28).background(Color.brandAccent.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: 8))
                    Text("폴더 관리").font(.cardCaption.weight(.semibold)).foregroundStyle(Color.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(Color.textTertiary)
                }
                .padding(10).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 10))
                .pulseHighlight()
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                folderItem("워십팀", icon: "guitars.fill", color: "#FF6B6B", level: 0)
                folderItem("청년부", icon: "person.3.fill", color: "#4ECDC4", level: 1)
                folderItem("중창단", icon: "person.2.fill", color: "#45B7D1", level: 1)
                folderItem("기도회", icon: "heart.fill", color: "#9B59B6", level: 0)
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }

        private func folderItem(_ name: String, icon: String, color: String, level: Int) -> some View {
            HStack(spacing: 6) {
                if level > 0 {
                    Spacer().frame(width: 20)
                    Image(systemName: "arrow.turn.down.right").font(.system(size: 10)).foregroundStyle(Color.textTertiary)
                }
                Image(systemName: icon).font(.system(size: 12)).foregroundStyle(Color(hex: color))
                Text(name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color.textPrimary)
                Spacer()
            }
            .padding(8).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private struct S3: View {
        @State private var assigned = false
        var body: some View {
            VStack(spacing: 8) {
                Text("곡 편집 모드 — 폴더").font(.system(size: 9)).foregroundStyle(Color.textSecondary).frame(maxWidth: .infinity, alignment: .leading)
                HStack {
                    if assigned {
                        Image(systemName: "guitars.fill").font(.system(size: 12)).foregroundStyle(Color(hex: "#FF6B6B"))
                        Text("워십팀").font(.cardSubtitle).foregroundStyle(Color.textPrimary)
                    } else {
                        Text("폴더 없음").font(.cardSubtitle).foregroundStyle(Color.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(Color.textTertiary)
                }
                .padding(10)
                .background(Color.surfaceSubtle)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .if(!assigned) { $0.pulseHighlight() }

                if assigned {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundStyle(Color.successGreen)
                        Text("\"예수 우리 왕이여\"가 워십팀 폴더에 추가됨")
                            .font(.cardCaption).foregroundStyle(Color.textSecondary)
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                assigned = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                    withAnimation(MusiconMotion.snap) { assigned = true }
                }
            }
        }
    }
}

private extension View {
    @ViewBuilder
    func `if`<T: View>(_ c: Bool, _ t: (Self) -> T) -> some View { if c { t(self) } else { self } }
}
