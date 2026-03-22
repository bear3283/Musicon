//
//  UIImage+GeminiCompression.swift
//  Musicon
//
//  Gemini API 전송용 이미지 압축 Extension.
//  악보의 코드·가사 인식률을 유지하면서 입력 토큰 비용을 최소화한다.
//
//  처리 순서:
//  1. 긴 쪽 기준으로 maxDimension 이내로 리사이징
//  2. JPEG quality 0.55 로 압축
//  3. Base64 String 반환 (Gemini inline_data 페이로드용)
//

import UIKit

extension UIImage {

    /// Gemini API 전송용 Base64 인코딩 압축 이미지를 반환한다.
    ///
    /// - Parameter maxDimension: 리사이징 기준 최대 픽셀 (기본값 1280px)
    /// - Returns: Base64 인코딩된 JPEG 문자열. 변환 실패 시 nil.
    func geminiBase64(maxDimension: CGFloat = 1280) -> String? {
        let resized = resizedForGemini(maxDimension: maxDimension)
        guard let jpegData = resized.jpegData(compressionQuality: 0.55) else { return nil }
        return jpegData.base64EncodedString()
    }

    // MARK: - Private

    /// 긴 쪽을 maxDimension 이내로 비율 유지 리사이징
    private func resizedForGemini(maxDimension: CGFloat) -> UIImage {
        let longSide = max(size.width, size.height)

        // 이미 충분히 작으면 그대로 반환
        guard longSide > maxDimension else { return self }

        let scale = maxDimension / longSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
