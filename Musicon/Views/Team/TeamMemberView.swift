//
//  TeamMemberView.swift
//  Musicon
//
//  팀원 관리 (P4, R6-R8) — 목록, 추가/삭제, 역할 변경(부팀장 임명), 개별 권한 설정.
//  팀장만 역할/권한 변경 가능. manageMembers 권한자는 추가/삭제 가능.
//

import SwiftUI
import SwiftData
import CloudKit

struct TeamMemberView: View {
    @Environment(\.modelContext) private var teamContext

    let team: WorshipTeam

    @State private var members: [TeamMembership] = []
    @State private var errorMessage: String?
    @State private var permissionTarget: TeamMembership?
    @State private var transferTarget: TeamMembership?
    @State private var removeTarget: TeamMembership?

    // 초대(CKShare)
    @State private var activeShare: CKShare?
    @State private var showingShareSheet = false
    @State private var isPreparingShare = false

    private var myMembership: TeamMembership? {
        members.first { $0.userID == TeamCurrentUser.id }
    }
    private var canManageMembers: Bool { myMembership?.can(.manageMembers) ?? false }
    private var canManageRoles: Bool { myMembership?.can(.manageRoles) ?? false }
    private var iAmLeader: Bool { myMembership?.role == .leader }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            List {
                Section {
                    ForEach(members) { member in
                        memberRow(member)
                    }
                } header: {
                    Text("팀원 (\(members.count))")
                }

                // 공유 관리(소유자) — 초대·참가자 제거는 시스템 공유 관리에서
                if canManageMembers && !team.isSharedWithMe {
                    Section {
                        Button {
                            Task { await prepareAndPresentShare() }
                        } label: {
                            HStack {
                                Label("공유 관리 · 팀원 초대", systemImage: "person.2.badge.gearshape")
                                Spacer()
                                if isPreparingShare { ProgressView() }
                            }
                        }
                        .disabled(isPreparingShare)
                    } footer: {
                        Text("팀원 초대와 제거는 '공유 관리'에서 합니다. 목록에서 제거해도 클라우드 접근은 공유 관리에서 참가자를 빼야 완전히 해제됩니다.")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("팀원 관리")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // 내가 소유한 팀에서 멤버 관리 권한이 있으면 초대(CKShare). 공유받은 팀은 재공유 불가.
            if canManageMembers && !team.isSharedWithMe {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await prepareAndPresentShare() }
                    } label: {
                        if isPreparingShare { ProgressView() }
                        else { Image(systemName: "person.badge.plus") }
                    }
                    .disabled(isPreparingShare)
                    .accessibilityLabel("팀원 초대하기")
                }
            }
        }
        .sheet(item: $permissionTarget) { member in
            MemberPermissionView(team: team, member: member) { reload() }
        }
        .sheet(isPresented: $showingShareSheet) {
            if let activeShare {
                TeamShareSheet(share: activeShare, container: TeamSyncService.shared.container, teamName: team.name)
            }
        }
        .alert("오류", isPresented: .constant(errorMessage != nil)) {
            Button("확인", role: .cancel) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
        .confirmationDialog(
            "팀장을 위임할까요?",
            isPresented: Binding(get: { transferTarget != nil }, set: { if !$0 { transferTarget = nil } }),
            titleVisibility: .visible,
            presenting: transferTarget
        ) { target in
            Button("\(target.displayName)님에게 위임", role: .destructive) { transferLeadership(to: target) }
            Button("취소", role: .cancel) { transferTarget = nil }
        } message: { target in
            Text("\(target.displayName)님이 팀장이 되고, 나는 부팀장이 됩니다. 팀장 권한(역할·권한 관리)이 넘어갑니다.")
        }
        .confirmationDialog(
            "팀원을 제거할까요?",
            isPresented: Binding(get: { removeTarget != nil }, set: { if !$0 { removeTarget = nil } }),
            titleVisibility: .visible,
            presenting: removeTarget
        ) { target in
            Button("\(target.displayName)님 제거", role: .destructive) { removeMember(target) }
            Button("취소", role: .cancel) { removeTarget = nil }
        } message: { target in
            Text("\(target.displayName)님이 팀원 목록에서 제거됩니다. 클라우드 접근을 완전히 해제하려면 '공유 관리'에서 참가자도 빼주세요.")
        }
        .onAppear(perform: reload)
    }

    @ViewBuilder
    private func memberRow(_ member: TeamMembership) -> some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(member.role == .leader ? Color.brandAccent : Color.textSecondary)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(member.displayName).font(.cardSubtitle).foregroundStyle(Color.textPrimary)
                    if member.userID == TeamCurrentUser.id {
                        Text("나")
                            .font(.labelSmall)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Capsule().fill(Color.brandAccent.opacity(0.15)))
                            .foregroundStyle(Color.brandAccent)
                    }
                }
                Text(member.role.displayName).font(.labelMedium).foregroundStyle(Color.textSecondary)
            }
            Spacer()
            if canManageRoles && member.userID != TeamCurrentUser.id {
                Menu {
                    Section("역할") {
                        ForEach(TeamRole.allCases, id: \.self) { role in
                            Button {
                                changeRole(member, to: role)
                            } label: {
                                if member.role == role { Label(role.displayName, systemImage: "checkmark") }
                                else { Text(role.displayName) }
                            }
                        }
                    }
                    Button { permissionTarget = member } label: {
                        Label("개별 권한 설정", systemImage: "slider.horizontal.3")
                    }
                    // 팀장 위임(S6) — 현재 팀장만, 상대가 팀장이 아닐 때
                    if iAmLeader && member.role != .leader {
                        Button {
                            transferTarget = member
                        } label: {
                            Label("팀장 위임", systemImage: "crown")
                        }
                    }
                    if member.role != .leader {
                        Button(role: .destructive) { removeTarget = member } label: {
                            Label("팀에서 제거", systemImage: "person.badge.minus")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle").foregroundStyle(Color.textSecondary)
                }
            }
        }
        .listRowBackground(Color.surfaceCard)
    }

    // MARK: - Actions

    private func reload() {
        members = (try? TeamService(context: teamContext).fetchMembers(of: team)) ?? []
    }

    /// 팀원 초대(CKShare) — 공유 보장 후 시스템 공유 시트로 메시지·메일·링크 초대.
    private func prepareAndPresentShare() async {
        isPreparingShare = true
        defer { isPreparingShare = false }
        do {
            let share = try await TeamSyncService.shared.ensureShare(for: team, context: teamContext)
            activeShare = share
            showingShareSheet = true
        } catch {
            errorMessage = "초대 준비 실패: \(error.localizedDescription)"
        }
    }

    private func changeRole(_ member: TeamMembership, to role: TeamRole) {
        do {
            try TeamService(context: teamContext).changeRole(member, to: role, in: team)
            reload(); syncTeam()
        } catch { errorMessage = error.localizedDescription }
    }

    /// 팀장 위임(S6) — 대상을 팀장으로, 나는 부팀장으로. 팀장만 가능.
    private func transferLeadership(to member: TeamMembership) {
        transferTarget = nil
        do {
            let service = TeamService(context: teamContext)
            try service.changeRole(member, to: .leader, in: team)
            if let me = myMembership {
                // 위임 후엔 내가 더 이상 팀장이 아니므로 manageRoles 권한 가드를 피해 직접 강등
                me.role = .coLeader
                me.permissionOverride = nil
                me.updatedAt = Date()
                try? teamContext.save()
            }
            reload(); syncTeam()
        } catch { errorMessage = error.localizedDescription }
    }

    private func removeMember(_ member: TeamMembership) {
        removeTarget = nil
        do {
            try TeamService(context: teamContext).removeMember(member, from: team)
            reload(); syncTeam()
        } catch { errorMessage = error.localizedDescription }
    }

    private func syncTeam() {
        Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
    }
}

// MARK: - Individual Permission Editor (R8)

struct MemberPermissionView: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let team: WorshipTeam
    let member: TeamMembership
    var onSaved: () -> Void = {}

    @State private var selected: TeamPermission = []
    @State private var useOverride = false

    private let allPerms: [(TeamPermission, String)] = [
        (.viewContent, "콘티 보기"),
        (.requestEdit, "수정 요청"),
        (.comment, "코멘트"),
        (.editContent, "곡/콘티 수정"),
        (.deleteContent, "곡/콘티 삭제"),
        (.manageFolders, "폴더 관리"),
        (.approveRequests, "수정요청 승인"),
        (.manageMembers, "팀원 추가/삭제")
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("개별 권한 사용", isOn: $useOverride)
                    Text(useOverride ? "역할 기본 권한 대신 아래 설정을 사용합니다." : "역할(\(member.role.displayName)) 기본 권한을 사용합니다.")
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                }
                if useOverride {
                    Section("권한") {
                        ForEach(allPerms, id: \.1) { perm, label in
                            Toggle(label, isOn: Binding(
                                get: { selected.contains(perm) },
                                set: { on in
                                    if on { selected.insert(perm) } else { selected.remove(perm) }
                                }
                            ))
                        }
                    }
                }
            }
            .navigationTitle("\(member.displayName) 권한")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("저장") { save() }.fontWeight(.semibold)
                }
            }
            .onAppear {
                if let override = member.permissionOverride {
                    useOverride = true
                    selected = override
                } else {
                    selected = member.role.defaultPermissions
                }
            }
        }
    }

    private func save() {
        do {
            try TeamService(context: teamContext).setPermissionOverride(
                member, permissions: useOverride ? selected : nil, in: team)
            onSaved()
            Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
            dismiss()
        } catch {
            dismiss()
        }
    }
}
