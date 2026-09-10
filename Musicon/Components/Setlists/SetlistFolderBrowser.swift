//
//  SetlistFolderBrowser.swift
//  Musicon
//
//  콘티 리스트 상단의 폴더 브라우저 (파일 앱 스타일).
//  - 행(list) ⇄ 그리드(grid) 레이아웃 토글
//  - 루트에서는 루트 폴더, 진입하면 하위 폴더를 표시하고 breadcrumb/뒤로 제공
//  - 폴더를 클릭하지 않으면(currentFolder == nil) 아래에는 전체 콘티 리스트가 보인다
//

import SwiftUI

struct SetlistFolderBrowser: View {
    let rootFolders: [Folder]
    @Binding var currentFolder: Folder?
    @Binding var layout: String   // "grid" | "list"

    /// 폴더 콘텐츠 실제 높이 — 상한보다 짧으면 그만큼만 차지하도록
    @State private var folderContentHeight: CGFloat = 0

    private var displayedFolders: [Folder] {
        let kids = currentFolder == nil ? rootFolders : (currentFolder?.children ?? [])
        return kids.sorted { $0.sortOrder < $1.sortOrder }
    }

    private var gridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: DeviceType.isIPad ? 150 : 110), spacing: 10)]
    }

    private func goBack() {
        guard let folder = currentFolder else { return }
        withAnimation(MusiconMotion.snap) { currentFolder = folder.parent }
    }

    /// 폴더 영역 높이 상한. 넘으면 이 안에서만 스크롤된다.
    /// 상한이 없으면 폴더가 많을 때 헤더가 화면을 잠식하고 콘티 목록이 밀려난다.
    private var folderAreaMaxHeight: CGFloat {
        layout == "grid" ? 200 : 150
    }

    /// 폴더 영역이 상한보다 짧으면 스크롤을 꺼서 목록 스크롤 제스처를 방해하지 않는다
    private var folderAreaScrollDisabled: Bool {
        folderContentHeight <= folderAreaMaxHeight
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 뒤로가기 스와이프는 헤더 행에만 건다.
            // 예전엔 폴더 영역 전체에 걸려 있어서, 이 영역에서 시작한 드래그가
            // 콘티 목록 스크롤로 이어지지 않고 제스처가 서로 경쟁했다.
            header
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 24)
                        .onEnded { value in
                            if value.translation.width > 60 && abs(value.translation.height) < 44 {
                                goBack()
                            }
                        }
                )

            if !displayedFolders.isEmpty {
                ScrollView(.vertical, showsIndicators: true) {
                    folderContent
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { height in
                            folderContentHeight = height
                        }
                }
                .frame(height: min(max(folderContentHeight, 1), folderAreaMaxHeight))
                .scrollDisabled(folderAreaScrollDisabled)
            } else if currentFolder != nil {
                Text(LocalizedString.folderBrowserEmptySubfolders.localized)
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
                    .padding(.vertical, 4)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.xs)
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private var folderContent: some View {
        if layout == "grid" {
            LazyVGrid(columns: gridColumns, spacing: 10) {
                ForEach(displayedFolders) { folder in
                    folderCard(folder)
                }
            }
        } else {
            VStack(spacing: 6) {
                ForEach(displayedFolders) { folder in
                    folderRow(folder)
                }
            }
        }
    }

    // MARK: - Header (breadcrumb + layout toggle)

    private var header: some View {
        HStack(spacing: Spacing.sm) {
            if let folder = currentFolder {
                // < 아이콘 + breadcrumb 글자 전체가 뒤로가기 탭 영역
                Button {
                    goBack()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Color.brandAccent)
                        Text(folder.breadcrumbPath)
                            .font(.cardSubtitle)
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(1)
                            .truncationMode(.head)
                    }
                    .padding(.vertical, 4)
                    .padding(.trailing, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(LocalizedString.actionBack.localized)
                .accessibilityAddTraits(.isButton)
            } else {
                Image(systemName: "folder")
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                Text(LocalizedString.tagFilterAll.localized)
                    .font(.cardSubtitle)
                    .foregroundStyle(Color.textSecondary)
            }

            Spacer()

            Button {
                withAnimation(MusiconMotion.snap) {
                    layout = (layout == "grid") ? "list" : "grid"
                }
            } label: {
                Image(systemName: layout == "grid" ? "square.grid.2x2" : "list.bullet")
                    .font(.callout)
                    .foregroundStyle(Color.brandAccent)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(LocalizedString.folderBrowserToggleLayout.localized)
            .sensoryFeedback(MusiconHaptic.selection, trigger: layout)
        }
    }

    // MARK: - Folder card (grid)

    private func folderCard(_ folder: Folder) -> some View {
        Button {
            withAnimation(MusiconMotion.snap) { currentFolder = folder }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: folder.iconName)
                        .font(.title3)
                        .foregroundStyle(Color(hex: folder.colorHex))
                    Spacer()
                    if let children = folder.children, !children.isEmpty {
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(Color.textTertiary)
                    }
                }
                Text(folder.name)
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                Text(LocalizedString.folderBrowserSetlistCount.localized(folder.setlistCount))
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .strokeBorder(Color(hex: folder.colorHex).opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(folder.name)
        .accessibilityHint(LocalizedString.folderBrowserSetlistCount.localized(folder.setlistCount))
    }

    // MARK: - Folder row (list)

    private func folderRow(_ folder: Folder) -> some View {
        Button {
            withAnimation(MusiconMotion.snap) { currentFolder = folder }
        } label: {
            HStack(spacing: Spacing.md) {
                Image(systemName: folder.iconName)
                    .font(.body)
                    .foregroundStyle(Color(hex: folder.colorHex))
                    .frame(width: 24)
                Text(folder.name)
                    .font(.cardTitle)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                Spacer()
                Text("\(folder.setlistCount)")
                    .font(.cardCaption)
                    .foregroundStyle(Color.textSecondary)
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(Color.textTertiary)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(folder.name)
    }
}
