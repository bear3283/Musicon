//
//  SetlistAIAnalysisSheet.swift
//  Musicon
//
//  콘티 상세화면에서 표시되는 AI 분석 시트.
//  저장된 분석 결과를 먼저 표시하고, 재분석 버튼으로 최신 분석을 요청한다.
//

import SwiftUI
import SwiftData

struct SetlistAIAnalysisSheet: View {
    let setlist: Setlist
    @Bindable var viewModel: SetlistAIAnalysisViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    private var aiAvailable: Bool { AIAnalysisService.isAvailable }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if !aiAvailable {
                        aiUnavailableView
                    } else {
                        if viewModel.isAnalyzing {
                            analyzingView
                        }

                        if let report = viewModel.report {
                            SetlistAnalysisResultView(report: report)
                        } else if !viewModel.isAnalyzing {
                            emptyStateView
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("\(setlist.title) 분석")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }
                }
                if aiAvailable {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task {
                                await viewModel.analyze(setlist: setlist, modelContext: modelContext)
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
    }

    private var aiUnavailableView: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("AI 분석을 사용할 수 없습니다")
                .font(.title3)
                .fontWeight(.semibold)
            Text("Apple Intelligence가 필요합니다.\n\n지원 기기: iPhone 15 Pro / iPhone 16 이상, iPad (M1 이상)\n필요 버전: iOS 26 이상\n설정 → Apple Intelligence 활성화")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 40)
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
        let songCount = (setlist.items ?? []).count
        return VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(Color.accentColor.opacity(0.6))
            Text("콘티 AI 분석 시작")
                .font(.title3)
                .fontWeight(.semibold)
            Text("\(songCount)곡의 음악적 흐름, 조성 진행, 에너지 구성, 밴드 전체 브리핑을 AI로 분석합니다.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task {
                    await viewModel.analyze(setlist: setlist, modelContext: modelContext)
                }
            } label: {
                Label("AI 분석 시작", systemImage: "sparkles")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor.opacity(0.12))
                    .foregroundStyle(Color.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(viewModel.isAnalyzing || songCount == 0)
        }
        .padding(.top, 40)
    }
}
