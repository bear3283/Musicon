//
//  TeamDetailView.swift
//  Musicon
//
//  찬양팀 상세 (P1 최소 골격) — 팀 정보 + 초대코드 + 멤버 목록 + 삭제.
//  곡/콘티 브라우저(P3), 폴더(P3), 팀원 관리(P4), 활동 피드(P5)는 후속 단계에서 확장.
//

import SwiftUI
import SwiftData
import CloudKit

struct TeamDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let team: WorshipTeam

    @State private var members: [TeamMembership] = []
    @State private var showingDeleteConfirm = false
    @State private var showingLeaveConfirm = false
    @State private var errorMessage: String?

    // P2c 공유
    @State private var activeShare: CKShare?
    @State private var showingShareSheet = false
    @State private var isPreparingShare = false

    // 팀에서 사용할 내 이름 설정/변경
    @State private var showingNameEditor = false
    @State private var nameInput = ""

    // 공유 진단(우측상단 … 메뉴에서 진입)
    @State private var showingDiagnostics = false

    private var myMembership: TeamMembership? {
        if let direct = members.first(where: { $0.userID == TeamCurrentUser.id }) {
            return direct
        }
        // 견고성: 내가 소유(비공유)한 팀에서 신원 드리프트(iCloud 재로그인·계정 재인증·계정 전환)로
        // userID 매칭이 깨져도 자기 팀에서 락아웃되지 않도록 리더 멤버십을 내 것으로 간주(읽기 전용).
        // 공유받은 팀(isSharedWithMe)에서는 폴백하지 않음 — 참가자의 자기 팀장 승격 방지.
        // 실제 userID 치유는 확정된 cloudID를 가진 bootstrap의 migrateUserID가 담당(오염 전파 방지).
        if !team.isSharedWithMe {
            return members.first { $0.role == .leader }
        }
        return nil
    }

    private var isLeader: Bool {
        myMembership?.role == .leader
    }

    /// 팀 소유자(팀장) 표시 이름 — 공유받은 팀에서 "누가 공유했는지" 표시(S8).
    private var ownerName: String? {
        members.first { $0.role == .leader }?.displayName
    }

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            ScrollView {
                VStack(spacing: Spacing.lg) {
                    identityRow
                    myNameCard
                    menuSection
                    membersSection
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
                .accessibilityLabel(LocalizedString.teamSync.localized)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    // 공유 진단(누가 수락했는지·동기화 상태) — 모든 팀원 접근
                    Button {
                        showingDiagnostics = true
                    } label: {
                        Label(LocalizedString.teamDiagnostics.localized, systemImage: "stethoscope")
                    }
                    if team.isSharedWithMe {
                        Divider()
                        // 공유받은 팀: 나가기(로컬 제거 + 동기화 토큰 정리)
                        Button(role: .destructive) {
                            showingLeaveConfirm = true
                        } label: {
                            Label(LocalizedString.teamLeave.localized, systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    } else if isLeader {
                        Divider()
                        // 내가 만든 팀: 삭제
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Label(LocalizedString.teamDelete.localized, systemImage: "trash")
                        }
                    }
                    #if DEBUG
                        // S13: CloudKit Dev 스키마에 TeamEditRequest 타입을 생성하기 위한 1회용.
                        // 팀장 혼자선 수정요청 UI가 안 떠서, 더미 요청을 만들어 동기화 → 스키마 시딩.
                        Divider()
                        Button {
                            seedEditRequestForSchema()
                        } label: {
                            Label("[DEBUG] 수정요청 스키마 시딩", systemImage: "ladybug")
                        }
                        #endif
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
        }
        .onAppear {
            loadMembers()
            maybePromptForName()
        }
        .confirmationDialog(LocalizedString.teamDeleteConfirmTitle.localized, isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button(LocalizedString.actionDelete.localized, role: .destructive) { deleteTeam() }
            Button(LocalizedString.actionCancel.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.teamDeleteConfirmMessage.localized)
        }
        .confirmationDialog(LocalizedString.teamLeaveConfirmTitle.localized, isPresented: $showingLeaveConfirm, titleVisibility: .visible) {
            Button(LocalizedString.teamLeaveAction.localized, role: .destructive) { leaveTeam() }
            Button(LocalizedString.actionCancel.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.teamLeaveConfirmMessage.localized)
        }
        .alert(LocalizedString.errorTitle.localized, isPresented: .constant(errorMessage != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .sheet(isPresented: $showingShareSheet) {
            if let share = activeShare {
                TeamShareSheet(share: share, container: TeamSyncService.shared.container, teamName: team.name)
            }
        }
        .sheet(isPresented: $showingNameEditor) {
            myNameEditorSheet
        }
        .navigationDestination(isPresented: $showingDiagnostics) {
            TeamShareDiagnosticsView(team: team)
        }
    }

    // MARK: - My Name Editor

    private var myNameEditorSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(LocalizedString.teamMyNameField.localized, text: $nameInput)
                        .textInputAutocapitalization(.never)
                } header: {
                    Text(LocalizedString.teamMyNameHeader.localized)
                } footer: {
                    Text(LocalizedString.teamMyNameFooter.localized)
                }
            }
            .navigationTitle(LocalizedString.teamMyNameTitle.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(LocalizedString.actionCancel.localized) { showingNameEditor = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(LocalizedString.teamMyNameSave.localized) { saveMyName() }
                        .disabled(nameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.height(220)])
    }

    // MARK: - Sharing (P2c)

    private func prepareAndPresentShare() async {
        isPreparingShare = true
        defer { isPreparingShare = false }
        do {
            let share = try await TeamSyncService.shared.ensureShare(for: team, context: modelContext)
            activeShare = share
            showingShareSheet = true
        } catch {
            errorMessage = LocalizedString.teamInvitePrepareFailed.localized(error.localizedDescription)
        }
    }

    // MARK: - Identity Row (로고+팀이름+내역할  |  초대/공유받음)

    private var identityRow: some View {
        HStack(spacing: Spacing.md) {
            // 블록 A: 팀 정체성
            HStack(spacing: Spacing.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: CornerRadius.medium)
                        .fill(Color(hex: team.colorHex))
                        .frame(width: 52, height: 52)
                    Image(systemName: team.iconName)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(team.name)
                        .font(.cardTitle)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                    if let role = myMembership?.role {
                        Text(LocalizedString.teamMyRole.localized(role.displayName))
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)
                    }
                }
            }
            Spacer(minLength: Spacing.sm)
            // 블록 B: 초대(팀장) / 공유받음(참가자)
            inviteOrSharedBlock
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: CornerRadius.large)
                .fill(Color.surfaceCard)
        )
    }

    @ViewBuilder
    private var inviteOrSharedBlock: some View {
        if team.isSharedWithMe {
            VStack(spacing: 4) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.brandAccent)
                Text(LocalizedString.teamSharedWithMe.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
                if let owner = ownerName {
                    Text(LocalizedString.teamOwnerName.localized(owner))
                        .font(.labelMedium)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                }
            }
            .frame(minWidth: 60)
        } else if isLeader {
            Button {
                Task { await prepareAndPresentShare() }
            } label: {
                VStack(spacing: 4) {
                    if isPreparingShare {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 20))
                    }
                    Text((isPreparingShare ? LocalizedString.teamPreparing : LocalizedString.teamInvite).localized)
                        .font(.labelMedium)
                }
                .foregroundStyle(.white)
                .padding(.vertical, Spacing.sm)
                .padding(.horizontal, Spacing.md)
                .background(RoundedRectangle(cornerRadius: CornerRadius.medium).fill(Color.brandAccent))
            }
            .disabled(isPreparingShare)
            .accessibilityLabel(LocalizedString.teamInviteA11y.localized)
        } else {
            VStack(spacing: 4) {
                Image(systemName: "person.2")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.textSecondary)
                Text(LocalizedString.teamMembers.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(minWidth: 60)
        }
    }

    // MARK: - My Name (팀에서 사용할 내 이름)

    @ViewBuilder
    private var myNameCard: some View {
        if let me = myMembership {
            Button {
                nameInput = me.displayName
                showingNameEditor = true
            } label: {
                HStack(spacing: Spacing.md) {
                    Image(systemName: "person.text.rectangle")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.brandAccent)
                        .frame(width: 32)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(LocalizedString.teamMyNameLabel.localized)
                            .font(.labelMedium)
                            .foregroundStyle(Color.textSecondary)
                        Text(me.displayName.isEmpty ? LocalizedString.teamMyNameSet.localized : me.displayName)
                            .font(.cardTitle)
                            .foregroundStyle(Color.textPrimary)
                    }
                    Spacer()
                    Image(systemName: "pencil")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.textSecondary)
                }
                .padding(Spacing.md)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: CornerRadius.large)
                        .fill(Color.surfaceCard)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Members

    private var membersSection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(LocalizedString.teamMembersCount.localized(members.count))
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

    // MARK: - Menu (자료실/활동/팀원/요청)

    private var menuSection: some View {
        VStack(spacing: Spacing.sm) {
            NavigationLink {
                TeamContentBrowserView(teamID: team.id, membership: myMembership)
            } label: {
                menuRow("tray.full", LocalizedString.teamMenuLibrary.localized, LocalizedString.teamMenuLibrarySubtitle.localized)
            }
            NavigationLink {
                TeamActivityFeedView(teamID: team.id)
            } label: {
                menuRow("bell.badge", LocalizedString.teamMenuActivity.localized, LocalizedString.teamMenuActivitySubtitle.localized)
            }
            NavigationLink {
                TeamMemberView(team: team)
            } label: {
                menuRow("person.2", LocalizedString.teamMenuMembers.localized, LocalizedString.teamMenuMembersSubtitle.localized)
            }
            if myMembership?.can(.approveRequests) ?? false {
                NavigationLink {
                    TeamRequestInboxView(teamID: team.id)
                } label: {
                    menuRow("exclamationmark.bubble", LocalizedString.teamMenuRequests.localized, LocalizedString.teamMenuRequestsSubtitle.localized)
                }
            }
        }
    }

    private func menuRow(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(Color.brandAccent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.cardTitle).foregroundStyle(Color.textPrimary)
                Text(subtitle).font(.labelMedium).foregroundStyle(Color.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.textSecondary)
        }
        .padding(Spacing.md)
        .background(RoundedRectangle(cornerRadius: CornerRadius.large).fill(Color.surfaceCard))
    }

    // MARK: - Actions

    private func loadMembers() {
        do {
            members = try TeamService(context: modelContext).fetchMembers(of: team)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 팀에서 사용할 내 이름 저장 → 로컬 반영 후 CloudKit에 push(다른 팀원에게 표시).
    private func saveMyName() {
        let trimmed = nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let me = myMembership else { showingNameEditor = false; return }
        me.displayName = trimmed
        me.updatedAt = Date()
        try? modelContext.save()
        UserDefaults.standard.set(true, forKey: nameSetKey)
        showingNameEditor = false
        loadMembers()
        Task { await TeamSyncService.shared.sync(team: team, context: modelContext) }
    }

    /// 공유받은 팀에 처음 들어왔고 아직 이름을 정한 적 없으면 이름 설정 시트를 1회 자동 표시.
    private func maybePromptForName() {
        guard team.isSharedWithMe,
              !UserDefaults.standard.bool(forKey: nameSetKey),
              let me = myMembership else { return }
        UserDefaults.standard.set(true, forKey: nameSetKey)  // 자동 표시는 한 번만
        nameInput = me.displayName
        showingNameEditor = true
    }

    private var nameSetKey: String { "teamMyNameSet.\(team.id.uuidString)" }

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

    /// 공유받은 팀 나가기 — 로컬에서만 제거(존은 소유자 것이라 건드리지 않음). 재초대 시 재참여 가능.
    private func leaveTeam() {
        let ctx = modelContext
        let leaving = team
        Task {
            await TeamSyncService.shared.leaveSharedTeam(leaving, context: ctx)
            await MainActor.run { dismiss() }
        }
    }

    #if DEBUG
    /// S13: 더미 TeamEditRequest 1건 생성 + 동기화 → CloudKit Dev에 TeamEditRequest 타입 시딩.
    /// CloudKit Console에서 타입 확인 후 Production 추가 배포용. 배포 후엔 이 더미를 삭제해도 됨.
    private func seedEditRequestForSchema() {
        let activity = TeamActivityService(context: modelContext)
        activity.createRequest(
            teamID: team.id,
            targetType: .song,
            targetID: UUID(),
            message: "[스키마 시딩용 더미 요청] 배포 후 삭제 가능"
        )
        try? activity.save()
        errorMessage = "수정요청 더미 1건 생성·동기화했습니다. CloudKit Console(Development)에서 TeamEditRequest 타입을 확인한 뒤 Production에 추가 배포하세요."
        Task { await TeamSyncService.shared.sync(team: team, context: modelContext) }
    }
    #endif
}
