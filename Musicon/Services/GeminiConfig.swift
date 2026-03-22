//
//  GeminiConfig.swift
//  Musicon
//
//  Gemini API 설정 및 응답 데이터 모델 정의.
//  GeminiNetworkClient가 이 파일의 타입에만 의존하도록 역할을 분리한다.
//

import Foundation

// MARK: - API Configuration

/// Gemini API 접속 설정
struct GeminiConfig {
    static let apiKey   = "AIzaSyCi4D-qjihDLFj5s5iQMJkmrY6w03FjoeU"
    static let modelID  = "gemini-flash-latest"
    static let baseURL  = "https://generativelanguage.googleapis.com/v1beta/models"

    /// 완성된 엔드포인트 URL
    static var endpointURL: URL? {
        URL(string: "\(baseURL)/\(modelID):generateContent?key=\(apiKey)")
    }
}

// MARK: - Response Data Models

/// Gemini 디렉팅 리포트 최상위 모델
struct GeminiDirectingReport: Codable {
    let songSummary:      GeminiSongSummary
    let harmonicAnalysis: GeminiHarmonicAnalysis
    let bandDirecting:    GeminiBandDirecting

    enum CodingKeys: String, CodingKey {
        case songSummary      = "song_summary"
        case harmonicAnalysis = "harmonic_analysis"
        case bandDirecting    = "band_directing"
    }
}

/// 곡 기본 요약
struct GeminiSongSummary: Codable {
    let title:     String  // 곡 제목 또는 "미상"
    let key:       String  // 조성 (예: "G major")
    let styleHint: String  // 스타일 힌트 (예: "서정적인 찬양 발라드")

    enum CodingKeys: String, CodingKey {
        case title, key
        case styleHint = "style_hint"
    }
}

/// 화성 분석
struct GeminiHarmonicAnalysis: Codable {
    let progressionFeel: String               // 코드 진행 전반적 느낌
    let specialMoments:  [GeminiSpecialMoment] // 주목할 화성 포인트 목록

    enum CodingKeys: String, CodingKey {
        case progressionFeel = "progression_feel"
        case specialMoments  = "special_moments"
    }
}

/// 주목할 특별 화음
struct GeminiSpecialMoment: Codable {
    let chordLocation: String  // 위치 설명 (예: "2절 브릿지 마지막")
    let reason:        String  // 이유 설명

    enum CodingKeys: String, CodingKey {
        case chordLocation = "chord_location"
        case reason
    }
}

/// 밴드 파트별 디렉팅
struct GeminiBandDirecting: Codable {
    let drums:  [String]  // 드럼 디렉팅 포인트 목록
    let bass:   [String]  // 베이스 디렉팅 포인트 목록
    let keys:   [String]  // 건반 디렉팅 포인트 목록
    let guitar: [String]  // 기타 디렉팅 포인트 목록
    let vocals: [String]  // 보컬 디렉팅 포인트 목록
}

// MARK: - Fallback

extension GeminiDirectingReport {
    /// API 호출 실패 시 반환하는 폴백 리포트
    static func fallback(reason: String) -> GeminiDirectingReport {
        GeminiDirectingReport(
            songSummary: GeminiSongSummary(
                title: "분석 불가",
                key: "-",
                styleHint: "-"
            ),
            harmonicAnalysis: GeminiHarmonicAnalysis(
                progressionFeel: "분석 실패",
                specialMoments: []
            ),
            bandDirecting: GeminiBandDirecting(
                drums:  ["분석 결과 없음 — \(reason)"],
                bass:   ["분석 결과 없음"],
                keys:   ["분석 결과 없음"],
                guitar: ["분석 결과 없음"],
                vocals: ["분석 결과 없음"]
            )
        )
    }
}
