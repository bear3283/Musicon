//
//  AndroidExportView.swift
//  Musicon
//
//  설정 > 안드로이드로 내보내기 — 전체 곡·콘티를 안드로이드 콘티곰이 가져올 수 있는 `.musicon` 파일로.
//  iCloud 동기화는 Apple 기기끼리만 되므로, 안드로이드 팀원·기기 변경 시 파일로 옮기는 경로.
//

import SwiftUI
import SwiftData

struct AndroidExportView: View {
    @Query(sort: \Song.title) private var songs: [Song]
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]

    @State private var isExporting = false
    @State private var exportFile: ExportedFile?
    @State private var exportError: String?

    var body: some View {
        ZStack {
            Color.brandSurface.ignoresSafeArea()
            List {
                Section {
                    HStack {
                        Label(LocalizedString.tabSongs.localized, systemImage: "music.note")
                        Spacer()
                        Text("\(songs.count)").foregroundStyle(Color.textSecondary)
                    }
                    HStack {
                        Label(LocalizedString.tabSetlists.localized, systemImage: "music.note.list")
                        Spacer()
                        Text("\(setlists.count)").foregroundStyle(Color.textSecondary)
                    }
                    Button {
                        export()
                    } label: {
                        HStack {
                            Label(LocalizedString.exportAndroidAll.localized, systemImage: "arrow.up.doc")
                            Spacer()
                            if isExporting { ProgressView() }
                        }
                    }
                    .disabled(isExporting || (songs.isEmpty && setlists.isEmpty))
                } footer: {
                    Text(LocalizedString.exportAndroidAllFooter.localized)
                }

                Section(LocalizedString.exportAndroidHowTitle.localized) {
                    Text(LocalizedString.exportAndroidHowBody.localized)
                        .font(.bodyMedium)
                        .foregroundStyle(Color.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .navigationTitle(LocalizedString.exportAndroidTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
        .musiconFileExportPresenter(file: $exportFile, error: $exportError)
    }

    private func export() {
        isExporting = true
        // 악보 JPEG 변환이 있어 곡이 많으면 수 초 걸린다 — 한 프레임 양보 후 실행해 진행 표시가 먼저 보이게.
        Task { @MainActor in
            await Task.yield()
            defer { isExporting = false }
            do {
                exportFile = ExportedFile(url: try MusiconFileExporter.exportLibrary(songs: songs, setlists: setlists))
            } catch {
                exportError = error.localizedDescription
            }
        }
    }
}
