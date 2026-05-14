//
//  SongDetailView.swift
//  Musicon
//
//  V2 — 카드 기반 섹션 + brandSurface 배경 + 햅틱/모션 토큰 통일.
//  섹션 내부는 그대로 두고 컨테이너만 V2 트리트먼트.
//

import SwiftUI
import SwiftData
import CloudKit

struct SongDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let song: Song

    @State private var isEditing = false
    @State private var showingShareActivity = false
    @State private var shareURLToPresent: URL?
    @State private var isCreatingShare = false
    @State private var sharingError: Error?
    @State private var showChordPreview = false

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()

            GeometryReader { outerGeometry in
                ScrollView {
                    if DeviceType.isIPad {
                        detailLayout(screenHeight: outerGeometry.size.height, isIPad: true)
                    } else {
                        detailLayout(screenHeight: outerGeometry.size.height, isIPad: false)
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .overlay(alignment: .center) {
            if showChordPreview {
                FloatingChordPreviewView(
                    isPresented: $showChordPreview,
                    initialRoot: song.key ?? "C"
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(DeviceType.isIPad ? .inline : .large)
        .tint(.brandAccent)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    // 코드 미리듣기 버튼
                    Button {
                        withAnimation(MusiconMotion.sheet) {
                            showChordPreview.toggle()
                        }
                    } label: {
                        Image(systemName: "pianokeys")
                            .symbolEffect(.bounce, value: showChordPreview)
                    }
                    .foregroundStyle(showChordPreview ? Color.brandAccent : Color.brandAccent.opacity(0.6))
                    .accessibilityLabel(LocalizedString.chordPreviewTitle.localized)
                    .sensoryFeedback(MusiconHaptic.lightImpact, trigger: showChordPreview)

                    // CloudKit 공유 버튼
                    Button {
                        Task { await createOrPresentShare() }
                    } label: {
                        if isCreatingShare {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Label(LocalizedString.actionShare.localized, systemImage: "square.and.arrow.up")
                                .labelStyle(.iconOnly)
                        }
                    }
                    .disabled(isCreatingShare)
                    .foregroundStyle(Color.brandAccent)
                    .accessibilityLabel(LocalizedString.a11ySongShareCloudKit.localized)
                    .accessibilityHint(LocalizedString.a11ySongShareCloudKitHint.localized)
                    .sensoryFeedback(MusiconHaptic.impact, trigger: showingShareActivity)

                    // 편집 버튼
                    Button {
                        withAnimation(MusiconMotion.transition) {
                            isEditing.toggle()
                        }
                    } label: {
                        if isEditing {
                            Text(LocalizedString.actionDone.localized)
                                .fontWeight(.semibold)
                        } else {
                            Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
                                .labelStyle(.iconOnly)
                        }
                    }
                    .foregroundStyle(Color.brandAccent)
                    .accessibilityLabel(isEditing ? LocalizedString.actionDone.localized : LocalizedString.actionEdit.localized)
                    .accessibilityHint(isEditing ? LocalizedString.a11ySongEditHintEnabled.localized : LocalizedString.a11ySongEditHintDisabled.localized)
                    .sensoryFeedback(MusiconHaptic.selection, trigger: isEditing)
                }
            }
        }
        .sheet(isPresented: $showingShareActivity) {
            if let shareURL = shareURLToPresent {
                ShareActivityView(
                    url: shareURL,
                    title: song.title,
                    subtitle: "Musicon에서 공유됨",
                    onComplete: { _ in
                        showingShareActivity = false
                        shareURLToPresent = nil
                    }
                )
            }
        }
        .alert("공유 오류", isPresented: .constant(sharingError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                sharingError = nil
            }
        } message: {
            if let error = sharingError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(error.localizedDescription)
                    if let recoverySuggestion = (error as? CloudKitSharingService.SharingError)?.recoverySuggestion {
                        Text(recoverySuggestion)
                            .font(.caption)
                    }
                }
            }
        }
    }

    // MARK: - Sharing

    @MainActor
    private func createOrPresentShare() async {
        isCreatingShare = true
        defer { isCreatingShare = false }

        do {
            let shareURL = try await CloudKitSharingService.shared.exportSongToPublic(song: song, modelContext: modelContext)
            shareURLToPresent = shareURL
            showingShareActivity = true
        } catch {
            sharingError = error
        }
    }

    // MARK: - Layout (V2 카드 섹션)

    @ViewBuilder
    private func detailLayout(screenHeight: CGFloat, isIPad: Bool) -> some View {
        let outerPadding: CGFloat = isIPad ? Spacing.xxl : Spacing.md
        let sheetHeight: CGFloat = isIPad ? 720 : 520

        VStack(alignment: .leading, spacing: Spacing.md) {
            v2Card {
                SongInfoSection(song: song, isEditing: $isEditing)
            }

            v2Card {
                SongStructureSection(song: song, isEditing: $isEditing)
            }

            v2Card {
                SheetMusicSection(song: song, availableHeight: sheetHeight)
            }
        }
        .padding(outerPadding)
    }

    /// V2 섹션 카드 컨테이너 — 흰 배경 + ambient shadow
    @ViewBuilder
    private func v2Card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.large))
            .ambientShadow(intensity: 0.7)
    }
}

#Preview {
    NavigationStack {
        SongDetailView(song: Song(
            title: "Amazing Grace",
            tempo: 120,
            key: "C",
            timeSignature: "4/4"
        ))
    }
    .modelContainer(for: Song.self, inMemory: true)
}
