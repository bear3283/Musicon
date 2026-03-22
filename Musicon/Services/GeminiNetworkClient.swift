//
//  GeminiNetworkClient.swift
//  Musicon
//
//  Gemini 1.5 Flash API와 통신하는 네트워크 클라이언트.
//  멀티모달(이미지 + 텍스트 프롬프트) POST 요청을 보내고
//  JSON 응답을 GeminiDirectingReport로 파싱해 반환한다.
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

    // MARK: - Network

    private func performRequest(_ request: URLRequest) async throws -> String {
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeminiError.invalidResponse
        }
        guard httpResponse.statusCode == 200 else {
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
