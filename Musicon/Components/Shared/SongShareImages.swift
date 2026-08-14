//
//  SongShareImages.swift
//  Musicon
//
//  곡 공유 이미지(OG 카드 + 상세 카드) 생성기.
//  곡 상세 / 팀 곡 상세 / 곡 목록 번들 공유가 모두 같은 결과를 내도록 한 곳에서 만든다.
//

import SwiftUI
import SwiftData
import UIKit

@MainActor
enum SongShareImages {

    /// 단일 곡 공유용 이미지
    static func make(for song: Song, modelContext: ModelContext?) -> (preview: UIImage?, detail: UIImage?) {
        make(for: [song], modelContext: modelContext)
    }

    /// 여러 곡(번들) 공유용 이미지
    /// - preview: 공유 시트 상단 링크 미리보기(LPLinkMetadata)용 600×315 카드
    /// - detail: 메시징 앱에 실제 전송되는 악보 포함 상세 카드
    /// - modelContext: 커스텀 섹션 색상 조회용 (ImageRenderer는 환경을 상속하지 않음)
    static func make(for songs: [Song], modelContext: ModelContext?) -> (preview: UIImage?, detail: UIImage?) {
        guard !songs.isEmpty else { return (nil, nil) }

        let previewRenderer = ImageRenderer(content: SongShareCardView(songs: songs))
        previewRenderer.scale = 2.0

        return (previewRenderer.uiImage, renderDetail(songs: songs, modelContext: modelContext))
    }

    /// 상세 카드 렌더링.
    /// 악보가 많으면 2배 스케일 캔버스가 CGContext 높이 한계를 넘어 nil 이 될 수 있으므로,
    /// 실패하면 1배로 한 번 더 시도한다 (조용히 이미지 없이 공유되는 것을 막는다).
    private static func renderDetail(songs: [Song], modelContext: ModelContext?) -> UIImage? {
        for scale in [2.0, 1.0] as [CGFloat] {
            let renderer = ImageRenderer(content:
                SongShareDetailView(songs: songs, modelContext: modelContext)
            )
            renderer.scale = scale
            if let image = renderer.uiImage {
                return image
            }
        }
        return nil
    }
}
