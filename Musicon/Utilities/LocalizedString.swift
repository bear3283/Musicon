//
//  LocalizedString.swift
//  Musicon
//
//  Created by Claude Code on 2025-10-28.
//  Localization utilities for easy string access
//

import Foundation

// MARK: - String Extension

extension String {
    /// Returns the localized version of this string
    var localized: String {
        NSLocalizedString(self, comment: "")
    }

    /// Returns the localized version with format arguments
    func localized(_ arguments: CVarArg...) -> String {
        String(format: self.localized, arguments: arguments)
    }
}

// MARK: - LocalizedString Keys

/// Centralized localization keys for type-safe access
enum LocalizedString {
    // MARK: - Tab Bar & Navigation
    static let tabSongs = "tab.songs"
    static let tabSetlists = "tab.setlists"
    static let tabSettings = "tab.settings"
    static let navLibrary = "nav.library"
    static let navStart = "nav.start"
    static let navStartDescription = "nav.start.description"

    // MARK: - General Actions
    static let actionAdd = "action.add"
    static let actionCancel = "action.cancel"
    static let actionDelete = "action.delete"
    static let actionEdit = "action.edit"
    static let actionDone = "action.done"
    static let actionApply = "action.apply"
    static let actionReset = "action.reset"
    static let actionConfirm = "action.confirm"
    static let actionShare = "action.share"
    static let actionExportPDF = "action.exportPDF"

    // MARK: - Song List
    static let songsTitle = "songs.title"
    static let songsEmpty = "songs.empty"
    static let songsEmptyDescription = "songs.empty.description"
    static let songsAdd = "songs.add"
    static let songsSearch = "songs.search"
    static let songsFilter = "songs.filter"

    // MARK: - Song Detail
    static let songInfo = "song.info"
    static let songTitle = "song.title"
    static let songTitlePlaceholder = "song.title.placeholder"
    static let songStructure = "song.structure"
    static let songStructureEmpty = "song.structure.empty"
    static let songSheetMusic = "song.sheetMusic"
    static let songSheetMusicEmpty = "song.sheetMusic.empty"
    static let songSheetMusicAdd = "song.sheetMusic.add"
    static let songSheetMusicLoading = "song.sheetMusic.loading"
    static let songNotes = "song.notes"

    // MARK: - Music Properties
    static let musicKey = "music.key"
    static let musicTempo = "music.tempo"
    static let musicTempoBPM = "music.tempo.bpm"
    static let musicTimeSignature = "music.timeSignature"
    static let musicInfo = "music.info"
    static let musicBasicInfo = "music.basicInfo"

    // MARK: - Section Types
    static let sectionVerse = "section.verse"
    static let sectionChorus = "section.chorus"
    static let sectionPreChorus = "section.preChorus"
    static let sectionBridge = "section.bridge"
    static let sectionIntro = "section.intro"
    static let sectionOutro = "section.outro"
    static let sectionInstrumental = "section.instrumental"
    static let sectionCustom = "section.custom"

    // MARK: - Section Management
    static let sectionAdd = "section.add"
    static let sectionEdit = "section.edit"
    static let sectionDelete = "section.delete"
    static let sectionDeleteConfirm = "section.delete.confirm"
    static let sectionCustomName = "section.custom.name"
    static let sectionCustomNamePlaceholder = "section.custom.name.placeholder"
    static let sectionLabel = "section.label"
    static let sectionLabelPlaceholder = "section.label.placeholder"
    static let sectionPreview = "section.preview"
    static let sectionPreviewName = "section.preview.name"
    static let sectionType = "section.type"

    // MARK: - Setlist List
    static let setlistsTitle = "setlists.title"
    static let setlistsEmpty = "setlists.empty"
    static let setlistsEmptyDescription = "setlists.empty.description"
    static let setlistsAdd = "setlists.add"
    static let setlistsSearch = "setlists.search"

    // MARK: - Setlist Detail
    static let setlistInfo = "setlist.info"
    static let setlistTitlePlaceholder = "setlist.title.placeholder"
    static let setlistSongs = "setlist.songs"
    static let setlistSongsEmpty = "setlist.songs.empty"
    static let setlistSongsEmptyDescription = "setlist.songs.empty.description"
    static let setlistSongsAdd = "setlist.songs.add"
    static let setlistPerformanceDate = "setlist.performanceDate"
    static let setlistSheetMusicView = "setlist.sheetMusic.view"
    static let setlistSettings = "setlist.settings"

    // MARK: - Filters
    static let filterTitle = "filter.title"
    static let filterKey = "filter.key"
    static let filterTempo = "filter.tempo"
    static let filterTempoMin = "filter.tempo.min"
    static let filterTempoMax = "filter.tempo.max"
    static let filterTimeSignature = "filter.timeSignature"
    static let filterPerformanceDate = "filter.performanceDate"
    static let filterStartDate = "filter.startDate"
    static let filterEndDate = "filter.endDate"
    static let filterSongCount = "filter.songCount"
    static let filterSongCountMin = "filter.songCount.min"
    static let filterSongCountMax = "filter.songCount.max"

    // MARK: - Alerts & Dialogs
    static let alertDeleteSongTitle = "alert.delete.song.title"
    static let alertDeleteSongMessage = "alert.delete.song.message"
    static let alertDeleteSetlistTitle = "alert.delete.setlist.title"
    static let alertDeleteSetlistMessage = "alert.delete.setlist.message"
    static let alertDeleteSetlistItemTitle = "alert.delete.setlistItem.title"
    static let alertDeleteSetlistItemMessage = "alert.delete.setlistItem.message"
    static let alertValidationTitle = "alert.validation.title"
    static let alertValidationEmptyTitle = "alert.validation.emptyTitle"
    static let alertValidationUnknown = "alert.validation.unknown"
    static let alertImageLimitTitle = "alert.imageLimit.title"
    static let alertImageLimitMessage = "alert.imageLimit.message"
    static let alertPDFExportErrorTitle = "alert.pdfExport.error.title"
    static let alertPDFExportErrorMessage = "alert.pdfExport.error.message"
    static let alertPDFExportProgress = "alert.pdfExport.progress"
    static let alertShareComingSoonTitle = "alert.shareComingSoon.title"
    static let alertShareComingSoonMessage = "alert.shareComingSoon.message"

    // MARK: - Validation Errors
    static let errorInvalidTempo = "error.invalidTempo"
    static let errorDuplicateOrder = "error.duplicateOrder"
    static let errorImageCompressionFailed = "error.imageCompressionFailed"

    // MARK: - Tag Errors (Phase 1)
    static let errorEmptyTagName = "error.emptyTagName"
    static let errorTagNameTooLong = "error.tagNameTooLong"
    static let errorDuplicateTagName = "error.duplicateTagName"

    // MARK: - Folder Errors (Phase 2)
    static let errorEmptyFolderName = "error.emptyFolderName"
    static let errorFolderNameTooLong = "error.folderNameTooLong"
    static let errorCircularFolderReference = "error.circularFolderReference"
    static let errorFolderDepthExceeded = "error.folderDepthExceeded"
    static let errorCannotDeleteSystemFolder = "error.cannotDeleteSystemFolder"
    static let errorFolderHasSubfolders = "error.folderHasSubfolders"

    // MARK: - Folder Management (Phase 2)
    static let folderManagement = "folder.management"
    static let folderManagementDescription = "folder.management.description"
    static let folderAdd = "folder.add"
    static let folderEdit = "folder.edit"
    static let folderDelete = "folder.delete"
    static let folderName = "folder.name"
    static let folderNamePlaceholder = "folder.name.placeholder"
    static let folderIcon = "folder.icon"
    static let folderColor = "folder.color"
    static let folderParent = "folder.parent"
    static let folderNoParent = "folder.noParent"
    static let folderEmpty = "folder.empty"
    static let folderEmptyDescription = "folder.empty.description"
    static let folderDeleteConfirm = "folder.delete.confirm"
    static let folderDeleteMessage = "folder.delete.message"
    static let folderAll = "folder.all"
    static let folderSelectFolder = "folder.selectFolder"
    static let folderMoveToFolder = "folder.moveToFolder"

    // MARK: - Sort Options (Phase 3)
    static let sortTitle = "sort.title"
    static let sortCreatedNewest = "sort.created.newest"
    static let sortCreatedOldest = "sort.created.oldest"
    static let sortTitleAZ = "sort.title.az"
    static let sortTitleZA = "sort.title.za"
    static let sortUpdatedNewest = "sort.updated.newest"
    static let sortTempoLow = "sort.tempo.low"
    static let sortTempoHigh = "sort.tempo.high"
    static let sortPerformanceNewest = "sort.performance.newest"
    static let sortPerformanceOldest = "sort.performance.oldest"
    static let sortSongCountHigh = "sort.songCount.high"
    static let sortSongCountLow = "sort.songCount.low"

    // MARK: - Favorites (Phase 3)
    static let favoritesTitle = "favorites.title"
    static let favoritesAdd = "favorites.add"
    static let favoritesRemove = "favorites.remove"
    static let favoritesOnly = "favorites.only"
    static let favoritesEmpty = "favorites.empty"
    static let favoritesEmptyDescription = "favorites.empty.description"

    // MARK: - Statistics Dashboard (Phase 4)
    static let statisticsTitle = "statistics.title"
    static let statisticsDescription = "statistics.description"
    static let statisticsOverview = "statistics.overview"
    static let statisticsTotalSongs = "statistics.totalSongs"
    static let statisticsTotalSetlists = "statistics.totalSetlists"
    static let statisticsTotalTags = "statistics.totalTags"
    static let statisticsFavorites = "statistics.favorites"
    static let statisticsSongAnalysis = "statistics.songAnalysis"
    static let statisticsSetlistAnalysis = "statistics.setlistAnalysis"
    static let statisticsTempoRange = "statistics.tempoRange"
    static let statisticsKeyDistribution = "statistics.keyDistribution"
    static let statisticsTimeSignature = "statistics.timeSignature"
    static let statisticsAvgSongs = "statistics.avgSongs"
    static let statisticsUpcoming = "statistics.upcoming"
    static let statisticsTopTags = "statistics.topTags"
    static let statisticsRecentActivity = "statistics.recentActivity"

    // MARK: - Tag Management (Phase 1)
    static let tagManagement = "tag.management"
    static let tagManagementDescription = "tag.management.description"
    static let tagAdd = "tag.add"
    static let tagEdit = "tag.edit"
    static let tagDelete = "tag.delete"
    static let tagName = "tag.name"
    static let tagNamePlaceholder = "tag.name.placeholder"
    static let tagColor = "tag.color"
    static let tagUsageCount = "tag.usageCount"
    static let tagFrequentlyUsed = "tag.frequentlyUsed"
    static let tagAllTags = "tag.allTags"
    static let tagSelectTags = "tag.selectTags"
    static let tagFilterMode = "tag.filterMode"
    static let tagFilterModeAny = "tag.filterMode.any"
    static let tagFilterModeAll = "tag.filterMode.all"
    static let tagEmpty = "tag.empty"
    static let tagEmptyDescription = "tag.empty.description"
    static let tagDeleteConfirm = "tag.delete.confirm"
    static let tagDeleteMessage = "tag.delete.message"

    // MARK: - Photo/Image Selection
    static let photoLibrary = "photo.library"
    static let photoSelect = "photo.select"
    static let photoSelectFrom = "photo.selectFrom"
    static let photoFileSelect = "photo.fileSelect"
    static let photoMaxSelection = "photo.maxSelection"
    static let photoAddOptionsTitle = "photo.addOptions.title"

    // MARK: - Accessibility
    static let a11yFilter = "a11y.filter"
    static let a11yFilterActive = "a11y.filter.active"
    static let a11yFilterInactive = "a11y.filter.inactive"
    static let a11yFilterSetlistActive = "a11y.filter.setlist.active"
    static let a11yFilterSetlistInactive = "a11y.filter.setlist.inactive"
    static let a11ySongAdd = "a11y.song.add"
    static let a11ySongAddHint = "a11y.song.add.hint"
    static let a11ySongView = "a11y.song.view"
    static let a11ySongTitle = "a11y.song.title"
    static let a11ySongTitleHint = "a11y.song.title.hint"
    static let a11ySongEditHintEnabled = "a11y.song.edit.hint.enabled"
    static let a11ySongEditHintDisabled = "a11y.song.edit.hint.disabled"
    static let a11ySongShareCloudKit = "a11y.song.shareCloudKit"
    static let a11ySongShareCloudKitHint = "a11y.song.shareCloudKit.hint"
    static let a11ySetlistAdd = "a11y.setlist.add"
    static let a11ySetlistAddHint = "a11y.setlist.add.hint"
    static let a11ySetlistView = "a11y.setlist.view"
    static let a11ySetlistTitle = "a11y.setlist.title"
    static let a11ySetlistTitleHint = "a11y.setlist.title.hint"
    static let a11ySetlistNotes = "a11y.setlist.notes"
    static let a11ySetlistNotesHint = "a11y.setlist.notes.hint"
    static let a11ySetlistPerformanceDate = "a11y.setlist.performanceDate"
    static let a11ySetlistPerformanceDateHint = "a11y.setlist.performanceDate.hint"
    static let a11ySetlistEditHintEnabled = "a11y.setlist.edit.hint.enabled"
    static let a11ySetlistEditHintDisabled = "a11y.setlist.edit.hint.disabled"
    static let a11ySetlistShare = "a11y.setlist.share"
    static let a11ySetlistShareHint = "a11y.setlist.share.hint"
    static let a11ySetlistShareCloudKit = "a11y.setlist.shareCloudKit"
    static let a11ySetlistShareCloudKitHint = "a11y.setlist.shareCloudKit.hint"
    static let a11ySetlistExportPDF = "a11y.setlist.exportPDF"
    static let a11ySetlistExportPDFHint = "a11y.setlist.exportPDF.hint"
    static let a11ySetlistSheetMusic = "a11y.setlist.sheetMusic"
    static let a11ySetlistSheetMusicHint = "a11y.setlist.sheetMusic.hint"
    static let a11ySetlistItemDelete = "a11y.setlist.item.delete"
    static let a11ySetlistItemDeleteHint = "a11y.setlist.item.delete.hint"
    static let a11ySetlistItemSettings = "a11y.setlist.item.settings"
    static let a11ySetlistItemSettingsHint = "a11y.setlist.item.settings.hint"
    static let a11ySetlistItemAddDisabled = "a11y.setlist.item.add.disabled"
    static let a11ySetlistItemAddEnabled = "a11y.setlist.item.add.enabled"
    static let a11ySongInfoKey = "a11y.song.info.key"
    static let a11ySongInfoTempo = "a11y.song.info.tempo"
    static let a11ySongInfoTimeSignature = "a11y.song.info.timeSignature"
    static let a11ySongProperty = "a11y.song.property"
    static let a11ySongPropertyTempo = "a11y.song.property.tempo"
    static let a11ySongPropertyTimeSignature = "a11y.song.property.timeSignature"

    // MARK: - PDF Export
    static let pdfHeaderNotes = "pdf.header.notes"
    static let pdfStructure = "pdf.structure"
    static let pdfNotes = "pdf.notes"
    static let pdfKey = "pdf.key"
    static let pdfTempo = "pdf.tempo"
    static let pdfTimeSignature = "pdf.timeSignature"

    // MARK: - Song Count
    static let songsCount = "songs.count"
    static let songsCountSingular = "songs.count.singular"

    // MARK: - Add Song to Setlist
    static let addSongNoSongs = "addSong.noSongs"
    static let addSongNoSongsDesc = "addSong.noSongs.description"
    static let addSongNoResults = "addSong.noResults"
    static let addSongSelected = "addSong.selected"
    static let addSongDeselect = "addSong.deselect"
    static let addSongSelect = "addSong.select"
    static let addSongHintEmpty = "addSong.hint.empty"
    static let addSongHintAdd = "addSong.hint.add"

    // MARK: - Setlist Item Detail
    static let setlistItemOrder = "setlistItem.order"
    static let setlistItemNotes = "setlistItem.notes"
    static let setlistItemNotesPlaceholder = "setlistItem.notes.placeholder"

    // MARK: - Sheet Music View
    static let sheetMusicPage = "sheetMusic.page"
    static let sheetMusicImageOf = "sheetMusic.imageOf"
    static let sheetMusicOrder = "sheetMusic.order"

    // MARK: - Performance Mode
    static let performanceDarkModeOn = "performance.darkMode.on"
    static let performanceDarkModeOff = "performance.darkMode.off"

    // MARK: - Onboarding
    static let onboardingNext = "onboarding.next"
    static let onboardingStart = "onboarding.start"
    static let onboardingSkip = "onboarding.skip"
    static let onboardingPage1Title = "onboarding.page1.title"
    static let onboardingPage1Subtitle = "onboarding.page1.subtitle"
    static let onboardingPage1Description = "onboarding.page1.description"
    static let onboardingPage2Title = "onboarding.page2.title"
    static let onboardingPage2Subtitle = "onboarding.page2.subtitle"
    static let onboardingPage2Description = "onboarding.page2.description"
    static let onboardingPage3Title = "onboarding.page3.title"
    static let onboardingPage3Subtitle = "onboarding.page3.subtitle"
    static let onboardingPage3Description = "onboarding.page3.description"
}
