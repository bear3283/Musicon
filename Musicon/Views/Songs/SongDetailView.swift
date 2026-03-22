//
//  SongDetailView.swift
//  Musicon
//
//  Created by bear on 10/12/25.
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
    @AppStorage("aiLabEnabled") private var aiLabEnabled: Bool = false
    @State private var showingAIAnalysis = false
    @State private var songAIViewModel = SongAIAnalysisViewModel()

    var body: some View {
        GeometryReader { outerGeometry in
            ScrollView {
                if DeviceType.isIPad {
                    // iPad: 2단 레이아웃
                    iPadLayout(screenHeight: outerGeometry.size.height)
                } else {
                    // iPhone: 세로 레이아웃
                    iPhoneLayout(screenHeight: outerGeometry.size.height)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(DeviceType.isIPad ? .inline : .large)
        .tint(.accentGold)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    // AI 분석 버튼 (AI 실험실 활성화 시에만 표시)
                    if aiLabEnabled {
                        Button {
                            songAIViewModel.loadSavedReport(from: song)
                            showingAIAnalysis = true
                        } label: {
                            Label("AI 분석", systemImage: "sparkles")
                                .labelStyle(.iconOnly)
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel("AI 분석")
                        .accessibilityHint("곡의 음악적 분석을 AI로 수행합니다")
                    }

                    // CloudKit 공유 버튼
                    Button {
                        Task {
                            await createOrPresentShare()
                        }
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
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.a11ySongShareCloudKit.localized)
                    .accessibilityHint(LocalizedString.a11ySongShareCloudKitHint.localized)

                    // 편집 버튼
                    Button {
                        isEditing.toggle()
                    } label: {
                        if isEditing {
                            Text(LocalizedString.actionDone.localized)
                                .fontWeight(.semibold)
                        } else {
                            Label(LocalizedString.actionEdit.localized, systemImage: "pencil")
                                .labelStyle(.iconOnly)
                        }
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(isEditing ? LocalizedString.actionDone.localized : LocalizedString.actionEdit.localized)
                    .accessibilityHint(isEditing ? LocalizedString.a11ySongEditHintEnabled.localized : LocalizedString.a11ySongEditHintDisabled.localized)
                }
            }
        }
        .sheet(isPresented: $showingShareActivity) {
            if let shareURL = shareURLToPresent {
                ShareActivityView(
                    url: shareURL,
                    title: song.title,
                    subtitle: "Musicon에서 공유됨",
                    onComplete: { completed in
                        showingShareActivity = false
                        shareURLToPresent = nil
                    }
                )
            }
        }
        .sheet(isPresented: $showingAIAnalysis) {
            SongAIAnalysisSheet(song: song, viewModel: songAIViewModel)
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

    // MARK: - Sharing Methods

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

    @ViewBuilder
    private func iPhoneLayout(screenHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // 곡 정보 섹션
            SongInfoSection(song: song, isEditing: $isEditing)

            Divider()

            // 곡 구조 섹션
            SongStructureSection(song: song, isEditing: $isEditing)

            Divider()

            // 악보 섹션
            SheetMusicSection(song: song, availableHeight: 520)
        }
        .padding()
    }

    @ViewBuilder
    private func iPadLayout(screenHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            // 곡 정보 섹션 (전체 너비)
            SongInfoSection(song: song, isEditing: $isEditing)

            Divider()

            // 곡 구조 섹션 (전체 너비)
            SongStructureSection(song: song, isEditing: $isEditing)

            Divider()

            // 악보 섹션 (전체 너비 - 크게 표시)
            SheetMusicSection(song: song, availableHeight: 720)
        }
        .padding(Spacing.xxl)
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
