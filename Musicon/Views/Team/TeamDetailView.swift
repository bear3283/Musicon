//
//  TeamDetailView.swift
//  Musicon
//
//  찬양팀 상세 (P1 최소 골격) — 팀 정보 + 초대코드 + 멤버 목록 + 삭제.
//  곡/콘티 브라우저(P3), 폴더(P3), 팀원 관리(P4), 활동 피드(P5)는 후속 단계에서 확장.
//

import SwiftUI
import SwiftData

struct TeamDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let team: WorshipTeam

    @State private var members: [TeamMembership] = []
    @State private var showingDeleteConfirm = false
    @State private var errorMessage: String?

    private var myMembership: TeamMembership? {
        members.first { $0.userID == TeamCurrentUser.id }
    }

    private var isLeader: Bool {
        myMembership?.role == .leader
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            ScrollView {
                VStack(spacing: Spacing.lg) {
                    header
                    inviteCard
                    membersSection
                    upcomingSection
                }
                .padding(Spacing.lg)
            }
        }
        .navigationTitle(team.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await syncThisTeam() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel("동기화")
            }
            if isLeader {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Label("팀 삭제", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .onAppear(perform: loadMembers)
        .confirmationDialog("이 찬양팀을 삭제할까요?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("삭제", role: .destructive) { deleteTeam() }
            Button("취소", role: .cancel) {}
        } message: {
            Text("팀의 모든 곡·콘티·폴더·기록이 함께 삭제됩니다. 원본 개인 곡/콘티에는 영향이 없습니다.")
        }
        .alert("오류", isPresented: .constant(errorMessage != nil)) {
            Button("확인", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: Spacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .fill(Color(hex: team.colorHex))
                    .frame(width: 72, height: 72)
                Image(systemName: team.iconName)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Text(team.name)
                .font(.sectionTitle)
                .foregroundStyle(Color.textPrimary)
            if let role = myMembership?.role {
                Text("내 역할 · \(role.displayName)")
                    .font(.labelLarge)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .padding(.top, Spacing.md)
    }

    // MARK: - Invite

    private var inviteCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("초대 코드")
                .font(.labelLarge)
                .foregroundStyle(Color.textSecondary)
            HStack {
                Text(team.inviteCode)
                    .font(.system(.title2, design: .monospaced).weight(.bold))
                    .foregroundStyle(Color.textPrimary)
                Spacer()
                Button {
                    UIPasteboard.general.string = team.inviteCode
                } label: {
                    Label("복사", systemImage: "doc.on.doc")
                        .font(.labelLarge)
                }
            }
            Text("실시간 팀 공유·초대는 다음 업데이트에서 활성화됩니다.")
                .font(.labelMedium)
                .foregroundStyle(Color.textSecondary)
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .fill(Color.surfaceCard)
        )
    }

    // MARK: - Members

    private var membersSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("팀원 (\(members.count))")
                .font(.cardTitle)
                .foregroundStyle(Color.textPrimary)

            VStack(spacing: 0) {
                ForEach(members) { member in
                    HStack(spacing: Spacing.md) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(Color.brandAccent)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(member.displayName)
                                .font(.cardSubtitle)
                                .foregroundStyle(Color.textPrimary)
                            Text(member.role.displayName)
                                .font(.labelMedium)
                                .foregroundStyle(Color.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, Spacing.sm)
                }
            }
            .padding(.horizontal, Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.large)
                    .fill(Color.surfaceCard)
            )
        }
    }

    // MARK: - Upcoming (P3+ 안내)

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("다음 단계")
                .font(.cardTitle)
                .foregroundStyle(Color.textPrimary)
            ForEach([
                ("folder", "팀 폴더로 곡·콘티 관리"),
                ("plus.rectangle.on.folder", "내 곡/콘티를 팀에 추가"),
                ("bell.badge", "콘티 변경 알림 받기"),
                ("person.2.badge.gearshape", "팀원·권한 관리")
            ], id: \.0) { icon, label in
                HStack(spacing: Spacing.md) {
                    Image(systemName: icon)
                        .frame(width: 24)
                        .foregroundStyle(Color.textSecondary)
                    Text(label)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                    Spacer()
                }
                .padding(.vertical, 2)
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .fill(Color.surfaceSubtle)
        )
    }

    // MARK: - Actions

    private func loadMembers() {
        do {
            members = try TeamService(context: modelContext).fetchMembers(of: team)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func syncThisTeam() async {
        await TeamSyncService.shared.sync(team: team, context: modelContext)
        loadMembers()
        if let err = TeamSyncService.shared.lastSyncError {
            errorMessage = err.localizedDescription
        }
    }

    private func deleteTeam() {
        do {
            let teamID = team.id  // 삭제 전 캡처
            try TeamService(context: modelContext).deleteTeam(team)
            // 로컬 삭제 후 CloudKit 존도 제거(P2b 삭제 전파)
            Task { await TeamSyncService.shared.deleteZone(forTeam: teamID) }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
