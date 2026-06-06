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

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header

            if !displayedFolders.isEmpty {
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
        .contentShape(Rectangle())
        // 폴더 영역 오른쪽 스와이프 → 상위 폴더로 (폴더 진입 상태에서만)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    if value.translation.width > 60 && abs(value.translation.height) < 44 {
                        goBack()
                    }
                }
        )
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
