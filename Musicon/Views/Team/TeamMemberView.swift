//
//  TeamMemberView.swift
//  Musicon
//
//  팀원 관리 (P4, R6-R8) — 목록, 추가/삭제, 역할 변경(부팀장 임명), 개별 권한 설정.
//  팀장만 역할/권한 변경 가능. manageMembers 권한자는 추가/삭제 가능.
//

import SwiftUI
import SwiftData

struct TeamMemberView: View {
    @Environment(\.modelContext) private var teamContext

    let team: WorshipTeam

    @State private var members: [TeamMembership] = []
    @State private var showingAdd = false
    @State private var newName = ""
    @State private var errorMessage: String?
    @State private var permissionTarget: TeamMembership?

    private var myMembership: TeamMembership? {
        members.first { $0.userID == TeamCurrentUser.id }
    }
    private var canManageMembers: Bool { myMembership?.can(.manageMembers) ?? false }
    private var canManageRoles: Bool { myMembership?.can(.manageRoles) ?? false }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            List {
                ForEach(members) { member in
                    memberRow(member)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("팀원 관리")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if canManageMembers {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAdd = true } label: { Image(systemName: "person.badge.plus") }
                }
            }
        }
        .alert("팀원 추가", isPresented: $showingAdd) {
            TextField("이름", text: $newName)
            Button("취소", role: .cancel) { newName = "" }
            Button("추가") { addMember() }
        } message: {
            Text("실시간 초대는 다음 업데이트에서 제공됩니다. 지금은 이름으로 팀원을 등록합니다.")
        }
        .sheet(item: $permissionTarget) { member in
            MemberPermissionView(team: team, member: member) { reload() }
        }
        .alert("오류", isPresented: .constant(errorMessage != nil)) {
            Button("확인", role: .cancel) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
        .onAppear(perform: reload)
    }

    @ViewBuilder
    private func memberRow(_ member: TeamMembership) -> some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(member.role == .leader ? Color.brandAccent : Color.textSecondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(member.displayName).font(.cardSubtitle).foregroundStyle(Color.textPrimary)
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
                    if member.role != .leader {
                        Button(role: .destructive) { removeMember(member) } label: {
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

    private func addMember() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        newName = ""
        guard !name.isEmpty else { return }
        do {
            // P4: 로컬 등록(임시 userID). P2c CKShare에서 실제 초대로 대체.
            try TeamService(context: teamContext).addMember(
                to: team, userID: "invited-\(UUID().uuidString.prefix(8))", displayName: name)
            reload()
            syncTeam()
        } catch { errorMessage = error.localizedDescription }
    }

    private func changeRole(_ member: TeamMembership, to role: TeamRole) {
        do {
            try TeamService(context: teamContext).changeRole(member, to: role, in: team)
            reload(); syncTeam()
        } catch { errorMessage = error.localizedDescription }
    }

    private func removeMember(_ member: TeamMembership) {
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
