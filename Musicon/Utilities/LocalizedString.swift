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
    static let setlistShareAction = "setlist.shareAction"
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
    static let songSheetMusicLoadingHint = "song.sheetMusic.loadingHint"
    static let songSheetMusicPhotoHint = "song.sheetMusic.photoHint"
    static let songSheetMusicFileHint = "song.sheetMusic.fileHint"
    static let songNotes = "song.notes"

    // MARK: - Music Properties
    static let musicKey = "music.key"
    static let musicTempo = "music.tempo"
    static let musicTempoBPM = "music.tempo.bpm"
    static let tapTempoA11y = "a11y.tap.tempo"
    static let tapTempoHint = "a11y.tap.tempo.hint"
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
    static let errorTitle = "error.title"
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
    static let folderBrowserToggleLayout = "folder.browser.toggleLayout"
    static let folderBrowserSetlistCount = "folder.browser.setlistCount"
    static let folderBrowserEmptySubfolders = "folder.browser.emptySubfolders"
    static let actionBack = "action.back"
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
    static let statisticsPerformanceCalendar = "statistics.performanceCalendar"
    static let statisticsCalendarLessLabel = "statistics.calendar.lessLabel"
    static let statisticsCalendarMoreLabel = "statistics.calendar.moreLabel"
    static let statisticsCalendarA11yHasEvent = "statistics.calendar.a11y.hasEvent"
    static let statisticsCalendarA11yNoEvent = "statistics.calendar.a11y.noEvent"

    // MARK: - Chord Preview
    static let chordPreviewTitle = "chord.preview.title"
    static let chordPreviewRootLabel = "chord.preview.root"
    static let chordPreviewQualityLabel = "chord.preview.quality"
    static let chordPreviewPlayButton = "chord.preview.play"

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
    static let tagFilterAll = "tag.filter.all"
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
    static let a11ySortMenu = "a11y.sortMenu"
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
    static let onboardingPage4Title = "onboarding.page4.title"
    static let onboardingPage4Subtitle = "onboarding.page4.subtitle"
    static let onboardingPage4Description = "onboarding.page4.description"

    // MARK: - Settings Navigation
    static let settingsSectionManage = "settings.sectionManage"
    static let settingsSectionManageDesc = "settings.sectionManageDesc"
    static let settingsSectionTemplate = "settings.sectionTemplate"
    static let settingsSectionTemplateDesc = "settings.sectionTemplateDesc"
    static let settingsPDFExport = "settings.pdfExport"
    static let settingsPDFExportDesc = "settings.pdfExportDesc"
    static let settingsIcloudSync = "settings.icloudSync"
    static let settingsHowToUse = "settings.howToUse"
    static let settingsAppVersion = "settings.appVersion"
    static let settingsAppInfo = "settings.appInfo"
    static let settingsInstagramContact = "settings.instagramContact"
    static let settingsAppStoreReview = "settings.appStoreReview"
    static let settingsSupport = "settings.support"
    static let settingsSupportFooter = "settings.supportFooter"
    static let settingsSetlistLayout = "settings.setlistLayout"
    static let settingsSetlistLayoutDesc = "settings.setlistLayoutDesc"
    static let settingsChordAutoSound = "settings.chordAutoSound"
    static let settingsChordAutoSoundDesc = "settings.chordAutoSoundDesc"
    static let settingsSetlistLayoutScroll = "settings.setlistLayout.scroll"
    static let settingsSetlistLayoutPager = "settings.setlistLayout.pager"

    // MARK: - Section Customization
    static let sectionInfoHeader = "section.infoHeader"
    static let sectionColorHeader = "section.colorHeader"
    static let sectionColorTapHint = "section.colorTapHint"
    static let sectionButtonDisplayText = "section.buttonDisplayText"
    static let sectionButtonDisplayDescription = "section.buttonDisplayDescription"
    static let sectionCreatedText = "section.createdText"
    static let sectionCreatedTextDescription = "section.createdTextDescription"
    static let sectionNameLabel = "section.nameLabel"
    static let sectionCustomSectionType = "section.customSectionType"
    static let sectionTypeFixedCustomHint = "section.typeFixedCustomHint"
    static let sectionButtonPreview = "section.buttonPreview"
    static let sectionCreatedPreview = "section.createdPreview"
    static let sectionButtonFallback = "section.buttonFallback"
    static let sectionUseDefaultIfEmpty = "section.useDefaultIfEmpty"
    static let sectionUseSameAsButton = "section.useSameAsButton"
    static let sectionOriginalValue = "section.originalValue"
    static let sectionResetDefault = "section.resetDefault"
    static let sectionResetDefaultFooter = "section.resetDefaultFooter"
    static let sectionResetDefaultConfirm = "section.resetDefaultConfirm"
    static let sectionResetDefaultMessage = "section.resetDefaultMessage"
    static let sectionClearAll = "section.clearAll"
    static let sectionClearAllHint = "section.clearAllHint"
    static let sectionClearAllTitle = "section.clearAllTitle"
    static let sectionClearAllMessage = "section.clearAllMessage"
    static let sectionClearAllAction = "section.clearAllAction"

    // MARK: - Quick Add
    static let quickAddTitle = "quickAdd.title"
    static let quickAddLabel = "quickAdd.label"
    static let quickAddButtonHint = "quickAdd.buttonHint"
    static let quickAddMaxExceeded = "quickAdd.maxExceeded"
    static let quickAddMaxMessage = "quickAdd.maxMessage"

    // MARK: - Custom Section Types
    static let customSectionEmpty = "customSection.empty"
    static let customSectionEmptyHint = "customSection.emptyHint"

    // MARK: - Section Templates
    static let templateNameHeader = "template.nameHeader"
    static let templateNamePlaceholder = "template.namePlaceholder"
    static let templateNameFooter = "template.nameFooter"
    static let templateSectionListHeader = "template.sectionListHeader"
    static let templateSectionListFooter = "template.sectionListFooter"
    static let templateCountFormat = "template.countFormat"
    static let templateDragHint = "template.dragHint"
    static let templateEmpty = "template.empty"
    static let templateEmptySave = "template.emptySave"
    static let templateSelectHeader = "template.selectHeader"
    static let templateSelectFooter = "template.selectFooter"
    static let templateApplyTitle = "template.applyTitle"
    static let templateApplyEmpty = "template.applyEmpty"
    static let templateApplyEmptyHint = "template.applyEmptyHint"
    static let templateEdit = "template.edit"
    static let templateNew = "template.new"
    static let templateDelete = "template.delete"
    static let templateDeleteConfirm = "template.deleteConfirm"
    static let templateDeleteMessage = "template.deleteMessage"
    static let templateEmptyPreview = "template.emptyPreview"
    static let templateAddSection = "template.addSection"

    // MARK: - PDF Export Settings
    static let pdfSettingsHeaderInfo = "pdf.settings.headerInfo"
    static let pdfSettingsHeaderInfoFooter = "pdf.settings.headerInfoFooter"
    static let pdfSettingsSetlistTitle = "pdf.settings.setlistTitle"
    static let pdfSettingsSetlistTitleDesc = "pdf.settings.setlistTitleDesc"
    static let pdfSettingsPerformanceDate = "pdf.settings.performanceDate"
    static let pdfSettingsPerformanceDateDesc = "pdf.settings.performanceDateDesc"
    static let pdfSettingsSetlistNotes = "pdf.settings.setlistNotes"
    static let pdfSettingsSetlistNotesDesc = "pdf.settings.setlistNotesDesc"
    static let pdfSettingsSongBasicInfo = "pdf.settings.songBasicInfo"
    static let pdfSettingsSongBasicInfoFooter = "pdf.settings.songBasicInfoFooter"
    static let pdfSettingsSongNumber = "pdf.settings.songNumber"
    static let pdfSettingsSongNumberDesc = "pdf.settings.songNumberDesc"
    static let pdfSettingsSongTitle = "pdf.settings.songTitle"
    static let pdfSettingsSongTitleDesc = "pdf.settings.songTitleDesc"
    static let pdfSettingsSongDetailInfo = "pdf.settings.songDetailInfo"
    static let pdfSettingsSongDetailInfoFooter = "pdf.settings.songDetailInfoFooter"
    static let pdfSettingsKey = "pdf.settings.key"
    static let pdfSettingsKeyDesc = "pdf.settings.keyDesc"
    static let pdfSettingsTempo = "pdf.settings.tempo"
    static let pdfSettingsTempoDesc = "pdf.settings.tempoDesc"
    static let pdfSettingsTimeSignature = "pdf.settings.timeSignature"
    static let pdfSettingsTimeSignatureDesc = "pdf.settings.timeSignatureDesc"
    static let pdfSettingsSongStructure = "pdf.settings.songStructure"
    static let pdfSettingsSongStructureDesc = "pdf.settings.songStructureDesc"
    static let pdfSettingsSongNotes = "pdf.settings.songNotes"
    static let pdfSettingsSongNotesDesc = "pdf.settings.songNotesDesc"
    static let pdfSettingsPinSize = "pdf.settings.pinSize"
    static let pdfSettingsPinSizeDesc = "pdf.settings.pinSizeDesc"
    static let pdfSettingsPinSection = "pdf.settings.pinSection"
    static let pdfSettingsPinSectionFooter = "pdf.settings.pinSectionFooter"
    static let pdfSettingsResetFooter = "pdf.settings.resetFooter"
    static let pdfSettingsNavTitle = "pdf.settings.navTitle"
    static let pdfPinVerySmall = "pdf.pin.verySmall"
    static let pdfPinSmall = "pdf.pin.small"
    static let pdfPinNormal = "pdf.pin.normal"
    static let pdfPinLarge = "pdf.pin.large"
    static let pdfPinVeryLarge = "pdf.pin.veryLarge"
    static let pdfPinMax = "pdf.pin.max"

    // MARK: - Song Info Section
    static let songInfoTitle = "song.info.title"
    static let songInfoTitleLabel = "song.info.titleLabel"
    static let songYoutubeLink = "song.youtubeLink"
    static let songYoutubePlaceholder = "song.youtubePlaceholder"
    static let songYoutubeView = "song.youtubeView"
    static let songYoutubeViewHint = "song.youtubeViewHint"
    static let songTagLabel = "song.tagLabel"
    static let songTagAdd = "song.tagAdd"
    static let songClassify = "song.classify"

    // MARK: - Song Structure Section
    static let structureTitle = "structure.title"
    static let structureEmpty = "structure.empty"
    static let structureEmptyHint = "structure.emptyHint"
    static let structureDragHint = "structure.dragHint"
    static let structureApplyTemplate = "structure.applyTemplate"
    static let structureApplyTemplateHint = "structure.applyTemplateHint"
    static let structureAddFreeSection = "structure.addFreeSection"
    static let structureAddFreeSectionHint = "structure.addFreeSectionHint"
    static let structureReorder = "structure.reorder"
    static let structureReorderDone = "structure.reorderDone"
    static let structureReorderHint = "structure.reorderHint"
    static let structureReorderDoneHint = "structure.reorderDoneHint"

    // MARK: - Sheet Music Section
    static let sheetMusicImageLimitTitle = "sheetMusic.imageLimitTitle"
    static let sheetMusicImageLimitMessage = "sheetMusic.imageLimitMessage"
    static let sheetMusicSectionTitle = "sheetMusic.sectionTitle"
    static let sheetMusicSectionEmpty = "sheetMusic.sectionEmpty"
    static let sheetMusicSectionEmptyHint = "sheetMusic.sectionEmptyHint"
    static let sheetMusicAddFromSource = "sheetMusic.addFromSource"
    static let sheetMusicAddFromSourceHint = "sheetMusic.addFromSourceHint"
    static let sheetMusicPhotoButton = "sheetMusic.photoButton"
    static let sheetMusicFileButton = "sheetMusic.fileButton"
    static let sheetMusicDeleteTitle = "sheetMusic.deleteTitle"
    static let sheetMusicDeleteMessage = "sheetMusic.deleteMessage"
    static let sheetMusicFromOriginal = "sheetMusic.fromOriginal"
    static let sheetMusicPinEditDone = "sheetMusic.pinEditDone"
    static let sheetMusicPinAdd = "sheetMusic.pinAdd"
    static let sheetMusicImportPin = "sheetMusic.importPin"
    static let sheetMusicChordPinAdd = "sheetMusic.chordPin.add"
    static let sheetMusicChordPinDone = "sheetMusic.chordPin.done"
    static let sheetMusicChordPinPlaceHint = "sheetMusic.chordPin.placeHint"
    static let sheetMusicAnnotateAdd = "sheetMusic.annotate.add"
    static let sheetMusicAnnotateDone = "sheetMusic.annotate.done"
    static let sheetMusicAnnotateClearTitle = "sheetMusic.annotate.clearTitle"
    static let sheetMusicAnnotateClearMessage = "sheetMusic.annotate.clearMessage"
    static let sheetMusicPerformanceExitTitle = "sheetMusic.performance.exitTitle"
    static let sheetMusicPerformanceExitMessage = "sheetMusic.performance.exitMessage"
    static let sheetMusicPerformanceExitConfirm = "sheetMusic.performance.exitConfirm"

    // MARK: - Setlist Info Section
    static let setlistInfoTitle = "setlist.info.title"
    static let setlistSongCountFormat = "setlist.songCountFormat"
    static let setlistTitleLabel = "setlist.titleLabel"
    static let setlistNotesLabel = "setlist.notesLabel"
    static let setlistNotesPlaceholder = "setlist.notesPlaceholder"
    static let setlistTagLabel = "setlist.tagLabel"
    static let setlistTagAdd = "setlist.tagAdd"
    static let setlistSongsHeader = "setlist.songsHeader"
    static let setlistSongsEmptyHint = "setlist.songsEmptyHint"
    static let setlistSongAdd = "setlist.songAdd"
    static let setlistDuplicate = "setlist.duplicate"
    static let setlistDuplicateSuccess = "setlist.duplicateSuccess"
    static let setlistDuplicateSuccessMessage = "setlist.duplicateSuccessMessage"
    static let setlistMoreMenu = "setlist.moreMenu"
    static let setlistMoreMenuHint = "setlist.moreMenuHint"
    static let setlistShareError = "setlist.shareError"
    static let setlistSharedFrom = "setlist.sharedFrom"

    // MARK: - Setlist Song Card
    static let setlistCardSongEdit = "setlistCard.songEdit"
    static let setlistCardSongEditHint = "setlistCard.songEditHint"
    static let setlistCardDeleteTitle = "setlistCard.deleteTitle"
    static let setlistCardDeleteMessage = "setlistCard.deleteMessage"

    // MARK: - Setlist Item Detail
    static let setlistItemOriginalSong = "setlistItem.originalSong"
    static let setlistItemOriginalSongHint = "setlistItem.originalSongHint"

    // MARK: - Select Songs for New Setlist
    static let selectSongsTitle = "selectSongs.title"
    static let selectSongsEmpty = "selectSongs.empty"
    static let selectSongsEmptyHint = "selectSongs.emptyHint"
    static let selectSongsSearch = "selectSongs.search"
    static let selectSongsNoResults = "selectSongs.noResults"
    static let selectSongsSongsHeader = "selectSongs.songsHeader"
    static let selectSongsSongCountFormat = "selectSongs.songCountFormat"

    // MARK: - Tag/Folder Selection
    static let tagSearchPlaceholder = "tag.searchPlaceholder"
    static let tagSearchResults = "tag.searchResults"
    static let tagSearchNoResults = "tag.searchNoResults"
    static let tagNotUsed = "tag.notUsed"
    static let tagSongCount = "tag.songCount"
    static let tagSetlistCount = "tag.setlistCount"
    static let tagPreview = "tag.preview"
    static let tagColorSelectA11y = "tag.colorSelectA11y"
    static let folderSelectTapHint = "folder.selectTapHint"
    static let folderRemoveTapHint = "folder.removeTapHint"
    static let tagSelectTapHint = "tag.selectTapHint"
    static let tagRemoveTapHint = "tag.removeTapHint"

    // MARK: - Statistics Extended
    static let statisticsTopSongsInSetlists = "statistics.topSongsInSetlists"
    static let statisticsNoSongsInSetlists = "statistics.noSongsInSetlists"
    static let statisticsUsageCount = "statistics.usageCount"

    // MARK: - Song List Selection Mode
    static let songListSelectMode = "songList.selectMode"
    static let songListDeselectMode = "songList.deselectMode"
    static let songListSelectedCount = "songList.selectedCount"
    static let songListSelectAll = "songList.selectAll"
    static let songListDeselectAll = "songList.deselectAll"
    static let songListShare = "songList.share"

    // MARK: - Share/Import
    static let shareInviteTitle = "share.inviteTitle"
    static let shareInviteMessage = "share.inviteMessage"
    static let shareAcceptTitle = "share.acceptTitle"
    static let shareAcceptButton = "share.acceptButton"
    static let shareDeclineButton = "share.declineButton"
    static let shareAccepting = "share.accepting"
    static let shareAcceptFailTitle = "share.acceptFailTitle"
    static let shareAcceptSuccessTitle = "share.acceptSuccessTitle"
    static let shareAcceptSuccessMessage = "share.acceptSuccessMessage"
    static let shareOtherUser = "share.otherUser"
    static let shareItemGeneric = "share.itemGeneric"
    static let importSong = "import.song"
    static let importSetlist = "import.setlist"
    static let importSongBundle = "import.songBundle"
    static let importConfirm = "import.confirm"
    static let importConfirmSingle = "import.confirmSingle"
    static let importErrorTitle = "import.errorTitle"
    static let importOk = "import.ok"

    // MARK: - Pin Edit
    static let pinDelete = "pin.delete"
    static let pinDeleteConfirm = "pin.deleteConfirm"
    static let pinTypePicker = "pin.typePicker"
    static let pinDirectInput = "pin.directInput"

    // MARK: - Section Label Input
    static let sectionLabelInputFooter = "section.labelInput.footer"

    // MARK: - Section Edit View
    static let sectionEditTitle = "section.edit.title"
    static let sectionNumberOptional = "section.number.optional"
    static let sectionNumberPlaceholder = "section.number.placeholder"
    static let sectionNumberFooter = "section.number.footer"
    static let sectionDeleteConfirmMessage = "section.delete.confirmMessage"
    static let sectionTypePicker = "section.type.picker"
    static let sectionCustomNameInput = "section.customName.input"

    // MARK: - Section Templates (Apply)
    static let templateApplySetTitle = "template.applySet.title"
    static let templateSetEmpty = "template.set.empty"
    static let templateSetEmptyHint = "template.set.emptyHint"
    static let templateSetSelectHeader = "template.set.selectHeader"
    static let templateSetSelectFooter = "template.set.selectFooter"
    static let templateSetSaveFirst = "template.set.saveFirst"

    // MARK: - Setlist Info
    static let setlistInfoTitleHeader = "setlist.info.titleHeader"
    static let setlistInfoTitlePlaceholderInput = "setlist.info.titlePlaceholder"
    static let setlistInfoPerformanceDateHeader = "setlist.info.performanceDateHeader"
    static let setlistInfoNotesHeader = "setlist.info.notesHeader"
    static let setlistInfoNotesPlaceholderInput = "setlist.info.notesPlaceholder"
    static let setlistInfoTagHeader = "setlist.info.tagHeader"
    static let setlistInfoTagAdd = "setlist.info.tagAdd"

    // MARK: - Setlist Songs
    static let setlistSongListHeader = "setlist.songList.header"
    static let setlistSongListEmpty = "setlist.songList.empty"
    static let setlistSongListEmptyHint = "setlist.songList.emptyHint"
    static let setlistSongAddButton = "setlist.songAdd.button"
    static let setlistSongSelectTitle = "setlist.songSelect.title"

    // MARK: - Setlist Detail Actions
    static let setlistDuplicateAction = "setlist.duplicate.action"
    static let setlistMoreMenuLabel = "setlist.moreMenu.label"
    static let setlistMoreMenuA11yHint = "setlist.moreMenu.a11yHint"
    static let setlistDuplicateAlertTitle = "setlist.duplicate.alert.title"
    static let setlistDuplicateAlertConfirm = "setlist.duplicate.alert.confirm"
    static let setlistDuplicateSuffix = "setlist.duplicate.suffix"

    // MARK: - Song Duplication
    static let songDuplicateAction = "song.duplicate.action"
    static let songDuplicateSuffix = "song.duplicate.suffix"
    static let songDuplicateTitle = "song.duplicate.title"
    static let songDuplicateFooter = "song.duplicate.footer"
    static let songDuplicateAlertTitle = "song.duplicate.alert.title"
    static let songDuplicateAlertConfirm = "song.duplicate.alert.confirm"
    static let songDuplicateSuccessMessage = "song.duplicateSuccessMessage"
    static let setlistShareFromApp = "setlist.share.fromApp"
    static let setlistShareErrorTitle = "setlist.share.errorTitle"
    static let setlistSongListSectionHeader = "setlist.songListSection.header"

    // MARK: - Setlist Song Card Actions
    static let setlistSongEditLabel = "setlist.song.editLabel"
    static let setlistSongEditHint = "setlist.song.editHint"
    static let setlistSongDeleteLabel = "setlist.song.deleteLabel"
    static let setlistSongDeleteConfirmMessage = "setlist.song.deleteConfirmMessage"
    // 콘티 곡 → 새 곡으로 저장(승격)
    static let setlistSaveAsSong = "setlist.saveAsSong"
    static let setlistSaveAsSongHint = "setlist.saveAsSong.hint"
    static let setlistSaveAsSongSuccess = "setlist.saveAsSong.success"
    static let setlistSaveAsSongTitleFormat = "setlist.saveAsSong.titleFormat"

    // MARK: - Setlist Item Detail
    static let setlistItemOriginalSongView = "setlistItem.originalSong.view"
    static let setlistItemOriginalSongHintNav = "setlistItem.originalSong.hintNav"

    // MARK: - Structure Section (Setlist Item)
    static let structureClearAll = "structure.clearAll"
    static let structureClearAllHint = "structure.clearAll.hint"
    static let structureClearAllAlertTitle = "structure.clearAll.alert.title"
    static let structureClearAllAlertMessage = "structure.clearAll.alert.message"
    static let structureClearAllAlertAction = "structure.clearAll.alert.action"
    static let structureDragHintMessage = "structure.drag.hintMessage"
    static let structureFreeSectionAdd = "structure.freeSection.add"
    static let structureFreeSectionAddHint = "structure.freeSection.add.hint"
    static let structureSectionDeleteA11y = "structure.section.delete.a11y"

    // MARK: - Sheet Music (Setlist Item)
    static let sheetMusicEmpty = "sheetMusic.empty"
    static let sheetMusicEmptyFromOriginal = "sheetMusic.empty.fromOriginal"
    static let sheetMusicImageA11y = "sheetMusic.image.a11y"
    static let sheetMusicImageZoomHint = "sheetMusic.image.zoomHint"
    static let sheetMusicViewerTitle = "sheetMusic.viewer.title"
    static let sheetMusicImportPinA11y = "sheetMusic.importPin.a11y"
    static let sheetMusicPinEditDoneA11y = "sheetMusic.pinEditDone.a11y"
    static let sheetMusicPinAddA11y = "sheetMusic.pinAdd.a11y"

    // MARK: - Pin Edit
    static let pinEditHint = "pin.edit.hint"
    static let pinDirectInputPlaceholder = "pin.directInput.placeholder"
    static let pinDeleteA11y = "pin.delete.a11y"
    static let pinDeleteConfirmMessage = "pin.deleteConfirmMessage"

    // MARK: - Tag & Folder Chips Accessibility
    static let chipFolderA11yLabel = "chip.folder.a11yLabel"
    static let chipTagA11yLabel = "chip.tag.a11yLabel"
    static let chipSelectHint = "chip.select.hint"
    static let chipRemoveFolderHint = "chip.removeFolderHint"
    static let chipRemoveTagHint = "chip.removeTagHint"

    // MARK: - Tag Selection Search
    static let tagSearchNoResultsText = "tag.searchNoResultsText"

    // MARK: - Song Classification (Create)
    static let songClassifyHeader = "song.classify.header"
    static let songTagHeader = "song.tag.header"
    static let songTagAddButton = "song.tag.addButton"
    static let songYoutubeLinkHeader = "song.youtubeLink.header"
    static let songYoutubePlaceholderInput = "song.youtubeLink.placeholder"
    static let sheetMusicLoadingHint = "sheetMusic.loading.hint"
    static let sheetMusicSelectHint = "sheetMusic.select.hint"
    static let sheetMusicFileSelectHint = "sheetMusic.fileSelect.hint"

    // MARK: - Song List Selection Mode
    static let songListSelectCancel = "songList.selectCancel"
    static let songListSelectToggle = "songList.selectToggle"
    static let songListSelectedCountLabel = "songList.selectedCountLabel"
    static let songListSelectAllLabel = "songList.selectAllLabel"
    static let songListDeselectAllLabel = "songList.deselectAllLabel"
    static let songListShareLabel = "songList.shareLabel"
    static let songListShareCountTitle = "songList.shareCountTitle"

    // MARK: - Accept Share View
    static let shareInviteTypeTitle = "share.invite.typeTitle"
    static let shareInviteSenderMessage = "share.invite.senderMessage"
    static let shareAcceptingProgress = "share.accepting.progress"
    static let shareAcceptAction = "share.accept.action"
    static let shareDeclineAction = "share.decline.action"
    static let shareFailTitle = "share.fail.title"
    static let shareSuccessAddedMessage = "share.success.addedMessage"

    // MARK: - Import Alert
    static let importAlertTitleSong = "import.alert.title.song"
    static let importAlertTitleSetlist = "import.alert.title.setlist"
    static let importAlertTitleBundle = "import.alert.title.bundle"
    static let importAlertTitle = "import.alert.title"
    static let importAlertMessage = "import.alert.message"
    static let importAlertMessageSingle = "import.alert.message.single"
    static let importErrorAlertTitle = "import.error.alert.title"
    static let importDisplayNameSong = "import.displayName.song"
    static let importDisplayNameSetlist = "import.displayName.setlist"
    static let importDisplayNameBundle = "import.displayName.bundle"
    static let importConfirmAction = "import.confirm.action"
    static let importErrorConfirm = "import.error.confirm"

    // MARK: - Setlist Song Simple Card Accessibility
    static let songSimpleCardKey = "a11y.songCard.key"
    static let songSimpleCardTempo = "a11y.songCard.tempo"
    static let songSimpleCardTimeSignature = "a11y.songCard.timeSignature"

    // MARK: - iPad Settings
    static let settingsSectionManageLabel = "settings.sectionManage.label"
    static let settingsSectionManageDescLabel = "settings.sectionManageDesc.label"
    static let settingsSectionTemplateLabel = "settings.sectionTemplate.label"
    static let settingsSectionTemplateDescLabel = "settings.sectionTemplateDesc.label"
    static let settingsPDFExportLabel = "settings.pdfExport.label"
    static let settingsPDFExportDescLabel = "settings.pdfExportDesc.label"
    static let settingsIcloudSyncLabel = "settings.icloudSync.label"
    static let settingsHowToUseLabel = "settings.howToUse.label"
    static let settingsAppVersionLabel = "settings.appVersion.label"
    static let settingsAppInfoHeader = "settings.appInfo.header"
    static let settingsInstagramContactLabel = "settings.instagramContact.label"
    static let settingsAppStoreReviewLabel = "settings.appStoreReview.label"
    static let settingsSupportHeader = "settings.support.header"
    static let settingsSupportFooterText = "settings.support.footerText"
}
