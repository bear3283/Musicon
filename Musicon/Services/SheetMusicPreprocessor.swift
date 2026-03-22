//
//  SheetMusicPreprocessor.swift
//  Musicon
//
//  Vision OCR 인식률을 높이기 위한 악보 이미지 전처리 클래스.
//  CoreImage 파이프라인: Grayscale → Gaussian Blur → 고대비 Binarization
//

import UIKit
import CoreImage

/// 악보 이미지를 Vision OCR에 최적화된 흑백 고대비 이미지로 변환한다.
///
/// 처리 순서:
/// 1. Grayscale 변환 — 컬러 노이즈 제거
/// 2. Gaussian Blur — 종이 질감·스캔 노이즈 완화
/// 3. Contrast 강화 — 음표·코드·가사를 선명하게, 배경을 하얗게
final class SheetMusicPreprocessor {

    private let context = CIContext()

    // MARK: - Public API

    /// 악보 이미지를 전처리하여 OCR에 최적화된 이미지를 반환한다.
    /// - Parameter image: 원본 악보 UIImage
    /// - Returns: 전처리된 UIImage, 실패 시 nil
    func preprocess(_ image: UIImage) -> UIImage? {
        guard let ciImage = CIImage(image: image) else { return nil }

        let processed = ciImage
            |> toGrayscale
            |> applyGaussianBlur
            |> enhanceContrast

        guard let outputImage = processed,
              let cgImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }

    // MARK: - Pipeline Steps

    /// 1단계: 흑백(Grayscale) 변환
    /// CIColorControls의 채도(saturation)를 0으로 설정해 색 정보를 제거한다.
    private func toGrayscale(_ image: CIImage) -> CIImage? {
        image
            .applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 0.0  // 채도 0 = 완전 흑백
            ])
    }

    /// 2단계: 가우시안 블러 — 종이 질감·스캔 노이즈 제거
    /// radius를 너무 크게 설정하면 얇은 음표가 뭉개지므로 1.0~1.5 권장.
    private func applyGaussianBlur(_ image: CIImage?) -> CIImage? {
        guard let image else { return nil }
        return image.applyingFilter("CIGaussianBlur", parameters: [
            kCIInputRadiusKey: 1.2
        ])
    }

    /// 3단계: 고대비 처리 (Binarization 효과)
    /// - brightness: 배경을 더 하얗게 밀어올림
    /// - contrast: 글씨와 배경의 경계를 극명하게 강화
    private func enhanceContrast(_ image: CIImage?) -> CIImage? {
        guard let image else { return nil }
        return image.applyingFilter("CIColorControls", parameters: [
            kCIInputBrightnessKey: 0.05,  // 미세하게 밝게
            kCIInputContrastKey:   1.8    // 대비 강화 (기본값 1.0)
        ])
    }
}

// MARK: - Pipeline Operator

/// 함수형 파이프라인 연산자 — 가독성을 위해 내부에서만 사용
private func |> <T, U>(lhs: T, rhs: (T) -> U) -> U { rhs(lhs) }
private func |> <T, U>(lhs: T?, rhs: (T?) -> U) -> U { rhs(lhs) }
