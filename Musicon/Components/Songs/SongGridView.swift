//
//  SongGridView.swift
//  Musicon
//
//  곡 탭 그리드형 보기 — 제목 대신 악보(첫 페이지 상단)로 곡을 고를 수 있게 한다.
//  iPhone(SongListView)·iPad(SongListContentView) 공용. 보기 방식은 SongListLayout.storageKey로 공유.
//

import SwiftUI
import SwiftData
import ImageIO

// MARK: - Layout Mode

enum SongListLayout: String {
    case list
    case grid

    /// iPhone·iPad 곡 목록이 같은 값을 공유한다.
    static let storageKey = "songListLayout"

    var toggled: SongListLayout { self == .list ? .grid : .list }

    /// 전환 버튼 아이콘 — 누르면 바뀔 보기 방식을 보여준다.
    var toggleIconName: String { self == .list ? "square.grid.2x2" : "list.bullet" }

    var toggleA11yLabel: String {
        self == .list ? LocalizedString.songsLayoutGrid.localized : LocalizedString.songsLayoutList.localized
    }
}

// MARK: - Thumbnail Cache

/// 악보 첫 페이지 썸네일 캐시.
/// 원본 악보는 장당 수 MB라 그리드에서 그대로 디코드하면 스크롤이 끊긴다 —
/// CGImageSource로 작은 크기만 백그라운드에서 뽑아 메모리에 보관한다.
@MainActor
final class SongThumbnailCache {
    static let shared = SongThumbnailCache()

    private let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    /// 악보를 수정하면 Song.updatedAt이 갱신되므로 키에 포함해 낡은 썸네일을 피한다.
    static func key(for song: Song) -> String {
        "\(song.id.uuidString)-\(song.updatedAt.timeIntervalSince1970)"
    }

    func cachedImage(forKey key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func store(_ image: UIImage, forKey key: String) {
        cache.setObject(image, forKey: key as NSString)
    }

    /// 픽셀 전체를 디코드하지 않고 썸네일만 생성 (EXIF 방향 반영).
    nonisolated static func makeThumbnail(from data: Data, maxPixelSize: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

/// UIImage를 액터 경계 밖으로 넘기기 위한 상자 (SheetMusicImageCache와 같은 이유).
private final class ThumbnailBox: @unchecked Sendable {
    let image: UIImage?
    init(_ image: UIImage?) { self.image = image }
}

// MARK: - Grid

struct SongGridView: View {
    @Environment(\.modelContext) private var modelContext
    let songs: [Song]
    let vm: SongListViewModel

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: DeviceType.isIPad ? 200 : 150), spacing: Spacing.md)]
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: Spacing.md) {
                ForEach(songs) { song in
                    gridItem(for: song)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.top, Spacing.sm)
            // FAB·선택 액션바에 마지막 줄이 가리지 않도록
            .padding(.bottom, 96)
        }
        .scrollContentBackground(.hidden)
        .animation(MusiconMotion.transition, value: songs.count)
    }

    @ViewBuilder
    private func gridItem(for song: Song) -> some View {
        if vm.isSelectionMode {
            let isSelected = vm.selectedSongIds.contains(song.id)
            Button {
                if isSelected {
                    vm.selectedSongIds.remove(song.id)
                } else {
                    vm.selectedSongIds.insert(song.id)
                }
            } label: {
                SongGridCardView(song: song)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(isSelected ? Color.brandAccent : Color.white)
                            .background(Circle().fill(isSelected ? Color.white : Color.black.opacity(0.25)))
                            .padding(Spacing.sm)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: CornerRadius.medium)
                            .stroke(isSelected ? Color.brandAccent : Color.clear, lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .sensoryFeedback(MusiconHaptic.selection, trigger: isSelected)
        } else {
            NavigationLink(value: song) {
                SongGridCardView(song: song)
            }
            .buttonStyle(.plain)
            // 그리드에는 스와이프가 없으므로 길게 눌러 같은 동작을 제공
            .contextMenu {
                Button {
                    vm.toggleFavorite(song, modelContext: modelContext)
                } label: {
                    Label(
                        song.isFavorite ? LocalizedString.favoritesRemove.localized : LocalizedString.favoritesAdd.localized,
                        systemImage: song.isFavorite ? "star.slash.fill" : "star.fill"
                    )
                }

                Button {
                    vm.duplicateOptionsTarget = song
                } label: {
                    Label(LocalizedString.songDuplicateAction.localized, systemImage: "doc.on.doc")
                }

                Divider()

                Button(role: .destructive) {
                    vm.songToDelete = song
                } label: {
                    Label(LocalizedString.actionDelete.localized, systemImage: "trash")
                }
            }
        }
    }
}

// MARK: - Grid Card

struct SongGridCardView: View {
    let song: Song

    @State private var thumbnail: UIImage?
    @State private var hasNoSheet = false

    private var metaString: String {
        var parts: [String] = []
        if let key = song.key, !key.isEmpty { parts.append(key) }
        if let tempo = song.tempo { parts.append("\(tempo) BPM") }
        if let ts = song.timeSignature, !ts.isEmpty { parts.append(ts) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 악보 첫 페이지 상단 — 제목과 첫 가사가 보이도록 위쪽 기준으로 자른다
            Color.surfaceCard
                .aspectRatio(4.0 / 3.0, contentMode: .fit)
                .overlay(alignment: .top) {
                    if let thumbnail {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .scaledToFill()
                    } else {
                        placeholder
                    }
                }
                .clipped()
                .overlay(alignment: .topLeading) {
                    if song.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                            .padding(5)
                            .background(Circle().fill(Color.black.opacity(0.35)))
                            .padding(Spacing.sm)
                    }
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(song.title)
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)

                if !metaString.isEmpty {
                    Text(metaString)
                        .font(.cardCaption)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        .ambientShadow(intensity: 0.6)
        .contentShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        .task(id: SongThumbnailCache.key(for: song)) {
            await loadThumbnail()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metaString.isEmpty ? song.title : "\(song.title), \(metaString)")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(LocalizedString.a11ySongView.localized)
    }

    /// 악보가 없거나 썸네일을 만들 수 없을 때 — 제목 카드
    private var placeholder: some View {
        ZStack {
            StaffLinesPattern(opacity: 0.06)
            if hasNoSheet {
                VStack(spacing: Spacing.xs) {
                    Image(systemName: "music.note")
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(Color.brandAccent.opacity(0.7))
                    Text(song.title)
                        .font(.cardSubtitle)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, Spacing.sm)
                }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func loadThumbnail() async {
        let key = SongThumbnailCache.key(for: song)
        if let cached = SongThumbnailCache.shared.cachedImage(forKey: key) {
            thumbnail = cached
            hasNoSheet = false
            return
        }
        guard let data = song.sheetMusicImages.first else {
            thumbnail = nil
            hasNoSheet = true
            return
        }
        let maxPixelSize = DeviceType.isIPad ? 800 : 600
        let box = await Task.detached(priority: .utility) {
            ThumbnailBox(SongThumbnailCache.makeThumbnail(from: data, maxPixelSize: maxPixelSize))
        }.value
        guard !Task.isCancelled else { return }
        if let image = box.image {
            SongThumbnailCache.shared.store(image, forKey: key)
            thumbnail = image
            hasNoSheet = false
        } else {
            thumbnail = nil
            hasNoSheet = true
        }
    }
}
