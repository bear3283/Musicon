//
//  TeamListView.swift
//  Musicon
//
//  찬양팀 탭 루트 (P1) — 내 팀 목록 + 팀 생성.
//  팀 데이터 저장소 B(TeamDataStore.container)를 사용 — 호출 측에서 .modelContainer 주입.
//  P1은 로컬 단일 사용자라 모든 WorshipTeam = 내 팀. 멤버십 필터는 P4 다중 사용자 단계.
//

import SwiftUI
import SwiftData
import CloudKit

struct TeamListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorshipTeam.createdAt, order: .reverse) private var teams: [WorshipTeam]

    @State private var showingCreateSheet = false
    @State private var errorBannerDismissed = false
    #if DEBUG
    @State private var showingSchemaSeed = false
    #endif
    @StateObject private var sync = TeamSyncService.shared
    @StateObject private var cloudKit = CloudKitManager.shared

    /// iCloud 미로그인/사용불가 — 팀 공유·동기화가 안 됨을 안내(S12)
    private var iCloudUnavailable: Bool {
        cloudKit.accountStatus != .available
    }

    /// 동기화 실패 배너 표시 여부(S9) — 에러 있고, 동기화 중 아니고, 사용자가 닫지 않음
    private var showSyncErrorBanner: Bool {
        sync.lastSyncError != nil && !sync.isSyncing && !errorBannerDismissed
    }

    /// iPhone(TabView)은 자체 NavigationStack 사용(true).
    /// iPad는 바깥 NavigationSplitView의 detail NavigationStack을 재사용(false) — 중첩 방지.
    var embedInNavigationStack: Bool = true

    var body: some View {
        if embedInNavigationStack {
            NavigationStack { content }
        } else {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        ZStack {
                Color.brandSurface.ignoresSafeArea()

                if teams.isEmpty {
                    emptyState
                } else {
                    teamList
                }

                if !teams.isEmpty {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            FloatingActionButton(icon: "plus") {
                                showingCreateSheet = true
                            }
                            .padding(.trailing, Spacing.lg)
                            .padding(.bottom, Spacing.lg)
                            .sensoryFeedback(MusiconHaptic.impact, trigger: showingCreateSheet)
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .safeAreaInset(edge: .top) {
                // iCloud 미로그인이 우선(근본 원인) — 그 외 동기화 실패 배너
                if iCloudUnavailable { iCloudBanner }
                else if showSyncErrorBanner { syncErrorBanner }
            }
            .onChange(of: sync.isSyncing) { _, syncing in
                if syncing { errorBannerDismissed = false }  // 새 동기화 시작 시 닫힘 해제
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.brandAccent)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if sync.isSyncing {
                        ProgressView()
                    } else {
                        Button {
                            Task { await sync.pullAllTeams(context: modelContext) }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .accessibilityLabel(LocalizedString.teamRefresh.localized)
                    }
                }
                #if DEBUG
                // 팀이 하나도 없어도 닿아야 한다 — 깨끗한 시뮬레이터에서 스키마부터
                // 만드는 상황이 바로 그 경우라, 팀 상세 안의 진단 화면으로는 못 들어간다.
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSchemaSeed = true
                    } label: {
                        Image(systemName: "wrench.and.screwdriver")
                    }
                    .accessibilityLabel("팀 스키마 시딩 (디버그)")
                }
                #endif
            }
            .navigationDestination(for: WorshipTeam.self) { team in
                TeamDetailView(team: team).teamStore()
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateTeamView()
            }
            #if DEBUG
            .sheet(isPresented: $showingSchemaSeed) {
                TeamSchemaSeedView()
            }
            #endif
            .task {
                // 탭 진입 시 1회 자동 동기화(다기기 팀 발견 포함). P2d에서 푸시 기반 실시간으로 확장.
                await sync.pullAllTeams(context: modelContext)
            }
            // 초대 수락 완료 시 목록 갱신(다른 탭에 있다가 수락 후 진입해도 반영)
            .onReceive(NotificationCenter.default.publisher(for: .musiconTeamShareAccepted)) { _ in
                Task { await sync.pullAllTeams(context: modelContext) }
            }
    }

    // MARK: - iCloud 미로그인 배너 (S12)

    private var iCloudBanner: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "icloud.slash")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 1) {
                Text(LocalizedString.teamICloudRequiredTitle.localized)
                    .font(.labelLarge)
                    .foregroundStyle(Color.textPrimary)
                Text(LocalizedString.teamICloudRequiredMessage.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(.orange.opacity(0.12))
    }

    // MARK: - Sync Error Banner (S9)

    private var syncErrorBanner: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 1) {
                Text(LocalizedString.teamSyncFailedTitle.localized)
                    .font(.labelLarge)
                    .foregroundStyle(Color.textPrimary)
                // 실제 에러 사유를 그대로 노출 — 고정 문구는 원인 진단에 도움이 안 돼
                // 실제 CKError 설명을 보여줌(네트워크/권한/스키마 등 구분 가능).
                Text(sync.lastSyncError?.localizedDescription ?? LocalizedString.teamSyncFailedFallback.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(4)
            }
            Spacer()
            Button(LocalizedString.teamRetry.localized) {
                errorBannerDismissed = false
                Task { await sync.pullAllTeams(context: modelContext) }
            }
            .font(.labelLarge)
            Button {
                errorBannerDismissed = true
            } label: {
                Image(systemName: "xmark").font(.caption)
            }
            .foregroundStyle(Color.textSecondary)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(.orange.opacity(0.12))
    }

    // MARK: - Team List

    private var teamList: some View {
        ScrollView {
            LazyVStack(spacing: Spacing.md) {
                ForEach(teams) { team in
                    NavigationLink(value: team) {
                        TeamRowCard(team: team)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.md)
            .padding(.bottom, 100)  // FAB 여백
        }
        .refreshable {
            await sync.pullAllTeams(context: modelContext)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: Spacing.lg) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Color.brandAccent)

            VStack(spacing: Spacing.sm) {
                Text(LocalizedString.teamEmptyTitle.localized)
                    .font(.sectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text(LocalizedString.teamEmptyDescription.localized)
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showingCreateSheet = true
            } label: {
                Label(LocalizedString.teamCreateTitle.localized, systemImage: "plus")
                    .font(.cardTitle)
                    .padding(.horizontal, Spacing.lg)
                    .padding(.vertical, Spacing.md)
                    .background(
                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                            .fill(Color.brandAccent)
                    )
                    .foregroundStyle(.white)
            }
            .sensoryFeedback(MusiconHaptic.impact, trigger: showingCreateSheet)
        }
        .padding(Spacing.lg)
    }
}

// MARK: - Team Row Card

struct TeamRowCard: View {
    let team: WorshipTeam

    var body: some View {
        HStack(spacing: Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .fill(Color(hex: team.colorHex))
                    .frame(width: 48, height: 48)
                Image(systemName: team.iconName)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(team.name)
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Image(systemName: team.isSharedWithMe ? "person.2.fill" : "person.fill")
                        .font(.system(size: 11))
                    Text((team.isSharedWithMe ? LocalizedString.teamBadgeShared : LocalizedString.teamBadgeOwned).localized)
                        .font(.labelLarge)
                }
                .foregroundStyle(Color.textSecondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .fill(Color.surfaceCard)
        )
    }
}
