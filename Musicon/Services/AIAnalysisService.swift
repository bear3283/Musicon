//
//  AIAnalysisService.swift
//  Musicon
//
//  Vision에서 추출된 악보 텍스트를 Apple 온디바이스 AI로 분석하고
//  밴드 디렉팅 리포트(MusicAnalysisReport)를 반환하는 서비스.
//
//  ⚠️ Apple Intelligence (FoundationModels) 요구사항:
//     - iOS 18.1 이상
//     - Apple Intelligence 지원 기기 (iPhone 15 Pro / iPhone 16 이상, iPad M1 이상)
//     - 기기 설정 > Apple Intelligence 활성화 필요
//

import Foundation

// FoundationModels는 Apple Intelligence 지원 기기에서만 import 가능
// Xcode 16+ / iOS 18.1+ SDK 필요
// import FoundationModels  // ← 실제 빌드 시 주석 해제

// MARK: - Data Models

/// AI 분석 결과 전체 리포트
struct MusicAnalysisReport: Codable {
    let songSummary: SongSummary
    let harmonicAnalysis: HarmonicAnalysis
    let bandDirecting: BandDirecting

    enum CodingKeys: String, CodingKey {
        case songSummary      = "song_summary"
        case harmonicAnalysis = "harmonic_analysis"
        case bandDirecting    = "band_directing"
    }
}

/// 곡 기본 정보 요약
struct SongSummary: Codable {
    let title: String
    let key: String
    let tempo: String
    let timeSignature: String
    let genre: String
    let mood: String

    enum CodingKeys: String, CodingKey {
        case title, key, tempo, genre, mood
        case timeSignature = "time_signature"
    }
}

/// 화성(코드) 분석 결과
struct HarmonicAnalysis: Codable {
    let chordProgression: String   // 주요 코드 진행 (예: "I - IV - V - I")
    let keyChanges: [String]       // 전조 발생 위치
    let notableChords: [String]    // 주목할 코드 (예: ["Bdim7", "Fmaj7#11"])
    let harmonicSummary: String    // 전반적인 화성 특징 서술

    enum CodingKeys: String, CodingKey {
        case chordProgression = "chord_progression"
        case keyChanges       = "key_changes"
        case notableChords    = "notable_chords"
        case harmonicSummary  = "harmonic_summary"
    }
}

/// 밴드 파트별 디렉팅 가이드
struct BandDirecting: Codable {
    let drums: String    // 드럼 — 리듬 패턴, 다이나믹
    let bass: String     // 베이스 — 루트 진행, 그루브
    let keys: String     // 건반 — 보이싱, 패드/솔로 역할
    let guitar: String   // 기타 — 스트로크 패턴, 이펙트
    let vocals: String   // 보컬 — 멜로디 라인, 호흡, 가사 포인트
}

// MARK: - Service

/// 악보 텍스트를 Apple 온디바이스 AI로 분석해 밴드 디렉팅 리포트를 생성한다.
final class AIAnalysisService {

    // MARK: - Prompt

    /// LLM에게 보내는 시스템 프롬프트.
    /// "오직 JSON만 출력" 제약을 강하게 명시해 마크다운 래핑·인사말을 차단한다.
    private static let systemPrompt = """
    너는 15년 경력의 베테랑 밴드 마스터이자 음악 이론 전문가야.
    입력된 악보 텍스트를 분석해서 아래 JSON 규격으로만 답해.
    절대로 부가 설명, 인사말, 마크다운 코드 블록(```json)을 붙이지 마.
    오직 { 로 시작하고 } 로 끝나는 순수한 JSON만 출력해.

    출력 JSON 규격:
    {
      "song_summary": {
        "title": "곡 제목 또는 '미상'",
        "key": "조성 (예: C major, A minor)",
        "tempo": "빠르기 표시 (예: ♩=120 또는 Moderato)",
        "time_signature": "박자 (예: 4/4)",
        "genre": "장르 (예: 찬양, 발라드, 록)",
        "mood": "분위기 (예: 경쾌하고 밝은, 장엄하고 웅장한)"
      },
      "harmonic_analysis": {
        "chord_progression": "주요 코드 진행",
        "key_changes": ["전조 발생 위치 또는 빈 배열"],
        "notable_chords": ["주목할 코드들"],
        "harmonic_summary": "화성 전반 설명"
      },
      "band_directing": {
        "drums": "드럼 디렉팅",
        "bass": "베이스 디렉팅",
        "keys": "건반 디렉팅",
        "guitar": "기타 디렉팅",
        "vocals": "보컬 디렉팅"
      }
    }
    """

    // MARK: - Public API

    /// 악보 텍스트를 분석해 `MusicAnalysisReport`를 반환한다.
    /// - Parameter sheetMusicText: Vision OCR로 추출된 악보 텍스트
    /// - Returns: 분석 결과 리포트 (AI 실패 시 폴백 리포트 반환)
    func analyze(sheetMusicText: String) async -> MusicAnalysisReport {
        let prompt = buildPrompt(for: sheetMusicText)

        do {
            let rawResponse = try await generateText(prompt: prompt)
            let jsonString  = try extractJSON(from: rawResponse)
            return try decodeReport(from: jsonString)
        } catch {
            // AI 사용 불가 또는 파싱 실패 → 폴백 리포트
            return MusicAnalysisReport.fallback(reason: error.localizedDescription)
        }
    }

    // MARK: - Text Generation (Apple Intelligence)

    /// Apple 온디바이스 AI로 텍스트를 생성한다.
    ///
    /// iOS 18.1+ / Apple Intelligence 지원 기기에서만 실행 가능.
    /// 지원하지 않는 환경에서는 `AnalysisError.intelligenceUnavailable`를 throw한다.
    ///
    /// 실제 FoundationModels API (Xcode 16+ 빌드 시 아래 주석 해제):
    /// ```swift
    /// import FoundationModels
    ///
    /// let session = LanguageModelSession()
    /// let response = try await session.respond(to: prompt)
    /// return response.content
    /// ```
    private func generateText(prompt: String) async throws -> String {
        // ── Apple Intelligence 가용성 체크 ──────────────────────────────
        // guard #available(iOS 18.1, *) else {
        //     throw AnalysisError.intelligenceUnavailable
        // }
        //
        // let model = SystemLanguageModel.default
        // guard model.availability == .available else {
        //     throw AnalysisError.intelligenceUnavailable
        // }
        //
        // let session = LanguageModelSession(model: model)
        // let response = try await session.respond(to: prompt)
        // return response.content
        // ────────────────────────────────────────────────────────────────

        // TODO: FoundationModels import 후 위 코드 주석 해제 및 이 줄 삭제
        throw AnalysisError.intelligenceUnavailable
    }

    // MARK: - Prompt Builder

    private func buildPrompt(for text: String) -> String {
        """
        \(Self.systemPrompt)

        --- 악보 텍스트 시작 ---
        \(text)
        --- 악보 텍스트 끝 ---
        """
    }

    // MARK: - Safe JSON Parsing

    /// 응답 문자열에서 `{...}` 블록만 추출한다.
    ///
    /// 온디바이스 모델은 종종 아래처럼 불필요한 래핑을 추가한다:
    /// ```
    /// 안녕하세요! 분석 결과입니다:
    /// ```json
    /// { "song_summary": ... }
    /// ```
    /// ```
    /// 정규식으로 첫 `{`부터 마지막 `}`까지만 잘라낸다.
    private func extractJSON(from response: String) throws -> String {
        // 첫 번째 { 위치와 마지막 } 위치를 찾아 그 사이 문자열을 반환
        guard let startIndex = response.firstIndex(of: "{"),
              let endIndex   = response.lastIndex(of: "}") else {
            throw AnalysisError.jsonExtractionFailed(response)
        }

        let jsonSubstring = response[startIndex...endIndex]

        // 추출된 부분이 유효한 JSON인지 1차 검증
        guard !jsonSubstring.isEmpty else {
            throw AnalysisError.jsonExtractionFailed(response)
        }

        return String(jsonSubstring)
    }

    /// JSON 문자열을 `MusicAnalysisReport`로 디코딩한다.
    private func decodeReport(from jsonString: String) throws -> MusicAnalysisReport {
        guard let data = jsonString.data(using: .utf8) else {
            throw AnalysisError.decodingFailed
        }
        return try JSONDecoder().decode(MusicAnalysisReport.self, from: data)
    }

    // MARK: - Errors

    enum AnalysisError: LocalizedError {
        case intelligenceUnavailable
        case jsonExtractionFailed(String)
        case decodingFailed

        var errorDescription: String? {
            switch self {
            case .intelligenceUnavailable:
                return "Apple Intelligence를 사용할 수 없습니다. iOS 18.1 이상 + Apple Intelligence 지원 기기가 필요합니다."
            case .jsonExtractionFailed(let raw):
                return "AI 응답에서 JSON을 추출하지 못했습니다. 응답: \(raw.prefix(100))..."
            case .decodingFailed:
                return "JSON 디코딩에 실패했습니다."
            }
        }
    }
}

// MARK: - Fallback Report

extension MusicAnalysisReport {
    /// AI 분석 실패 시 반환하는 기본값 리포트
    static func fallback(reason: String) -> MusicAnalysisReport {
        MusicAnalysisReport(
            songSummary: SongSummary(
                title: "분석 불가",
                key: "-",
                tempo: "-",
                timeSignature: "-",
                genre: "-",
                mood: "-"
            ),
            harmonicAnalysis: HarmonicAnalysis(
                chordProgression: "분석 실패",
                keyChanges: [],
                notableChords: [],
                harmonicSummary: "온디바이스 AI를 사용할 수 없어 분석하지 못했습니다.\n사유: \(reason)"
            ),
            bandDirecting: BandDirecting(
                drums:  "분석 결과 없음",
                bass:   "분석 결과 없음",
                keys:   "분석 결과 없음",
                guitar: "분석 결과 없음",
                vocals: "분석 결과 없음"
            )
        )
    }
}
