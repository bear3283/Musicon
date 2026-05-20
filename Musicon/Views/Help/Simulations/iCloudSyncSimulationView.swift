//
//  iCloudSyncSimulationView.swift
//

import SwiftUI

struct iCloudSyncSimulationView: View {
    var body: some View {
        HelpSimulationContainer(steps: [
            SimulationStep(title: "iOS 설정에서 iCloud 로그인",
                           description: "iOS 설정 앱 → Apple ID → iCloud 에 로그인되어 있어야 합니다.",
                           demo: { S1() }),
            SimulationStep(title: "기기 간 자동 동기화",
                           description: "같은 Apple ID 로 로그인된 iPhone·iPad 는 자동으로 데이터가 동기화됩니다.",
                           demo: { S2() }),
            SimulationStep(title: "동기화 상태 확인",
                           description: "설정 > 공유 및 내보내기 > iCloud 동기화 에서 \"사용 가능\" 상태이면 정상.",
                           demo: { S3() })
        ])
    }

    private struct S1: View {
        var body: some View {
            VStack(spacing: 6) {
                HStack(spacing: 10) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(Color.brandAccent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Apple ID").font(.system(size: 9)).foregroundStyle(Color.textSecondary)
                        Text("로그인됨").font(.cardSubtitle.weight(.semibold)).foregroundStyle(Color.textPrimary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18)).foregroundStyle(Color.successGreen)
                }
                .padding(10).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 10))

                HStack(spacing: 10) {
                    Image(systemName: "icloud.fill").font(.system(size: 22)).foregroundStyle(Color.brandAccent)
                        .frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("iCloud Drive").font(.system(size: 9)).foregroundStyle(Color.textSecondary)
                        Text("켜짐").font(.cardSubtitle.weight(.semibold)).foregroundStyle(Color.textPrimary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18)).foregroundStyle(Color.successGreen)
                }
                .padding(10).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 10))
                .pulseHighlight()
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }

    private struct S2: View {
        @State private var pulse = false
        var body: some View {
            HStack(spacing: Spacing.lg) {
                deviceIcon("iphone", "iPhone")
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color.brandAccent)
                    .opacity(pulse ? 1 : 0.3)
                deviceIcon("ipad", "iPad")
            }
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
            .onAppear {
                withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
        }

        private func deviceIcon(_ icon: String, _ label: String) -> some View {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 44)).foregroundStyle(Color.brandAccent)
                Text(label).font(.cardSubtitle.weight(.semibold)).foregroundStyle(Color.textPrimary)
            }
        }
    }

    private struct S3: View {
        var body: some View {
            HStack(spacing: 10) {
                Image(systemName: "icloud")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.brandAccent)
                    .frame(width: 36, height: 36)
                    .background(Color.brandAccent.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Text("iCloud 동기화").font(.cardTitle).foregroundStyle(Color.textPrimary)
                Spacer()
                Label("사용 가능", systemImage: "checkmark.circle.fill")
                    .font(.cardCaption)
                    .foregroundStyle(Color.successGreen)
                    .pulseHighlight()
                Image(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(Color.textTertiary)
            }
            .padding(10).background(Color.surfaceCard).clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, Spacing.md)
            .frame(height: 200)
        }
    }
}
