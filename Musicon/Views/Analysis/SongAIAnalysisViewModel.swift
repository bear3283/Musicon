//
//  SongAIAnalysisViewModel.swift
//  Musicon
//
//  곡 상세화면의 AI 분석 파이프라인 ViewModel.
//  악보 이미지 압축 → Gemini API 전송 → GeminiDirectingReport 수신 → song.aiAnalysisJSON 저장
//

import UIKit
import SwiftData

/// 곡 AI 분석 상태
enum SongAnalysisState: Equatable {
    case idle
    case analyzing
    case completed(GeminiDirectingReport)
    case failed(String)

    static func == (lhs: SongAnalysisState, rhs: SongAnalysisState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.analyzing, .analyzing): return true
        case (.failed(let a), .failed(let b)):          return a == b
        default:                                        return false
        }
    }
}

@Observable
final class SongAIAnalysisViewModel {

    // MARK: - State

    var state: SongAnalysisState = .idle
    var statusMessage: String = ""

    var isAnalyzing: Bool { state == .analyzing }

    var report: GeminiDirectingReport? {
        if case .completed(let r) = state { return r }
        return nil
    }

    // MARK: - Dependencies

    private let geminiClient = GeminiNetworkClient()

    // MARK: - Public API

    /// 곡의 악보 이미지를 Gemini API로 분석하고 결과를 song.aiAnalysisJSON에 저장한다.
    ///
    /// - Parameters:
    ///   - song: 분석할 Song (악보 이미지 포함)
    ///   - modelContext: SwiftData 저장 컨텍스트
    func analyze(song: Song, modelContext: ModelContext) async {
        state = .analyzing
        statusMessage = "악보 이미지 준비 중..."

        // 1. 악보 이미지가 없으면 메타데이터만으로 진행 (이미지 없이 텍스트 프롬프트)
        guard let firstImageData = song.sheetMusicImages.first,
              let image = UIImage(data: firstImageData) else {
            state = .failed("악보 이미지가 없습니다. 악보를 먼저 추가해주세요.")
            statusMessage = "이미지 없음"
            return
        }

        // 2. 이미지 압축 → Base64 변환
        statusMessage = "이미지 압축 중..."
        guard let base64 = image.geminiBase64() else {
            state = .failed("이미지 압축에 실패했습니다.")
            statusMessage = "압축 실패"
            return
        }

        // 3. Gemini API 호출
        statusMessage = "AI가 악보를 분석 중입니다..."
        do {
            let report = try await geminiClient.analyze(base64Image: base64)

            // 4. 결과 저장
            if let jsonString = encodeReport(report) {
                song.aiAnalysisJSON = jsonString
                song.updatedAt = Date()
                try? modelContext.save()
            }

            state = .completed(report)
            statusMessage = "분석 완료"

        } catch {
            state = .failed(error.localizedDescription)
            statusMessage = "분석 실패"
        }
    }

    /// 저장된 JSON이 있으면 로드한다.
    func loadSavedReport(from song: Song) {
        guard let json   = song.aiAnalysisJSON,
              let data   = json.data(using: .utf8),
              let report = try? JSONDecoder().decode(GeminiDirectingReport.self, from: data) else {
            return
        }
        state = .completed(report)
    }

    func reset() {
        state = .idle
        statusMessage = ""
    }

    // MARK: - Private

    private func encodeReport(_ report: GeminiDirectingReport) -> String? {
        guard let data = try? JSONEncoder().encode(report) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
