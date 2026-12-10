//
//  AndroidExportView.swift
//  Musicon
//
//  설정 > 안드로이드와 주고받기 — 전체 곡·콘티를 `.musicon` 파일로 내보내고, 안드로이드에서 받은 파일을 가져온다.
//  iCloud 동기화는 Apple 기기끼리만 되므로, 안드로이드 팀원·기기 변경 시 파일로 옮기는 경로(서버 동기화 전까지).
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct AndroidExportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.title) private var songs: [Song]
    @Query(sort: \Setlist.createdAt, order: .reverse) private var setlists: [Setlist]

    @State private var isExporting = false
    @State private var exportFile: ExportedFile?
    @State private var exportError: String?
    @State private var showingImporter = false
    @State private var importResult: String?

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

                Section {
                    Button {
                        showingImporter = true
                    } label: {
                        Label(LocalizedString.importMusiconButton.localized, systemImage: "arrow.down.doc")
                    }
                } header: {
                    Text(LocalizedString.importMusiconSection.localized)
                } footer: {
                    Text(LocalizedString.importMusiconFooter.localized)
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
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.musiconFile, .zip]) { result in
            switch result {
            case .success(let url):
                do {
                    let summary = try MusiconFileImporter.importFile(at: url, into: modelContext)
                    importResult = LocalizedString.importMusiconResult.localized(summary.songCount, summary.setlistCount)
                } catch {
                    importResult = error.localizedDescription
                }
            case .failure(let error):
                importResult = error.localizedDescription
            }
        }
        .alert(LocalizedString.importMusiconConfirmTitle.localized, isPresented: Binding(
            get: { importResult != nil },
            set: { if !$0 { importResult = nil } }
        )) {
            Button(LocalizedString.actionConfirm.localized) { importResult = nil }
        } message: {
            Text(importResult ?? "")
        }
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
