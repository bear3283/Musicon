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

struct TeamListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorshipTeam.createdAt, order: .reverse) private var teams: [WorshipTeam]

    @State private var showingCreateSheet = false
    @StateObject private var sync = TeamSyncService.shared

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
            .navigationTitle("찬양팀")
            .navigationBarTitleDisplayMode(.large)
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
                        .accessibilityLabel("새로고침")
                    }
                }
            }
            .navigationDestination(for: WorshipTeam.self) { team in
                TeamDetailView(team: team)
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateTeamView()
            }
            .task {
                // 탭 진입 시 1회 자동 동기화(다기기 팀 발견 포함). P2d에서 푸시 기반 실시간으로 확장.
                await sync.pullAllTeams(context: modelContext)
            }
            // 초대 수락 완료 시 목록 갱신(다른 탭에 있다가 수락 후 진입해도 반영)
            .onReceive(NotificationCenter.default.publisher(for: .musiconTeamShareAccepted)) { _ in
                Task { await sync.pullAllTeams(context: modelContext) }
            }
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
                Text("아직 찬양팀이 없습니다")
                    .font(.sectionTitle)
                    .foregroundStyle(Color.textPrimary)

                Text("찬양팀을 만들어 곡과 콘티를\n팀원들과 함께 관리해보세요")
                    .font(.bodyMedium)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showingCreateSheet = true
            } label: {
                Label("찬양팀 만들기", systemImage: "plus")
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
                Text("초대코드 \(team.inviteCode)")
                    .font(.labelLarge)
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
