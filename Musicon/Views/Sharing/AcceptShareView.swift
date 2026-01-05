//
//  AcceptShareView.swift
//  Musicon
//
//  Created by Claude Code on 2026-01-05.
//  Accept CloudKit share invitations
//

import SwiftUI
import SwiftData
import CloudKit

struct AcceptShareView: View {
    let metadata: CKShare.Metadata

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var isAccepting = false
    @State private var error: Error?
    @State private var showingError = false
    @State private var acceptSuccess = false

    private var shareType: String {
        switch metadata.rootRecordID.recordName {
        case let name where name.contains("Song"):
            return "곡"
        case let name where name.contains("Setlist"):
            return "콘티"
        default:
            return "항목"
        }
    }

    private var senderName: String {
        metadata.ownerIdentity.nameComponents?.formatted() ?? "다른 사용자"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                // 공유 아이콘
                Image(systemName: "square.and.arrow.down")
                    .font(.system(size: 60))
                    .foregroundStyle(Color.accentGold)
                    .padding(.bottom, 8)

                // 제목
                Text("\(shareType) 공유 초대")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.textPrimary)

                // 설명
                VStack(spacing: 12) {
                    Text("\(senderName)님이 \(shareType)을 공유했습니다")
                        .font(.body)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)

                    if let shareTitle = metadata.share.value(forKey: CKShare.SystemFieldKey.title) as? String {
                        Text("\"\(shareTitle)\"")
                            .font(.headline)
                            .foregroundStyle(Color.textPrimary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                .padding(.horizontal)

                Spacer()

                // 버튼
                VStack(spacing: 12) {
                    // 수락 버튼
                    Button {
                        Task {
                            await acceptShare()
                        }
                    } label: {
                        if isAccepting {
                            HStack {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(.white)
                                Text("수락 중...")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentGold)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                        } else {
                            Text("수락")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.accentGold)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                        }
                    }
                    .disabled(isAccepting)

                    // 거절 버튼
                    Button {
                        dismiss()
                    } label: {
                        Text("거절")
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .foregroundStyle(Color.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                    }
                    .disabled(isAccepting)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
            .navigationTitle("공유 초대")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(Color.textSecondary)
                    }
                    .disabled(isAccepting)
                }
            }
            .alert("공유 수락 실패", isPresented: $showingError) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                    showingError = false
                    error = nil
                }
            } message: {
                if let error = error {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(error.localizedDescription)

                        if let recoverySuggestion = (error as? CloudKitSharingService.SharingError)?.recoverySuggestion {
                            Text(recoverySuggestion)
                                .font(.caption)
                        }
                    }
                }
            }
            .alert("공유 수락 완료", isPresented: $acceptSuccess) {
                Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("\(shareType)이(가) 성공적으로 추가되었습니다")
            }
        }
    }

    @MainActor
    private func acceptShare() async {
        print("📥 Accepting share from \(senderName)...")
        isAccepting = true

        do {
            try await CloudKitSharingService.shared.acceptShare(metadata, modelContext: modelContext)
            print("✅ Share accepted successfully")
            isAccepting = false
            acceptSuccess = true
        } catch {
            print("❌ Failed to accept share: \(error.localizedDescription)")
            self.error = error
            isAccepting = false
            showingError = true
        }
    }
}

// Preview unavailable - CKShare.Metadata cannot be initialized directly
// Metadata is provided by CloudKit when accepting share invitations
