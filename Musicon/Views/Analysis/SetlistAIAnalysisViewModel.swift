//
//  SetlistAIAnalysisViewModel.swift
//  Musicon
//
//  콘티 상세화면의 AI 분석 파이프라인 ViewModel.
//  콘티 내 전체 곡 메타데이터 → GeminiNetworkClient.analyzeSetlist() → setlist.aiAnalysisJSON 저장
//  Gemini 2.0 Flash API 기반 — 모든 기기에서 인터넷 연결만 있으면 동작한다.
//

import Foundation
import SwiftData

/// 콘티 AI 분석 상태
enum SetlistAnalysisState: Equatable {
    case idle
    case analyzing
    case completed(SetlistAnalysisReport)
    case failed(String)

    static func == (lhs: SetlistAnalysisState, rhs: SetlistAnalysisState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.analyzing, .analyzing): return true
        case (.failed(let a), .failed(let b)): return a == b
        default: return false
        }
    }
}

@Observable
final class SetlistAIAnalysisViewModel {

    // MARK: - State

    var state: SetlistAnalysisState = .idle
    var statusMessage: String = ""

    var isAnalyzing: Bool { state == .analyzing }

    var report: SetlistAnalysisReport? {
        if case .completed(let r) = state { return r }
        return nil
    }

    // MARK: - Dependencies

    private let geminiClient = GeminiNetworkClient()

    // MARK: - Public API

    /// 콘티를 분석하고 결과를 setlist.aiAnalysisJSON에 저장한다.
    func analyze(setlist: Setlist, modelContext: ModelContext) async {
        state = .analyzing
        statusMessage = "콘티 정보 수집 중..."

        let inputText = buildSetlistText(setlist: setlist)

        statusMessage = "AI가 분석 중입니다..."
        do {
            let report = try await geminiClient.analyzeSetlist(setlistText: inputText)

            if let jsonString = encodeReport(report) {
                setlist.aiAnalysisJSON = jsonString
                setlist.updatedAt = Date()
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
    func loadSavedReport(from setlist: Setlist) {
        guard let json = setlist.aiAnalysisJSON,
              let data = json.data(using: .utf8),
              let report = try? JSONDecoder().decode(SetlistAnalysisReport.self, from: data) else {
            return
        }
        state = .completed(report)
    }

    func reset() {
        state = .idle
        statusMessage = ""
    }

    // MARK: - Private Helpers

    private func buildSetlistText(setlist: Setlist) -> String {
        var lines: [String] = ["콘티 제목: \(setlist.title)"]

        if let date = setlist.performanceDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            lines.append("공연 날짜: \(formatter.string(from: date))")
        }

        if let notes = setlist.notes, !notes.isEmpty {
            lines.append("콘티 메모: \(notes)")
        }

        let items = (setlist.items ?? []).sorted { $0.order < $1.order }
        lines.append("\n총 \(items.count)곡 구성:\n")

        for item in items {
            var songLine = "\(item.order + 1). \(item.title.isEmpty ? "제목 없음" : item.title)"
            var details: [String] = []
            if let key   = item.key            { details.append("조성: \(key)") }
            if let tempo = item.tempo          { details.append("♩=\(tempo)") }
            if let time  = item.timeSignature  { details.append("박자: \(time)") }
            if !details.isEmpty {
                songLine += " (\(details.joined(separator: ", ")))"
            }
            // 섹션 구조 (원곡 참조가 있을 때)
            if let sections = item.originalSong?.sections, !sections.isEmpty {
                let sectionNames = sections.sorted { $0.order < $1.order }.map { $0.displayLabel }
                songLine += "\n   섹션: \(sectionNames.joined(separator: " → "))"
            }
            if let notes = item.notes, !notes.isEmpty {
                songLine += "\n   메모: \(notes)"
            }
            lines.append(songLine)
        }

        return lines.joined(separator: "\n")
    }

    private func encodeReport(_ report: SetlistAnalysisReport) -> String? {
        guard let data = try? JSONEncoder().encode(report) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
