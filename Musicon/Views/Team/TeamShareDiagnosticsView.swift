//
//  TeamShareDiagnosticsView.swift
//  Musicon
//
//  공유 진단 화면 — CKShare 참가자 수락 상태 + 로컬 팀원 + 동기화 상태를 한눈에.
//  소유자·참가자 모두 열 수 있어 "누가 수락했고 누가 대기 중인지"를 앱 안에서 확인.
//

import SwiftUI
import SwiftData
import CloudKit

struct TeamShareDiagnosticsView: View {
    let team: WorshipTeam
    @Environment(\.modelContext) private var modelContext
    @StateObject private var sync = TeamSyncService.shared

    @State private var participants: [ShareParticipantInfo] = []
    @State private var hasShare = false
    @State private var shareError: String?
    @State private var isLoading = false

    #if DEBUG
    @State private var isSeeding = false
    @State private var seedResult: String?
    #endif

    private var members: [TeamMembership] {
        ((try? modelContext.fetch(FetchDescriptor<TeamMembership>())) ?? [])
            .filter { $0.teamID == team.id }
            .sorted { $0.joinedAt < $1.joinedAt }
    }

    var body: some View {
        List {
            teamInfoSection
            participantsSection
            membersSection
            syncSection
            syncMetricsSection
            #if DEBUG
            debugSeedSection
            #endif
        }
        .navigationTitle(LocalizedString.teamDiagnostics.localized)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if isLoading {
                    ProgressView()
                } else {
                    Button { Task { await load() } } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel(LocalizedString.teamRefresh.localized)
                }
            }
        }
        .task { await load() }
    }

    // MARK: - Debug (스키마 시딩)

    #if DEBUG
    private var debugSeedSection: some View {
        Section("디버그 — CloudKit 스키마 시딩") {
            Button {
                Task { await seedSchema() }
            } label: {
                HStack {
                    Label("팀 스키마 전체 필드 시딩", systemImage: "square.and.arrow.up.on.square")
                    Spacer()
                    if isSeeding { ProgressView() }
                }
            }
            .disabled(isSeeding)

            if let seedResult {
                Text(seedResult)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text("개발 빌드(Development 환경)에서 팀 레코드 8종의 모든 필드(옵셔널·악보/필기 에셋 슬롯 30개 포함)를 생성합니다. Production은 필드를 자동 생성하지 않아, 없는 필드로 저장하면 그 레코드만 조용히 실패합니다. 실행 후 대시보드에서 Deploy Schema Changes 로 Production 반영하세요.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func seedSchema() async {
        isSeeding = true
        defer { isSeeding = false }
        do {
            let msg = try await sync.seedTeamSchemaFields()
            seedResult = "✅ " + msg
        } catch {
            seedResult = "❌ 시딩 실패: \(error.localizedDescription)"
        }
    }
    #endif

    // MARK: - Sections

    private var teamInfoSection: some View {
        Section(LocalizedString.teamDiagSectionInfo.localized) {
            infoRow(LocalizedString.teamDiagName.localized, team.name)
            infoRow(LocalizedString.teamDiagKind.localized,
                    (team.isSharedWithMe ? LocalizedString.teamBadgeShared : LocalizedString.teamBadgeOwned).localized)
            infoRow(LocalizedString.teamDiagZoneOwner.localized, team.sharedZoneOwnerName ?? LocalizedString.teamMe.localized)
            infoRow(LocalizedString.teamDiagTeamID.localized, team.id.uuidString)
        }
    }

    private var participantsSection: some View {
        Section {
            if isLoading && participants.isEmpty {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(LocalizedString.teamDiagLoading.localized).foregroundStyle(.secondary)
                }
            } else if let e = shareError {
                Text(LocalizedString.teamDiagShareError.localized(e))
                    .font(.footnote)
                    .foregroundStyle(.red)
            } else if !hasShare {
                Text(LocalizedString.teamDiagNoShare.localized)
                    .foregroundStyle(.secondary)
            } else if participants.isEmpty {
                Text(LocalizedString.teamDiagNoParticipants.localized).foregroundStyle(.secondary)
            } else {
                ForEach(participants) { p in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(p.name).font(.headline)
                            Spacer()
                            Text(p.acceptance)
                                .font(.caption).bold()
                                .foregroundStyle(p.isAccepted ? Color.green : Color.orange)
                        }
                        Text("\(p.role) · \(p.permission)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text(LocalizedString.teamDiagSectionParticipants.localized)
        } footer: {
            Text(LocalizedString.teamDiagParticipantsFooter.localized)
        }
    }

    private var membersSection: some View {
        Section(LocalizedString.teamDiagSectionMembers.localized(members.count)) {
            if members.isEmpty {
                Text(LocalizedString.teamDiagMembersEmpty.localized).foregroundStyle(.secondary)
            } else {
                ForEach(members, id: \.id) { m in
                    HStack {
                        Text(m.displayName.isEmpty ? LocalizedString.teamDiagNoName.localized : m.displayName)
                        Spacer()
                        Text(m.role.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var syncSection: some View {
        Section(LocalizedString.teamDiagSectionSync.localized) {
            infoRow(LocalizedString.teamDiagSyncing.localized,
                    (sync.isSyncing ? LocalizedString.teamYes : LocalizedString.teamNo).localized)
            infoRow(LocalizedString.teamDiagLastSync.localized, Self.dateText(sync.stats.lastSyncDate))
            infoRow(LocalizedString.teamDiagLastError.localized,
                    sync.lastSyncError?.localizedDescription ?? LocalizedString.teamDiagNone.localized)
        }
    }

    /// D1: 마지막 실행 지표 + 누적 카운터(관측성).
    private var syncMetricsSection: some View {
        let s = sync.stats
        return Section {
            infoRow(LocalizedString.teamDiagApplied.localized, "\(s.lastApplied)")
            infoRow(LocalizedString.teamDiagPushed.localized, "\(s.lastPushed)")
            infoRow(LocalizedString.teamDiagMerged.localized, "\(s.lastMerged)")
            infoRow(LocalizedString.teamDiagDeleted.localized, "\(s.lastDeleted)")
            infoRow(LocalizedString.teamDiagRetries.localized, "\(s.lastRetries)")
            infoRow(LocalizedString.teamDiagPartialFailures.localized, "\(s.lastPartialFailures)")
            infoRow(LocalizedString.teamDiagTotalMergedRetries.localized, "\(s.totalMerged) · \(s.totalRetries)")
        } header: {
            Text(LocalizedString.teamDiagSectionMetrics.localized)
        } footer: {
            Text(LocalizedString.teamDiagMetricsFooter.localized)
        }
    }

    private static func dateText(_ date: Date?) -> String {
        guard let date else { return LocalizedString.teamDiagNone.localized }
        let f = DateFormatter()
        f.dateFormat = "M/d HH:mm:ss"
        return f.string(from: date)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
        }
        .font(.callout)
    }

    // MARK: - Load

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        await sync.pullAllTeams(context: modelContext)
        let result = await sync.fetchShareParticipants(for: team)
        hasShare = result.hasShare
        participants = result.participants
        shareError = result.error
    }
}
