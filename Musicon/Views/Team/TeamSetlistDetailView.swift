//
//  TeamSetlistDetailView.swift
//  Musicon
//
//  팀 콘티 상세 — 기존 SetlistDetailView를 그대로 재사용해 개인 콘티와 100% 동일한 UI로 표시.
//  TeamSetlist → 임시 Setlist(격리 in-memory) 변환 후 읽기 전용으로 띄움(곡 펼침·악보 동일).
//  편집(제목·날짜·곡 추가/삭제/순서)은 TeamSetlistEditView 시트, 편집권 없으면 수정 요청(R7).
//

import SwiftUI
import SwiftData
import UIKit

struct TeamSetlistDetailView: View {
    @Environment(\.modelContext) private var teamContext

    let setlist: TeamSetlist
    let membership: TeamMembership?

    @State private var previewSetlist: Setlist?
    @State private var pdfVM = SetlistDetailViewModel()
    @State private var showingRequest = false
    @State private var showingReorder = false
    @State private var showingEdit = false
    @State private var showingImportSuccess = false

    // 외부 링크 공유
    @State private var isSharing = false
    @State private var shareURL: URL?
    @State private var shareImage: UIImage?
    @State private var showingShare = false
    @State private var shareError: Error?

    private var canEdit: Bool { membership?.can(.editContent) ?? false }
    private var canRequest: Bool { membership?.can(.requestEdit) ?? false }

    var body: some View {
        Group {
            if let previewSetlist {
                // 기존 콘티 상세 화면을 그대로 재사용(읽기 전용) — 개인 콘티와 동일한 UI(곡 펼침·악보)
                SetlistDetailView(setlist: previewSetlist, isReadOnly: true)
                    .modelContainer(TeamModelAdapter.previewContainer)
            } else {
                Color.brandSurface.ignoresSafeArea()
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if canEdit {
                        // 제목·날짜·곡 추가/삭제/순서까지 한 화면에서
                        Button { showingEdit = true } label: {
                            Label(LocalizedString.teamSetlistEdit.localized, systemImage: "pencil")
                        }
                        Button { showingReorder = true } label: {
                            Label(LocalizedString.teamSetlistReorder.localized, systemImage: "arrow.up.arrow.down")
                        }
                    } else if canRequest {
                        Button { showingRequest = true } label: {
                            Label(LocalizedString.teamRequestAction.localized, systemImage: "exclamationmark.bubble")
                        }
                    }
                    Menu {
                        Button {
                            if let s = previewSetlist { pdfVM.exportToPDF(setlist: s, layout: .landscape2Column, modelContext: teamContext) }
                        } label: {
                            Label(PDFLayout.landscape2Column.displayName, systemImage: PDFLayout.landscape2Column.icon)
                        }
                        Button {
                            if let s = previewSetlist { pdfVM.exportToPDF(setlist: s, layout: .portrait1Column, modelContext: teamContext) }
                        } label: {
                            Label(PDFLayout.portrait1Column.displayName, systemImage: PDFLayout.portrait1Column.icon)
                        }
                    } label: {
                        Label(LocalizedString.actionExportPDF.localized, systemImage: "doc")
                    }
                    Button {
                        importToMyLibrary()
                    } label: {
                        Label(LocalizedString.teamImportSetlist.localized, systemImage: "square.and.arrow.down")
                    }
                    Button {
                        Task { await shareSetlist() }
                    } label: {
                        Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                    }
                    .disabled(isSharing)
                } label: {
                    if isSharing {
                        ProgressView()
                    } else {
                        Image(systemName: "ellipsis.circle").foregroundStyle(Color.brandAccent)
                    }
                }
            }
        }
        .sheet(isPresented: $showingEdit, onDismiss: refresh) {
            TeamSetlistEditView(setlist: setlist)
        }
        .sheet(isPresented: $showingReorder, onDismiss: refresh) {
            TeamSetlistReorderView(setlist: setlist)
        }
        .sheet(isPresented: $showingRequest) {
            TeamEditRequestView(teamID: setlist.teamID, targetType: .setlist, targetID: setlist.id, targetTitle: setlist.title)
        }
        .alert(LocalizedString.teamImportSetlistSuccessTitle.localized, isPresented: $showingImportSuccess) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.teamImportSetlistSuccessMessage.localized(setlist.title))
        }
        .sheet(isPresented: $showingShare) {
            if let shareURL {
                ShareActivityView(
                    url: shareURL,
                    title: setlist.title,
                    subtitle: LocalizedString.teamShareSubtitle.localized,
                    previewImage: shareImage,
                    onComplete: { _ in
                        showingShare = false
                        self.shareURL = nil
                    }
                )
            }
        }
        .alert(LocalizedString.teamShareError.localized, isPresented: .constant(shareError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) { shareError = nil }
        } message: {
            Text(shareError?.localizedDescription ?? "")
        }
        .sheet(isPresented: $pdfVM.showingShareSheet) {
            if let pdfURL = pdfVM.pdfURL {
                ShareSheet(items: [pdfURL])
            }
        }
        .alert(LocalizedString.alertPDFExportErrorTitle.localized, isPresented: $pdfVM.showingExportError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertPDFExportErrorMessage.localized)
        }
        .onAppear(perform: refresh)
    }

    private func refresh() {
        previewSetlist = TeamModelAdapter.previewSetlist(from: setlist)
    }

    /// 팀 콘티를 외부 링크로 공유(개인 콘티 공유와 동일 — Public DB 업로드 후 공유 시트).
    private func shareSetlist() async {
        guard let previewSetlist else { return }
        isSharing = true
        defer { isSharing = false }
        do {
            let url = try await CloudKitSharingService.shared.exportSetlistToPublic(
                setlist: previewSetlist,
                modelContext: TeamModelAdapter.previewContainer.mainContext
            )
            let sortedItems = (previewSetlist.items ?? []).sorted { $0.order < $1.order }
            let renderer = ImageRenderer(content: SetlistShareCardView(setlist: previewSetlist, sortedItems: sortedItems))
            renderer.scale = 2.0
            shareImage = renderer.uiImage
            shareURL = url
            showingShare = true
        } catch {
            shareError = error
        }
    }

    /// 팀 콘티를 내 개인 콘티 라이브러리(저장소 A)로 복제(곡 포함). 팀 콘티와 독립.
    private func importToMyLibrary() {
        let ctx = MusiconApp.sharedModelContainer.mainContext
        TeamContentService.importSetlistToPersonal(setlist, into: ctx)
        try? ctx.save()
        showingImportSuccess = true
    }
}

// MARK: - 순서 변경 시트 (권한자)

private struct TeamSetlistReorderView: View {
    @Environment(\.modelContext) private var teamContext
    @Environment(\.dismiss) private var dismiss

    let setlist: TeamSetlist
    @State private var items: [TeamSetlistItem] = []

    var body: some View {
        NavigationStack {
            List {
                ForEach(items) { item in
                    HStack(spacing: Spacing.md) {
                        Text("\(item.order + 1)")
                            .font(.labelLarge)
                            .foregroundStyle(Color.textSecondary)
                            .frame(width: 24)
                        Text(item.title).foregroundStyle(Color.textPrimary)
                        Spacer()
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(Color.textTertiary)
                    }
                }
                .onMove(perform: moveItems)
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(LocalizedString.teamSetlistReorder.localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(LocalizedString.actionCancel.localized) { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(LocalizedString.actionDone.localized) { commitReorder(); dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear {
                items = (setlist.items ?? []).sorted { $0.order < $1.order }
            }
        }
    }

    private func moveItems(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
        for (idx, item) in items.enumerated() where item.order != idx {
            item.order = idx
            item.updatedAt = Date()
        }
    }

    private func commitReorder() {
        setlist.updatedAt = Date()
        setlist.lastEditedByUserID = TeamCurrentUser.id
        // 변경 로그(R10) + 동기화
        let activity = TeamActivityService(context: teamContext)
        activity.log(teamID: setlist.teamID, targetType: .setlist, targetID: setlist.id,
                     changeType: .setlistReordered,
                     summary: TeamActivityService.setlistReorderSummary(title: setlist.title))
        try? teamContext.save()
        let all = (try? teamContext.fetch(FetchDescriptor<WorshipTeam>())) ?? []
        if let team = all.first(where: { $0.id == setlist.teamID }) {
            Task { await TeamSyncService.shared.sync(team: team, context: teamContext) }
        }
    }
}
