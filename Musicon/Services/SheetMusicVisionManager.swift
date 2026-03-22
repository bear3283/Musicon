//
//  SheetMusicVisionManager.swift
//  Musicon
//
//  Vision 프레임워크를 사용해 악보 이미지에서 텍스트를 추출하는 클래스.
//  음악 코드(Bdim7, Fmaj7 등)의 자동 교정을 비활성화해 오인식을 방지한다.
//

import UIKit
import Vision

/// 전처리된 악보 이미지에서 텍스트(코드명, 가사)를 인식해 문자열로 반환한다.
///
/// 핵심 설정:
/// - `recognitionLevel = .accurate` — 속도보다 정확도 우선
/// - `usesLanguageCorrection = false` — 코드명 자동 수정 방지 (Bdim7 → "Blind" 등 오변환 차단)
/// - 지원 언어: 한국어(가사), 영어(코드명·영문 지시어)
final class SheetMusicVisionManager {

    // MARK: - Public API

    /// 악보 이미지에서 텍스트를 추출한다.
    /// - Parameter image: 전처리된 UIImage (`SheetMusicPreprocessor` 출력 권장)
    /// - Returns: 인식된 텍스트 전체를 줄바꿈(`\n`)으로 연결한 String
    /// - Throws: `VisionError` 또는 Vision 프레임워크 에러
    func extractText(from image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw VisionError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = makeTextRequest { result in
                continuation.resume(with: result)
            }

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Private

    /// `VNRecognizeTextRequest` 생성 및 설정
    private func makeTextRequest(completion: @escaping (Result<String, Error>) -> Void) -> VNRecognizeTextRequest {
        let request = VNRecognizeTextRequest { request, error in
            if let error {
                completion(.failure(error))
                return
            }

            guard let observations = request.results as? [VNRecognizedTextObservation] else {
                completion(.success(""))
                return
            }

            // 각 인식 결과에서 신뢰도 최상위 후보 텍스트를 추출해 줄바꿈으로 연결
            let text = observations
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")

            completion(.success(text))
        }

        // ✅ 정확도 우선 모드 (속도보다 인식률)
        request.recognitionLevel = .accurate

        // ✅ 언어 자동 교정 비활성화 — Bdim7, Fmaj7 같은 코드명 오변환 방지
        request.usesLanguageCorrection = false

        // ✅ 콘티곰 지원 언어 — 한국어(가사), 영어(코드명·지시어)
        // 스페인어·포르투갈어 악보를 사용하는 경우 "es-ES", "pt-BR" 추가 가능
        request.recognitionLanguages = ["ko-KR", "en-US"]

        return request
    }

    // MARK: - Errors

    enum VisionError: LocalizedError {
        case invalidImage

        var errorDescription: String? {
            switch self {
            case .invalidImage:
                return "CGImage로 변환할 수 없는 이미지입니다."
            }
        }
    }
}
