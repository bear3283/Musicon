//
//  SheetMusicAnalysisViewModel.swift
//  Musicon
//
//  악보 AI 분석 파이프라인을 조율하는 ViewModel.
//  Preprocessor → VisionManager → AIAnalysisService 순서로 연결한다.
//

import UIKit

/// 악보 분석 파이프라인의 상태
enum AnalysisState: Equatable {
    case idle                        // 초기 / 대기
    case preprocessing               // CoreImage 전처리 중
    case extractingText              // Vision OCR 중
    case analyzingWithAI             // AI 분석 중
    case completed(MusicAnalysisReport) // 완료
    case failed(String)              // 실패

    static func == (lhs: AnalysisState, rhs: AnalysisState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.preprocessing, .preprocessing),
             (.extractingText, .extractingText),
             (.analyzingWithAI, .analyzingWithAI):
            return true
        case (.failed(let a), .failed(let b)):
            return a == b
        default:
            return false
        }
    }
}

/// 악보 이미지 → 디렉팅 리포트 파이프라인 ViewModel
@Observable
final class SheetMusicAnalysisViewModel {

    // MARK: - State

    var analysisState: AnalysisState = .idle

    /// 분석 완료된 리포트 (completed 상태일 때만 non-nil)
    var report: MusicAnalysisReport? {
        if case .completed(let r) = analysisState { return r }
        return nil
    }

    /// 현재 진행 중인지 여부
    var isAnalyzing: Bool {
        switch analysisState {
        case .preprocessing, .extractingText, .analyzingWithAI: return true
        default: return false
        }
    }

    /// 진행 상태 텍스트 (UI 표시용)
    var statusMessage: String {
        switch analysisState {
        case .idle:              return "악보를 선택해 주세요"
        case .preprocessing:    return "이미지 전처리 중..."
        case .extractingText:   return "악보 텍스트 인식 중..."
        case .analyzingWithAI:  return "AI가 분석 중입니다..."
        case .completed:        return "분석 완료"
        case .failed(let msg):  return "오류: \(msg)"
        }
    }

    // MARK: - Dependencies

    private let preprocessor   = SheetMusicPreprocessor()
    private let visionManager  = SheetMusicVisionManager()
    private let analysisService = AIAnalysisService()

    // MARK: - Pipeline

    /// 악보 이미지 분석 전체 파이프라인 실행
    /// - Parameter image: 사용자가 선택한 악보 UIImage
    func analyze(image: UIImage) async {
        // 1. 이미지 전처리
        analysisState = .preprocessing
        guard let preprocessed = preprocessor.preprocess(image) else {
            analysisState = .failed("이미지 전처리에 실패했습니다.")
            return
        }

        // 2. Vision OCR — 텍스트 추출
        analysisState = .extractingText
        let extractedText: String
        do {
            extractedText = try await visionManager.extractText(from: preprocessed)
        } catch {
            analysisState = .failed("텍스트 인식 실패: \(error.localizedDescription)")
            return
        }

        guard !extractedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            analysisState = .failed("악보에서 텍스트를 찾을 수 없습니다.")
            return
        }

        // 3. AI 분석 — 항상 결과 반환 (실패 시 폴백 리포트)
        analysisState = .analyzingWithAI
        let report = await analysisService.analyze(sheetMusicText: extractedText)
        analysisState = .completed(report)
    }

    func reset() {
        analysisState = .idle
    }
}
