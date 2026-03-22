//
//  GeminiNetworkClient.swift
//  Musicon
//
//  Gemini 2.0 Flash API와 통신하는 네트워크 클라이언트.
//  멀티모달(이미지 + 텍스트) 및 텍스트 전용 POST 요청을 처리하고
//  JSON 응답을 GeminiDirectingReport / SetlistAnalysisReport로 파싱해 반환한다.
//

import Foundation

final class GeminiNetworkClient {

    // MARK: - Prompt

    /// 베테랑 밴드 마스터 시스템 프롬프트
    /// 환각(Hallucination) 방지 지침과 한국어 JSON 출력 규격을 포함한다.
    private static let directingPrompt = """
    너는 20년 경력의 베테랑 밴드 마스터야. 함께 제공된 악보 이미지를 시각적으로 분석해서 밴드 멤버들이 합주할 때 바로 써먹을 수 있는 실전 '디렉팅 리포트'를 JSON 형식으로 작성해.

    반드시 지켜야 할 사항:
    1. 제공된 데이터는 오직 악보 이미지뿐이야. 멜로디의 미세한 박자나 특정 악기의 정확한 섹션 리듬, 도돌이표 같은 진행 기호 정보는 알 수 없으니, 이를 마치 아는 것처럼 환각(Hallucination) 현상을 일으켜 지어내지 마.
    2. 대신 이미지에서 인식한 코드 진행과 가사의 분위기를 결합하여, 음악가로서 할 수 있는 합리적이고 세련된 스타일 제안에 집중해.
    3. 모든 설명은 한국어로 작성하고, 출력은 오로지 부가 설명 없는 순수한 JSON 형식으로만 응답해.

    밴드 디렉팅 작성 기준 (band_directing):
    - 각 파트마다 반드시 3~5개의 항목을 작성해.
    - 각 항목은 "어느 구간에서, 어떻게, 왜" 구조로 구체적으로 서술해. (예: "후렴 진입 전 필인으로 에너지를 끌어올리되, 오버킬 없이 스네어 두 박으로 마무리할 것")
    - 단순 감성 묘사("따뜻하게 연주")보다는 실전 테크닉 포인트("패드를 sus4 보이싱으로 유지하다가 해결음에서 maj7으로 풀어줄 것")를 우선해.
    - 보컬 파트는 호흡·발음·다이나믹 중 최소 두 가지를 포함해.

    출력 JSON 규격:
    {
      "song_summary": {
        "title": "곡 제목 또는 '미상'",
        "key": "조성 (예: G major)",
        "style_hint": "스타일 힌트 — 한 문장 (예: 서정적인 찬양 발라드)"
      },
      "harmonic_analysis": {
        "progression_feel": "코드 진행 전반적 느낌 — 2~3문장",
        "special_moments": [
          { "chord_location": "위치 설명 (예: 브릿지 3~4마디)", "reason": "이유 설명 — 이 코드가 왜 중요한지 구체적으로" }
        ]
      },
      "band_directing": {
        "drums":  ["드럼 구체 디렉팅 1", "드럼 구체 디렉팅 2", "드럼 구체 디렉팅 3"],
        "bass":   ["베이스 구체 디렉팅 1", "베이스 구체 디렉팅 2", "베이스 구체 디렉팅 3"],
        "keys":   ["건반 구체 디렉팅 1", "건반 구체 디렉팅 2", "건반 구체 디렉팅 3"],
        "guitar": ["기타 구체 디렉팅 1", "기타 구체 디렉팅 2", "기타 구체 디렉팅 3"],
        "vocals": ["보컬 구체 디렉팅 1", "보컬 구체 디렉팅 2", "보컬 구체 디렉팅 3"]
      }
    }
    """

    // MARK: - Setlist Prompt

    /// 콘티 전체 분석 프롬프트 (텍스트 전용 — 이미지 없이 메타데이터만 사용)
    private static let setlistPrompt = """
    너는 20년 경력의 베테랑 밴드 마스터이자 음악 이론 전문가야.
    입력된 콘티(곡 목록과 각 곡의 정보)를 분석해서 아래 JSON 규격으로만 답해.
    절대로 부가 설명, 인사말, 마크다운 코드 블록(```json)을 붙이지 마.
    오직 { 로 시작하고 } 로 끝나는 순수한 JSON만 출력해.

    각 섹션별 작성 기준:

    [setlist_overview] — 개요는 간결하게 작성해. 각 필드 1~2문장.

    [song_analyses] — 곡별 분석은 실질적인 정보를 담아야 해.
    - role: 이 콘티 전체 흐름에서 해당 곡이 어떤 음악적 역할을 하는지 구체적으로 설명해.
    - transition_note: 다음 곡과의 연결 포인트를 지휘자 입장에서 구체적으로 기술해. 빠르기 변화·조성 관계·드럼 필인 타이밍·리더 큐 타이밍 등 실전 조언을 담아.

    [flow_analysis] — 흐름 분석은 밴드가 곡 배치를 이해하는 데 도움이 되어야 해.
    - energy_curve: 각 곡을 거치며 에너지가 어떻게 변화하는지 곡 제목을 직접 언급하며 서술해.
    - key_transitions: 조성 전환이 매끄러운 구간과 주의가 필요한 구간을 모두 짚어.
    - climax: 절정이 어느 곡의 어느 시점에서 일어나는지, 그 이유를 설명해.
    - suggestions: 현재 곡 순서의 강점과 보완점을 솔직하게 2~3가지 제안해.

    [band_briefing] — 가장 상세하게 작성해야 하는 섹션이야.
    - 각 파트(drums, bass, keys, guitar, vocals)마다 이 콘티 전체를 연주할 때 필요한 핵심 포인트를 3~5문장으로 서술해.
    - 단순 감성 묘사 대신 실전 테크닉을 기술해. 콘티 내 특정 곡이나 구간을 직접 언급해.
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

    // MARK: - Public API

    /// 악보 이미지의 Base64 문자열을 Gemini API로 전송해 디렉팅 리포트를 반환한다.
    ///
    /// - Parameter base64Image: `UIImage.geminiBase64()`로 생성한 압축 이미지 문자열
    /// - Returns: 파싱된 `GeminiDirectingReport`
    /// - Throws: `GeminiError` 또는 네트워크 에러
    func analyze(base64Image: String) async throws -> GeminiDirectingReport {
        let request  = try buildRequest(base64Image: base64Image)
        let rawJSON  = try await performRequest(request)
        let jsonStr  = try extractJSON(from: rawJSON)
        return try decodeReport(from: jsonStr)
    }

    /// 콘티 메타데이터 텍스트를 Gemini API로 전송해 콘티 분석 리포트를 반환한다.
    ///
    /// - Parameter setlistText: 콘티 제목 + 곡 목록 메타데이터 (이미지 불필요)
    /// - Returns: 파싱된 `SetlistAnalysisReport`
    /// - Throws: `GeminiError` 또는 네트워크 에러
    func analyzeSetlist(setlistText: String) async throws -> SetlistAnalysisReport {
        let fullPrompt = """
        \(Self.setlistPrompt)

        --- 콘티 정보 시작 ---
        \(setlistText)
        --- 콘티 정보 끝 ---
        """
        let request = try buildTextRequest(prompt: fullPrompt)
        let rawJSON = try await performRequest(request)
        let jsonStr = try extractJSON(from: rawJSON)
        guard let data = jsonStr.data(using: .utf8) else { throw GeminiError.decodingFailed }
        return try JSONDecoder().decode(SetlistAnalysisReport.self, from: data)
    }

    // MARK: - Request Builder

    private func buildRequest(base64Image: String) throws -> URLRequest {
        guard let url = GeminiConfig.endpointURL else {
            throw GeminiError.invalidEndpoint
        }

        // 멀티모달 페이로드 구성 (텍스트 프롬프트 + 이미지)
        let payload: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": Self.directingPrompt],
                    ["inline_data": [
                        "mime_type": "image/jpeg",
                        "data": base64Image
                    ]]
                ]
            ]]
        ]

        var request        = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody   = try JSONSerialization.data(withJSONObject: payload)
        return request
    }

    /// 텍스트 전용 요청 (이미지 없이 프롬프트만 전송)
    private func buildTextRequest(prompt: String) throws -> URLRequest {
        guard let url = GeminiConfig.endpointURL else {
            throw GeminiError.invalidEndpoint
        }
        let payload: [String: Any] = [
            "contents": [[
                "parts": [["text": prompt]]
            ]]
        ]
        var request        = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody   = try JSONSerialization.data(withJSONObject: payload)
        return request
    }

    // MARK: - Network

    private func performRequest(_ request: URLRequest) async throws -> String {
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiError.invalidResponse
        }
        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode == 429 {
                throw GeminiError.rateLimitExceeded
            }
            let body = String(data: data, encoding: .utf8) ?? ""
            throw GeminiError.httpError(httpResponse.statusCode, body)
        }

        // Gemini 응답에서 텍스트 내용 추출
        // 구조: candidates[0].content.parts[0].text
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let content    = candidates.first?["content"] as? [String: Any],
              let parts      = content["parts"] as? [[String: Any]],
              let text       = parts.first?["text"] as? String else {
            throw GeminiError.unexpectedStructure
        }

        return text
    }

    // MARK: - Safe JSON Parsing

    /// 응답 문자열에서 `{...}` 블록만 추출한다.
    /// 모델이 마크다운 코드 블록이나 설명을 덧붙이는 경우를 방어한다.
    private func extractJSON(from response: String) throws -> String {
        guard let start = response.firstIndex(of: "{"),
              let end   = response.lastIndex(of: "}") else {
            throw GeminiError.jsonExtractionFailed(response)
        }
        return String(response[start...end])
    }

    private func decodeReport(from jsonString: String) throws -> GeminiDirectingReport {
        guard let data = jsonString.data(using: .utf8) else {
            throw GeminiError.decodingFailed
        }
        return try JSONDecoder().decode(GeminiDirectingReport.self, from: data)
    }

    // MARK: - Errors

    enum GeminiError: LocalizedError {
        case invalidEndpoint
        case invalidResponse
        case rateLimitExceeded
        case httpError(Int, String)
        case unexpectedStructure
        case jsonExtractionFailed(String)
        case decodingFailed
        case imageCompressionFailed

        var errorDescription: String? {
            switch self {
            case .invalidEndpoint:
                return "Gemini API 엔드포인트 URL이 유효하지 않습니다."
            case .invalidResponse:
                return "서버 응답을 처리할 수 없습니다."
            case .rateLimitExceeded:
                return "AI 분석 요청 한도를 초과했습니다.\n잠시 후 다시 시도해주세요. (무료 티어: 분당 15회)"
            case .httpError(let code, let body):
                return "HTTP 오류 \(code): \(body.prefix(200))"
            case .unexpectedStructure:
                return "Gemini 응답 구조가 예상과 다릅니다."
            case .jsonExtractionFailed(let raw):
                return "응답에서 JSON을 찾을 수 없습니다. 응답: \(raw.prefix(100))"
            case .decodingFailed:
                return "JSON 디코딩에 실패했습니다."
            case .imageCompressionFailed:
                return "이미지 압축에 실패했습니다."
            }
        }
    }
}
