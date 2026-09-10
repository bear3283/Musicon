//
//  TeamSchemaSeedView.swift
//  Musicon
//
//  디버그 전용 — 팀 CloudKit 스키마 전 필드 시딩 화면.
//
//  기존 시딩 버튼은 팀 상세 → 공유 진단 안에 있어서 **팀이 하나도 없으면 닿을 수 없었다**.
//  깨끗한 시뮬레이터에서 스키마부터 만들어야 하는 상황이 정확히 그 경우라, 팀 없이도
//  찬양팀 탭에서 바로 열 수 있는 화면으로 분리했다.
//
//  Production 스키마는 잠겨 있어 없는 필드로 저장하면 레코드가 거부된다. 개발 빌드는
//  Development 환경을 쓰므로 여기서 필드를 만들고 대시보드에서 Deploy 하면 된다.
//  See: TeamSyncService.seedTeamSchemaFields
//

#if DEBUG

import SwiftUI
import CloudKit

struct TeamSchemaSeedView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var sync = TeamSyncService.shared
    @StateObject private var cloudKit = CloudKitManager.shared

    /// 만들 번호형 에셋 슬롯 수 = 팀 곡 하나가 가질 수 있는 최대 악보 장수.
    /// 시딩은 추가만 하므로, 이 값을 낮춰도 이미 만들어진 슬롯은 대시보드에서 지워야 사라진다.
    /// 기본값은 실제 배포된 수와 일치시킨다.
    @State private var imageSlots: Int = TeamSyncService.deployedImageSlots
    @State private var isSeeding = false
    @State private var result: String?
    @State private var isFailure = false

    private var accountReady: Bool { cloudKit.accountStatus == .available }

    var body: some View {
        NavigationStack {
            Form {
                accountSection
                slotSection
                runSection
                if let result { resultSection(result) }
                guideSection
            }
            .navigationTitle("팀 스키마 시딩")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
            .task {
                await cloudKit.checkAccountStatus()
                // `-TeamSchemaSeedRun` 이면 탭 없이 바로 실행 — 시뮬레이터는 앱 내부 접근성
                // 트리를 macOS에 노출하지 않아 스크립트로 버튼을 누를 방법이 없다.
                // 이 경로 덕분에 스키마 시딩이 한 줄로 반복 가능해진다.
                if ProcessInfo.processInfo.arguments.contains("-TeamSchemaSeedRun"), !isSeeding, result == nil {
                    await run()
                }
            }
        }
    }

    // MARK: - Sections

    private var accountSection: some View {
        Section("환경") {
            LabeledContent("iCloud 계정") {
                HStack(spacing: 6) {
                    Image(systemName: cloudKit.statusIcon(cloudKit.accountStatus))
                    Text(cloudKit.statusDescription(cloudKit.accountStatus))
                }
                .foregroundStyle(accountReady ? Color.green : Color.orange)
            }
            LabeledContent("컨테이너") {
                Text("iCloud.com.bear3745.Musicon.v2")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            LabeledContent("CloudKit 환경") {
                Text("Development (개발 빌드)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !accountReady {
                Text("시뮬레이터 설정 앱에서 iCloud에 로그인해야 시딩할 수 있습니다. (설정 → Apple 계정 로그인)")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    private var slotSection: some View {
        Section {
            Stepper(value: $imageSlots, in: 1...60) {
                LabeledContent("에셋 슬롯", value: "\(imageSlots)개")
            }
        } footer: {
            Text("sheetMusicImage_0 … _\(imageSlots - 1), annotation_0 … _\(imageSlots - 1) 을 만듭니다. 이 값이 팀 곡 하나가 가질 수 있는 최대 악보 장수가 됩니다.\n\n시딩은 추가만 합니다 — 값을 낮춰도 이미 만들어진 슬롯은 사라지지 않습니다(대시보드에서 수동 삭제 필요). 늘리는 건 재시딩 후 재배포만 하면 됩니다.")
        }
    }

    private var runSection: some View {
        Section {
            Button {
                Task { await run() }
            } label: {
                HStack {
                    Label("전 필드 시딩 실행", systemImage: "square.and.arrow.up.on.square")
                    Spacer()
                    if isSeeding { ProgressView() }
                }
            }
            .disabled(isSeeding || !accountReady)
        }
    }

    private func resultSection(_ text: String) -> some View {
        Section("결과") {
            Text(text)
                .font(.caption)
                .foregroundStyle(isFailure ? Color.red : Color.primary)
                .textSelection(.enabled)
        }
    }

    private var guideSection: some View {
        Section("다음 단계") {
            VStack(alignment: .leading, spacing: 6) {
                Text("1. 위 시딩을 성공시킨다")
                Text("2. CloudKit 대시보드 → Development → Record Types 에서 TeamSong 에 folderID, sheetMusicImage_\(imageSlots - 1) 이 생겼는지 확인")
                Text("3. Deploy Schema Changes 로 Production 반영")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Run

    private func run() async {
        isSeeding = true
        isFailure = false
        result = nil
        defer { isSeeding = false }
        do {
            result = try await sync.seedTeamSchemaFields(imageSlots: imageSlots)
        } catch {
            isFailure = true
            result = "시딩 실패: \(error.localizedDescription)"
        }
    }
}

#endif
