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
#if canImport(FoundationModels)
import FoundationModels
#endif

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

    // MARK: - Availability

    /// Apple Intelligence 사용 가능 여부 (런타임 체크)
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        guard #available(iOS 26.0, *) else { return false }
        return SystemLanguageModel.default.availability == .available
        #else
        return false
        #endif
    }

    // MARK: - Text Generation (Apple Intelligence)

    /// Apple 온디바이스 AI로 텍스트를 생성한다.
    /// iOS 26.0+ / Apple Intelligence 지원 기기에서만 실행 가능.
    private func generateText(prompt: String) async throws -> String {
        #if canImport(FoundationModels)
        guard #available(iOS 26.0, *) else {
            throw AnalysisError.intelligenceUnavailable
        }

        let model = SystemLanguageModel.default
        guard model.availability == .available else {
            throw AnalysisError.intelligenceUnavailable
        }

        let session = LanguageModelSession(model: model)
        let response = try await session.respond(to: prompt)
        return response.content
        #else
        throw AnalysisError.intelligenceUnavailable
        #endif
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

// MARK: - Setlist Analysis Models

/// 콘티 전체 AI 분석 결과
struct SetlistAnalysisReport: Codable {
    let setlistOverview: SetlistOverview
    let songAnalyses: [SongBriefAnalysis]
    let flowAnalysis: FlowAnalysis
    let bandBriefing: BandBriefing

    enum CodingKeys: String, CodingKey {
        case setlistOverview  = "setlist_overview"
        case songAnalyses     = "song_analyses"
        case flowAnalysis     = "flow_analysis"
        case bandBriefing     = "band_briefing"
    }
}

/// 콘티 전반 요약
struct SetlistOverview: Codable {
    let theme: String        // 콘티의 전반적인 테마/분위기
    let totalDuration: String // 예상 총 소요 시간
    let keyProgression: String // 조성 흐름
    let dynamicArc: String   // 강약 구성 (도입→절정→마무리)

    enum CodingKeys: String, CodingKey {
        case theme
        case totalDuration  = "total_duration"
        case keyProgression = "key_progression"
        case dynamicArc     = "dynamic_arc"
    }
}

/// 곡별 간략 분석 (콘티 내)
struct SongBriefAnalysis: Codable {
    let order: Int
    let title: String
    let keyAndTempo: String   // 조성 + 빠르기
    let role: String          // 이 콘티에서의 역할 (예: 오프닝, 절정, 마무리)
    let transitionNote: String // 다음 곡으로의 전환 포인트

    enum CodingKeys: String, CodingKey {
        case order, title, role
        case keyAndTempo    = "key_and_tempo"
        case transitionNote = "transition_note"
    }
}

/// 콘티 흐름 분석
struct FlowAnalysis: Codable {
    let energyCurve: String    // 에너지 흐름 서술
    let keyTransitions: String // 조성 전환 포인트
    let climax: String         // 절정 시점 및 이유
    let suggestions: String    // 흐름 개선 제안

    enum CodingKeys: String, CodingKey {
        case energyCurve    = "energy_curve"
        case keyTransitions = "key_transitions"
        case climax, suggestions
    }
}

/// 밴드 전체 브리핑 (콘티 기준)
struct BandBriefing: Codable {
    let drums: String
    let bass: String
    let keys: String
    let guitar: String
    let vocals: String
    let general: String // 전체 팀 공통 주의사항
}

// MARK: - Setlist Analysis Service Extension

extension AIAnalysisService {

    /// 콘티 전체 분석 시스템 프롬프트
    private static let setlistSystemPrompt = """
    너는 20년 경력의 베테랑 밴드 마스터이자 음악 이론 전문가야.
    입력된 콘티(곡 목록과 각 곡의 정보)를 분석해서 아래 JSON 규격으로만 답해.
    절대로 부가 설명, 인사말, 마크다운 코드 블록(```json)을 붙이지 마.
    오직 { 로 시작하고 } 로 끝나는 순수한 JSON만 출력해.

    각 섹션별 작성 기준:

    [setlist_overview] — 개요는 간결하게 작성해. 각 필드 1~2문장.

    [song_analyses] — 곡별 분석은 실질적인 정보를 담아야 해.
    - role: 이 콘티 전체 흐름에서 해당 곡이 어떤 음악적 역할을 하는지 구체적으로 설명해 (예: "긴장감이 누적된 절정 구간의 해소 역할, 반음 하강 조성이 감성을 정점으로 끌어올림").
    - transition_note: 다음 곡과의 연결 포인트를 지휘자 입장에서 구체적으로 기술해. 빠르기 변화·조성 관계·드럼 필인 타이밍·리더 큐 타이밍 등 실전 조언을 담아.

    [flow_analysis] — 흐름 분석은 밴드가 곡 배치를 이해하는 데 도움이 되어야 해.
    - energy_curve: 각 곡을 거치며 에너지가 어떻게 변화하는지 구체적으로 서술해. 곡 제목을 직접 언급하며 흐름을 설명해.
    - key_transitions: 조성 전환이 매끄러운 구간과 주의가 필요한 구간을 모두 짚어.
    - climax: 절정이 어느 곡의 어느 시점에서 일어나는지, 그 이유를 설명해.
    - suggestions: 현재 곡 순서의 강점과 보완점을 솔직하게 2~3가지 제안해.

    [band_briefing] — 가장 상세하게 작성해야 하는 섹션이야.
    - 각 파트(drums, bass, keys, guitar, vocals)마다 이 콘티 전체를 연주할 때 필요한 핵심 포인트를 3~5문장으로 서술해.
    - 단순 감성 묘사("따뜻하게") 대신 실전 테크닉("후렴 이후 드롭다운 구간에서 하이햇을 8분 패턴으로 줄여 다음 곡 진입 준비")을 기술해.
    - 콘티 내 특정 곡이나 구간을 직접 언급해서 밴드원이 어느 부분에서 무엇을 해야 하는지 알 수 있게 해.
    - general: 전체 팀이 이 콘티에서 공통으로 주의해야 할 사항을 2~3문장으로 정리해.

    출력 JSON 규격:
    {
      "setlist_overview": {
        "theme": "콘티 전반 테마/분위기 — 1~2문장",
        "total_duration": "예상 소요 시간 (예: 약 45분)",
        "key_progression": "조성 흐름 (예: G → C → E♭)",
        "dynamic_arc": "강약 구성 — 1~2문장"
      },
      "song_analyses": [
        {
          "order": 1,
          "title": "곡 제목",
          "key_and_tempo": "조성 + 빠르기 (예: G major, ♩=120)",
          "role": "이 콘티에서의 음악적 역할 — 구체적으로",
          "transition_note": "다음 곡으로의 전환 실전 조언"
        }
      ],
      "flow_analysis": {
        "energy_curve": "곡별 에너지 변화 흐름 — 곡 제목을 직접 언급하며 서술",
        "key_transitions": "조성 전환 매끄러움/주의 구간 모두 포함",
        "climax": "절정 시점, 곡명, 이유를 명확히",
        "suggestions": "현재 흐름의 강점과 보완점 2~3가지"
      },
      "band_briefing": {
        "drums": "드럼 전체 브리핑 — 3~5문장, 구체적 테크닉 포인트 포함",
        "bass": "베이스 전체 브리핑 — 3~5문장, 구체적 테크닉 포인트 포함",
        "keys": "건반 전체 브리핑 — 3~5문장, 구체적 테크닉 포인트 포함",
        "guitar": "기타 전체 브리핑 — 3~5문장, 구체적 테크닉 포인트 포함",
        "vocals": "보컬 전체 브리핑 — 3~5문장, 호흡·발음·다이나믹 포함",
        "general": "전체 팀 공통 주의사항 — 2~3문장"
      }
    }
    """

    /// 콘티를 분석해 `SetlistAnalysisReport`를 반환한다.
    /// - Parameter setlistText: 콘티 제목 + 곡 목록 메타데이터 텍스트
    /// - Returns: 분석 결과 리포트 (AI 실패 시 폴백 반환)
    func analyzeSetlist(setlistText: String) async -> SetlistAnalysisReport {
        let prompt = """
        \(Self.setlistSystemPrompt)

        --- 콘티 정보 시작 ---
        \(setlistText)
        --- 콘티 정보 끝 ---
        """

        do {
            let rawResponse = try await generateText(prompt: prompt)
            let jsonString  = try extractJSON(from: rawResponse)
            guard let data = jsonString.data(using: .utf8) else {
                throw AnalysisError.decodingFailed
            }
            return try JSONDecoder().decode(SetlistAnalysisReport.self, from: data)
        } catch {
            return SetlistAnalysisReport.fallback(reason: error.localizedDescription)
        }
    }
}

// MARK: - Setlist Fallback Report

extension SetlistAnalysisReport {
    static func fallback(reason: String) -> SetlistAnalysisReport {
        SetlistAnalysisReport(
            setlistOverview: SetlistOverview(
                theme: "분석 불가",
                totalDuration: "-",
                keyProgression: "-",
                dynamicArc: "-"
            ),
            songAnalyses: [],
            flowAnalysis: FlowAnalysis(
                energyCurve: "분석 실패",
                keyTransitions: "-",
                climax: "-",
                suggestions: "온디바이스 AI를 사용할 수 없어 분석하지 못했습니다.\n사유: \(reason)"
            ),
            bandBriefing: BandBriefing(
                drums: "분석 결과 없음",
                bass: "분석 결과 없음",
                keys: "분석 결과 없음",
                guitar: "분석 결과 없음",
                vocals: "분석 결과 없음",
                general: "분석 결과 없음"
            )
        )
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
