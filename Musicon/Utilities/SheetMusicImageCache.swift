//
//  SheetMusicImageCache.swift
//  Musicon
//
//  악보 전체화면 뷰어용 이미지 캐시 — 무대 위 페이지 전환 지연을 줄인다.
//
//  ⚠️ 왜 필요한가 (2026-09 측정 전 구조):
//  `SheetMusicPageView` 는 `UIImage(data:)` 를 **body 안에서** 호출했다. SwiftUI 는 상태가
//  바뀔 때마다 body 를 다시 평가하므로, 페이지를 넘길 때·핀을 찍을 때마다 화면에 올라와 있는
//  모든 페이지가 **매번 다시 디코드**됐다. 게다가 `imageIsLandscape` 는 가로/세로만 알면 되는데
//  이미지 전체를 디코드해서 `size` 를 읽었다 — 같은 페이지를 한 번의 렌더에 두 번 디코드한 셈.
//
//  여기서 두 가지를 해결한다:
//   1. **크기 조회는 디코드 없이** — CGImageSource 로 헤더만 읽는다(EXIF 방향 반영).
//   2. **디코드 결과 캐시 + 창(window) 밖 해제** — 현재 페이지 ±window 만 메모리에 유지.
//      이웃 페이지는 백그라운드에서 미리 디코드해 두어 넘길 때 즉시 표시된다.
//
//  악보는 장당 수 MB라 전부 들고 있으면 메모리가 위험하고, 매번 디코드하면 전환이 끊긴다.
//  창 유지가 그 사이의 균형점이다.
//

import Foundation
import UIKit
import ImageIO
import Combine

/// UIImage 를 액터 경계 밖으로 넘기기 위한 상자. 디코드는 백그라운드에서 하고 결과만 메인으로
/// 옮기는데, UIImage 가 Sendable 이 아니라 컴파일러가 막는다. 넘긴 뒤 배경에서 건드리지 않으므로 안전.
private final class ImageBox: @unchecked Sendable {
    let image: UIImage?
    init(_ image: UIImage?) { self.image = image }
}

@MainActor
final class SheetMusicImageCache: ObservableObject {

    /// 현재 페이지 기준 앞뒤로 유지할 페이지 수.
    private let window: Int

    private var images: [Int: UIImage] = [:]
    private var sizes: [Int: CGSize] = [:]
    private var decoding: Set<Int> = []

    /// 새 이미지가 캐시에 들어오면 증가 — 뷰가 이 값을 관찰해 다시 그린다.
    @Published private(set) var revision = 0

    init(window: Int = 1) {
        self.window = window
    }

    // MARK: - 크기 (디코드 없음)

    /// 이미지의 표시 크기. **픽셀을 디코드하지 않고** 헤더만 읽는다.
    /// 가로/세로 판별처럼 크기만 필요한 곳에서 쓸 것.
    func size(at index: Int, data: Data) -> CGSize? {
        if let cached = sizes[index] { return cached }
        guard let size = Self.headerSize(of: data) else { return nil }
        sizes[index] = size
        return size
    }

    /// EXIF 방향까지 반영한 헤더 기준 크기.
    private static func headerSize(of data: Data) -> CGSize? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? CGFloat,
              let h = props[kCGImagePropertyPixelHeight] as? CGFloat
        else { return nil }

        // 5~8 은 90°/270° 회전 → 가로세로가 뒤바뀐다.
        let orientation = props[kCGImagePropertyOrientation] as? UInt32 ?? 1
        return (5...8).contains(orientation) ? CGSize(width: h, height: w) : CGSize(width: w, height: h)
    }

    // MARK: - 이미지

    /// 지금 화면에 필요한 페이지. 캐시에 없으면 **동기 디코드**한다(그려야 하므로 기다릴 수밖에 없다).
    func image(at index: Int, data: Data) -> UIImage? {
        if let cached = images[index] { return cached }
        let decoded = UIImage(data: data)?.preparingForDisplay() ?? UIImage(data: data)
        images[index] = decoded
        return decoded
    }

    /// 이웃 페이지를 백그라운드에서 미리 디코드해 둔다. 이미 있거나 진행 중이면 무시.
    func prefetch(at index: Int, data: Data) {
        guard images[index] == nil, !decoding.contains(index) else { return }
        decoding.insert(index)
        Task.detached(priority: .utility) {
            let box = ImageBox(UIImage(data: data)?.preparingForDisplay())
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.decoding.remove(index)
                guard let image = box.image else { return }
                self.images[index] = image
                self.revision &+= 1
            }
        }
    }

    /// 현재 페이지 기준 창 밖의 디코드 결과를 해제. 크기 정보는 가벼우니 남겨 둔다.
    func evict(around index: Int) {
        let keep = (index - window)...(index + window)
        for key in images.keys where !keep.contains(key) {
            images.removeValue(forKey: key)
        }
    }

    /// 현재 페이지를 중심으로 이웃 미리 읽기 + 창 밖 해제를 한 번에.
    /// - Parameter dataProvider: 페이지 인덱스 → 이미지 데이터(범위 밖이면 nil).
    func focus(on index: Int, dataProvider: (Int) -> Data?) {
        evict(around: index)
        for offset in 1...window {
            for neighbor in [index - offset, index + offset] {
                if let data = dataProvider(neighbor) { prefetch(at: neighbor, data: data) }
            }
        }
    }
}
