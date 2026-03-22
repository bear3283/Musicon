//
//  SongAIAnalysisSheet.swift
//  Musicon
//
//  곡 상세화면에서 표시되는 AI 분석 시트.
//  저장된 분석 결과를 먼저 표시하고, 재분석 버튼으로 최신 분석을 요청한다.
//  Gemini API 기반 — 모든 기기에서 인터넷 연결만 있으면 동작한다.
//

import SwiftUI
import SwiftData

struct SongAIAnalysisSheet: View {
    let song: Song
    @Bindable var viewModel: SongAIAnalysisViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if viewModel.isAnalyzing {
                        analyzingView
                    }

                    if let report = viewModel.report {
                        GeminiResultView(report: report)
                    } else if case .failed(let msg) = viewModel.state {
                        errorView(message: msg)
                    } else if !viewModel.isAnalyzing {
                        emptyStateView
                    }
                }
                .padding()
            }
            .navigationTitle("\(song.title) 분석")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await viewModel.analyze(song: song, modelContext: modelContext)
                        }
                    } label: {
                        if viewModel.report == nil {
                            Label("분석 시작", systemImage: "sparkles")
                        } else {
                            Image(systemName: "sparkles")
                        }
                    }
                    .disabled(viewModel.isAnalyzing)
                }
            }
        }
    }

    private var analyzingView: some View {
        VStack(spacing: 12) {
            ProgressView().scaleEffect(1.2)
            Text(viewModel.statusMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(Color.accentColor.opacity(0.6))
            Text("AI 분석 시작")
                .font(.title3)
                .fontWeight(.semibold)
            Text("악보 이미지를 AI로 분석해\n조성, 화성 진행, 밴드 파트별 디렉팅 가이드를 제공합니다.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if song.sheetMusicImages.isEmpty {
                Label("악보 이미지를 먼저 추가해주세요", systemImage: "photo.badge.plus")
                    .font(.subheadline)
                    .foregroundStyle(.orange)
            } else {
                Button {
                    Task {
                        await viewModel.analyze(song: song, modelContext: modelContext)
                    }
                } label: {
                    Label("AI 분석 시작", systemImage: "sparkles")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor.opacity(0.12))
                        .foregroundStyle(Color.accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(viewModel.isAnalyzing)
            }
        }
        .padding(.top, 40)
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text("분석 실패")
                .font(.title3)
                .fontWeight(.semibold)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task {
                    await viewModel.analyze(song: song, modelContext: modelContext)
                }
            } label: {
                Label("다시 시도", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor.opacity(0.12))
                    .foregroundStyle(Color.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(viewModel.isAnalyzing)
        }
        .padding(.top, 40)
    }
}
