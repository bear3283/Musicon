//
//  SetlistDetailView.swift
//  Musicon
//
//  Created by bear on 10/13/25.
//  Updated on 2025-11-01 - Componentized inline views
//  Updated on 2026-03-26 - Phase 2: ViewModel 레이어 도입
//

import SwiftUI
import SwiftData
import CloudKit

// Components now imported from Components/Setlists/ and Components/Shared/
// - SetlistSongSimpleCard
// - SetlistSongDetailCard
// - ShareSheet
// - SetlistPDFRenderer

struct SetlistDetailView: View {
    @Environment(\.modelContext) private var modelContext
    let setlist: Setlist

    @State private var vm = SetlistDetailViewModel()

    @AppStorage("shareIncludeAnnotations") private var shareIncludeAnnotations: Bool = true
    @AppStorage("shareIncludePins") private var shareIncludePins: Bool = true

    var sortedItems: [SetlistItem] {
        (setlist.items ?? []).sorted { $0.order < $1.order }
    }

    var setlistShareTitle: String {
        if let date = setlist.performanceDate {
            let formatter = DateFormatter()
            formatter.dateFormat = "M/d"
            formatter.locale = Locale(identifier: "ko_KR")
            return "\(setlist.title) (\(formatter.string(from: date)))"
        }
        return setlist.title
    }

    var hasSheetMusic: Bool {
        sortedItems.contains { !$0.sheetMusicImages.isEmpty }
    }

    var emptyStateView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "music.note.list")
                .font(.system(size: 60, weight: .light))
                .foregroundStyle(Color.accentGold.opacity(0.6))

            Text(LocalizedString.setlistSongsEmpty.localized)
                .font(.titleMedium)
                .foregroundStyle(Color.textPrimary)

            Text(LocalizedString.setlistSongsEmptyDescription.localized)
                .font(.bodyMedium)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    var addSongButton: some View {
        Button {
            vm.showingAddSong = true
        } label: {
            HStack {
                Image(systemName: "plus.circle")
                Text(LocalizedString.setlistSongsAdd.localized)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.accentGold.opacity(0.1))
            .foregroundStyle(Color.accentGold)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .accessibilityLabel(LocalizedString.setlistSongsAdd.localized)
        .accessibilityHint(LocalizedString.setlistSongsAdd.localized)
    }

    var body: some View {
        @Bindable var vm = vm

        Group {
            if vm.isEditing {
                editingListView
            } else if sortedItems.isEmpty {
                emptyContentView
            } else {
                songPagerView
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Color.accentGold)
        .toolbar {
            if vm.isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            vm.isEditing = false
                        }
                    } label: {
                        Text(LocalizedString.actionDone.localized)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.accentGold)
                    }
                    .accessibilityLabel(LocalizedString.actionDone.localized)
                    .accessibilityHint(LocalizedString.a11ySetlistEditHintEnabled.localized)
                }
            } else if vm.isCreatingShare || vm.isExportingPDF {
                ToolbarItem(placement: .topBarTrailing) {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(Color.accentGold)
                }
            } else if DeviceType.isIPad {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { vm.isEditing = true }
                    } label: {
                        Image(systemName: "pencil").font(.title2)
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.actionEdit.localized)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { vm.showDuplicateOptionsSheet = true } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistDuplicateAction.localized)
                }
                if hasSheetMusic {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { vm.showingSheetMusicView = true } label: {
                            Image(systemName: "music.note.list")
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel(LocalizedString.setlistSheetMusicView.localized)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    pdfMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await vm.createOrPresentShare(setlist: setlist, sortedItems: sortedItems, includeAnnotations: shareIncludeAnnotations, includePins: shareIncludePins, modelContext: modelContext) }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistShareAction.localized)
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.3)) { vm.isEditing = true }
                    } label: {
                        Image(systemName: "pencil").font(.title2)
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.actionEdit.localized)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { vm.showDuplicateOptionsSheet = true } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistDuplicateAction.localized)
                }
                if hasSheetMusic {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { vm.showingSheetMusicView = true } label: {
                            Image(systemName: "music.note.list")
                        }
                        .foregroundStyle(Color.accentGold)
                        .accessibilityLabel(LocalizedString.setlistSheetMusicView.localized)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    pdfMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await vm.createOrPresentShare(setlist: setlist, sortedItems: sortedItems, includeAnnotations: shareIncludeAnnotations, includePins: shareIncludePins, modelContext: modelContext) }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .foregroundStyle(Color.accentGold)
                    .accessibilityLabel(LocalizedString.setlistShareAction.localized)
                }
            }
        }
        .alert(LocalizedString.setlistDuplicateAlertTitle.localized, isPresented: $vm.showingDuplicateSuccess) {
            Button(LocalizedString.setlistDuplicateAlertConfirm.localized, role: .cancel) {}
        } message: {
            if let title = vm.duplicatedSetlistTitle {
                Text(LocalizedString.setlistDuplicateSuccessMessage.localized(title))
            }
        }
        .sheet(isPresented: $vm.showingAddSong) {
            AddSongToSetlistView(setlist: setlist)
        }
        .navigationDestination(isPresented: $vm.showingSheetMusicView) {
            SetlistSheetMusicView(setlist: setlist)
        }
        .sheet(isPresented: $vm.showingShareSheet) {
            if let pdfURL = vm.pdfURL {
                ShareSheet(items: [pdfURL])
            }
        }
        .alert(LocalizedString.alertPDFExportErrorTitle.localized, isPresented: $vm.showingExportError) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {}
        } message: {
            Text(LocalizedString.alertPDFExportErrorMessage.localized)
        }
        .sheet(isPresented: $vm.showingShareActivity) {
            if let shareURL = vm.shareURLToPresent {
                ShareActivityView(
                    url: shareURL,
                    title: setlistShareTitle,
                    subtitle: LocalizedString.setlistShareFromApp.localized,
                    previewImage: vm.shareCardImage,
                    detailImage: vm.shareDetailImage,
                    onComplete: { _ in
                        vm.showingShareActivity = false
                        vm.shareURLToPresent = nil
                        vm.shareCardImage = nil
                        vm.shareDetailImage = nil
                    }
                )
            }
        }
        .sheet(isPresented: $vm.showDuplicateOptionsSheet) {
            DuplicateOptionsSheet(
                includePins: $vm.duplicateIncludePins,
                includeAnnotations: $vm.duplicateIncludeAnnotations
            ) {
                vm.duplicateSetlist(setlist, sortedItems: sortedItems, includePins: vm.duplicateIncludePins, includeAnnotations: vm.duplicateIncludeAnnotations, modelContext: modelContext)
            }
        }
        .alert(LocalizedString.setlistShareErrorTitle.localized, isPresented: .constant(vm.sharingError != nil)) {
            Button(LocalizedString.actionConfirm.localized, role: .cancel) {
                vm.sharingError = nil
            }
        } message: {
            if let error = vm.sharingError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(error.localizedDescription)
                    if let recoverySuggestion = (error as? CloudKitSharingService.SharingError)?.recoverySuggestion {
                        Text(recoverySuggestion).font(.caption)
                    }
                }
            }
        }
        .overlay {
            if vm.isExportingPDF {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(1.5)
                            .tint(.white)
                        Text(LocalizedString.alertPDFExportProgress.localized)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                    .padding(32)
                    .background(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial))
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: vm.isExportingPDF)
        .environment(\.editMode, vm.isEditing ? .constant(.active) : .constant(.inactive))
    }

    // MARK: - Sub Views

    private var pdfMenu: some View {
        Menu {
            Button {
                vm.exportToPDF(setlist: setlist, layout: .landscape2Column)
            } label: {
                Label(PDFLayout.landscape2Column.displayName, systemImage: PDFLayout.landscape2Column.icon)
            }
            Button {
                vm.exportToPDF(setlist: setlist, layout: .portrait1Column)
            } label: {
                Label(PDFLayout.portrait1Column.displayName, systemImage: PDFLayout.portrait1Column.icon)
            }
        } label: {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: "doc").font(.body)
                Text("PDF")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 2)
                    .padding(.vertical, 1)
                    .background(Color.accentGold, in: RoundedRectangle(cornerRadius: 2))
                    .offset(x: 4, y: 3)
            }
        }
        .foregroundStyle(Color.accentGold)
        .accessibilityLabel(LocalizedString.actionExportPDF.localized)
    }

    private var editingListView: some View {
        @Bindable var vm = vm
        return List {
            SetlistInfoSection(setlist: setlist, isEditing: $vm.isEditing)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            ForEach(Array(sortedItems.enumerated()), id: \.element.id) { index, item in
                SetlistSongSimpleCard(
                    index: index + 1,
                    item: item,
                    onDelete: { vm.deleteItem(item, sortedItems: sortedItems, setlist: setlist, modelContext: modelContext) }
                )
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
            .onMove { from, to in
                vm.moveItem(from: from, to: to, sortedItems: sortedItems, setlist: setlist, modelContext: modelContext)
            }

            addSongButton
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
    }

    private var emptyContentView: some View {
        @Bindable var vm = vm
        return ScrollView {
            VStack(spacing: Spacing.lg) {
                SetlistInfoSection(setlist: setlist, isEditing: $vm.isEditing)
                Divider()
                emptyStateView
                addSongButton
            }
            .padding(DeviceType.isIPad ? Spacing.xxl : Spacing.lg)
        }
    }

    private var songPagerView: some View {
        @Bindable var vm = vm
        return SetlistSongPagerView(
            setlist: setlist,
            sortedItems: sortedItems,
            isEditing: $vm.isEditing,
            onDeleteItem: { vm.deleteItem($0, sortedItems: sortedItems, setlist: setlist, modelContext: modelContext) }
        )
    }
}

// MARK: - Duplicate Options Sheet

struct DuplicateOptionsSheet: View {
    @Binding var includePins: Bool
    @Binding var includeAnnotations: Bool
    let onDuplicate: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $includePins) {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("섹션 핀")
                                    .foregroundStyle(Color.textPrimary)
                                Text("악보에 배치한 구조 핀을 포함합니다")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        } icon: {
                            Image(systemName: "mappin")
                                .foregroundStyle(Color.accentGold)
                        }
                    }
                    .tint(Color.accentGold)

                    Toggle(isOn: $includeAnnotations) {
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("필기")
                                    .foregroundStyle(Color.textPrimary)
                                Text("악보에 작성한 필기를 포함합니다")
                                    .font(.caption)
                                    .foregroundStyle(Color.textSecondary)
                            }
                        } icon: {
                            Image(systemName: "pencil.tip")
                                .foregroundStyle(Color.accentGold)
                        }
                    }
                    .tint(Color.accentGold)
                } header: {
                    Text("복제에 포함할 항목")
                } footer: {
                    Text("선택한 항목이 복제된 콘티에 함께 복사됩니다.")
                }
            }
            .navigationTitle("콘티 복제")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("취소") { dismiss() }
                        .foregroundStyle(Color.accentGold)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("복제") {
                        onDuplicate()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.accentGold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// Components extracted to Components/Setlists/ and Components/Shared/

#Preview {
    NavigationStack {
        SetlistDetailView(setlist: Setlist(
            title: "주일 예배",
            performanceDate: Date(),
            notes: "테스트 메모"
        ))
    }
    .modelContainer(for: Setlist.self, inMemory: true)
}
