//
//  TeamSetlistItemDetailView.swift
//  Musicon
//
//  팀 콘티 안 곡 상세 — 기존 SongDetailView를 재사용해 개인 곡과 100% 동일한 UI로 표시.
//  TeamSetlistItem → 임시 Song(격리 in-memory) 변환 후 읽기 전용으로 띄움(악보·핀·필기·곡구조).
//

import SwiftUI
import SwiftData

struct TeamSetlistItemDetailView: View {
    let item: TeamSetlistItem

    @State private var previewSong: Song?

    var body: some View {
        Group {
            if let previewSong {
                SongDetailView(song: previewSong, isReadOnly: true)
                    .modelContainer(TeamModelAdapter.previewContainer)
            } else {
                Color.brandSurface.ignoresSafeArea()
            }
        }
        .onAppear {
            previewSong = TeamModelAdapter.previewSong(fromSetlistItem: item)
        }
    }
}
