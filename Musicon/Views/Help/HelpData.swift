//
//  HelpData.swift
//  Musicon
//
//  자주 묻는 질문 (FAQ) 데이터 모델 + 콘텐츠.
//  Phase 1: 카테고리별 텍스트 가이드. Phase 2 에서 시뮬레이션 추가 예정.
//

import SwiftUI

// MARK: - Model

enum HelpCategory: String, CaseIterable, Identifiable {
    case song = "곡 관리"
    case setlist = "콘티 관리"
    case chord = "코드 / 필기"
    case sharing = "공유 / 동기화"
    case organize = "분류 / 정리"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .song:     return "music.note"
        case .setlist:  return "music.note.list"
        case .chord:    return "pianokeys"
        case .sharing:  return "square.and.arrow.up"
        case .organize: return "folder"
        }
    }
}

struct HelpArticle: Identifiable, Hashable {
    let id: String
    let category: HelpCategory
    let question: String
    let summary: String      // 1줄 요약 (리스트 row 의 subtitle)
    let body: [String]       // 단계별 또는 단락별 (배열)
    let tips: [String]       // 보조 팁
    let simulationKey: String? // Phase 2 용 placeholder

    /// 검색 매칭을 위한 결합 문자열
    var searchableText: String {
        ([question, summary] + body + tips).joined(separator: " ")
    }
}

// MARK: - Content

enum HelpContent {
    static let articles: [HelpArticle] = [
        // MARK: 곡 관리

        HelpArticle(
            id: "add-song",
            category: .song,
            question: "곡을 어떻게 추가하나요?",
            summary: "곡 목록 화면의 + 버튼으로 새 곡을 만들 수 있어요.",
            body: [
                "1. 하단 탭바에서 \"곡\" 탭을 선택합니다.",
                "2. 화면 우하단의 + 버튼을 탭합니다.",
                "3. 곡 제목, 키(Key), 템포(BPM), 박자를 입력합니다.",
                "4. 우상단의 \"저장\" 버튼을 탭하면 곡이 등록됩니다."
            ],
            tips: [
                "곡 제목만 입력해도 저장이 가능합니다. 나머지는 나중에 채울 수 있어요.",
                "악보 이미지와 곡 구조는 곡 상세 화면에서 추가합니다."
            ],
            simulationKey: "add-song"
        ),

        HelpArticle(
            id: "edit-song-info",
            category: .song,
            question: "곡 정보(제목·키·BPM 등)를 어떻게 수정하나요?",
            summary: "곡 상세에서 곡 정보 카드 우측 ✏️ 버튼으로 편집합니다.",
            body: [
                "1. 곡 목록에서 수정할 곡을 탭해 상세 화면으로 들어갑니다.",
                "2. 곡 정보 카드 우측 끝의 ✏️ 펜슬 아이콘을 탭합니다.",
                "3. 제목, 키, 템포, 박자, 유튜브 링크, 태그, 폴더를 자유롭게 변경합니다.",
                "4. 우측 상단의 \"완료\"를 탭하면 자동 저장됩니다."
            ],
            tips: [
                "곡 구조(섹션)는 구조 카드 안에서 별도로 편집합니다. 곡 정보 편집과 분리되어 있어요."
            ],
            simulationKey: "edit-song-info"
        ),

        HelpArticle(
            id: "add-sheet-music",
            category: .song,
            question: "악보 이미지나 PDF는 어떻게 추가하나요?",
            summary: "곡 상세의 \"이미지 추가\" 또는 \"PDF / 파일 추가\" 버튼으로 가져옵니다.",
            body: [
                "1. 곡 상세 화면에서 악보 카드까지 스크롤합니다.",
                "2. \"이미지 추가\" 버튼을 탭하면 사진 라이브러리가 열립니다.",
                "3. \"PDF / 파일 추가\" 버튼은 Files 앱에서 PDF·이미지를 가져옵니다.",
                "4. 여러 장을 한 번에 선택해도 자동으로 페이지 단위로 보관됩니다."
            ],
            tips: [
                "PDF 다중 페이지 파일은 각 페이지가 별도 악보 페이지로 변환됩니다.",
                "추가된 악보는 콘티에서 그대로 사용 가능합니다."
            ],
            simulationKey: "add-sheet-music"
        ),

        HelpArticle(
            id: "song-structure",
            category: .song,
            question: "곡 구조(Intro / Verse / Chorus...)는 어떻게 설정하나요?",
            summary: "구조 카드의 섹션 칩을 탭해 구조에 추가합니다.",
            body: [
                "1. 곡 상세 화면의 \"구조\" 카드로 이동합니다.",
                "2. 상단의 섹션 칩(V, C, P, B, I, O 등)을 탭하면 곡 구조에 차례로 추가됩니다.",
                "3. 펜슬(자율 섹션) 버튼으로 직접 이름을 정한 섹션도 만들 수 있습니다.",
                "4. 우측의 ↕ 화살표 버튼을 탭하면 순서 변경 모드가 활성화됩니다."
            ],
            tips: [
                "구조 편집은 곡 정보 편집과 분리되어 있어 한 번에 한 영역만 편집됩니다.",
                "섹션 컬러는 설정 > 라이브러리 관리 > 섹션 관리 에서 바꿀 수 있습니다."
            ],
            simulationKey: "song-structure"
        ),

        HelpArticle(
            id: "structure-grouping",
            category: .song,
            question: "같은 섹션이 연달아 나오면 \"V ×2\" 로 묶여 보여요. 어떻게 사용하나요?",
            summary: "연속 동일 섹션은 보기 모드에서 자동으로 묶이고, 순서 변경 시 개별로 펼쳐집니다.",
            body: [
                "1. 곡 구조에 같은 섹션을 연달아 추가하면(예: V → V → C → C → V → C → C) 자동으로 묶여 표시됩니다.",
                "2. 보기 모드에서는 \"V ×2 → C ×2 → V → C ×2\" 처럼 묶음 형태로 보여 한눈에 흐름을 파악할 수 있습니다.",
                "3. 우상단의 ↕ 순서 변경 버튼을 탭하면 개별 섹션으로 펼쳐집니다.",
                "4. 펼쳐진 상태에서 각 섹션을 따로 드래그·이름수정·삭제할 수 있습니다.",
                "5. 편집을 마치고 다시 보기 모드로 돌아가면 자동으로 다시 묶여 표시됩니다."
            ],
            tips: [
                "묶음 칩을 탭하면 그 묶음의 \"첫 번째\" 섹션의 이름 편집 시트가 열립니다.",
                "PDF / 공유 카드에서도 동일하게 묶음 표기로 출력됩니다.",
                "이름이나 색상이 다르면 묶이지 않으니, 의도적으로 분리하고 싶다면 라벨을 다르게 지정하세요(예: V1 / V2)."
            ],
            simulationKey: "structure-grouping"
        ),

        // MARK: 콘티 관리

        HelpArticle(
            id: "create-setlist",
            category: .setlist,
            question: "콘티를 만들고 곡을 추가하는 방법은?",
            summary: "콘티 탭 + 버튼으로 콘티 생성 후, 상세에서 곡을 추가합니다.",
            body: [
                "1. 하단 탭바의 \"콘티\" 탭으로 이동합니다.",
                "2. 우하단 + 버튼을 탭해 콘티 제목과 공연 날짜를 입력합니다.",
                "3. 생성된 콘티를 탭해 들어간 후 \"곡 추가하기\" 버튼을 누릅니다.",
                "4. 곡 목록에서 콘티에 넣을 곡을 선택합니다."
            ],
            tips: [
                "콘티에 추가된 곡은 원본 곡의 복사본이 아니라 참조입니다. 곡 정보 수정 시 콘티에서도 반영됩니다.",
                "콘티별로 메모(주의 사항·진행 멘트)를 따로 적을 수 있어요."
            ],
            simulationKey: "create-setlist"
        ),

        HelpArticle(
            id: "reorder-setlist",
            category: .setlist,
            question: "콘티 안에서 곡 순서를 어떻게 바꾸나요?",
            summary: "콘티 상세의 ✏️ 편집 모드에서 ≡ 핸들을 드래그합니다.",
            body: [
                "1. 콘티 상세 화면 우상단 ✏️ 편집 버튼을 탭합니다.",
                "2. 각 곡 좌측의 ≡ 핸들을 길게 눌러 드래그합니다.",
                "3. 원하는 위치로 옮긴 후 손을 떼면 순서가 저장됩니다.",
                "4. 편집을 마치면 \"완료\"를 탭하세요."
            ],
            tips: [
                "곡 제목을 좌측으로 스와이프하면 콘티에서 곡을 제거할 수 있습니다(원본 곡은 그대로)."
            ],
            simulationKey: "reorder-setlist"
        ),

        HelpArticle(
            id: "export-pdf",
            category: .setlist,
            question: "콘티를 PDF 로 내보내는 법은?",
            summary: "콘티 상세 우상단의 📄 PDF 메뉴에서 레이아웃을 선택합니다.",
            body: [
                "1. 콘티 상세 화면 우상단의 📄 PDF 아이콘을 탭합니다.",
                "2. \"가로 2단\" 또는 \"세로 1단\" 레이아웃 중 하나를 선택합니다.",
                "3. PDF 가 생성되면 자동으로 공유 시트가 떠 미리 보기, 저장, 메시지 전송 등이 가능합니다.",
                "4. PDF 에 포함될 정보(곡 메모·구조·핀 등)는 설정 > PDF 내보내기 설정에서 조정합니다."
            ],
            tips: [
                "악보가 있는 콘티는 PDF 안에 악보 이미지도 함께 포함됩니다."
            ],
            simulationKey: "export-pdf"
        ),

        // MARK: 코드 / 필기

        HelpArticle(
            id: "tap-tempo",
            category: .song,
            question: "탭 템포로 BPM을 맞추는 방법은?",
            summary: "🎵 버튼을 리듬에 맞춰 두드리면 BPM이 자동 계산됩니다.",
            body: [
                "1. 곡 상세 → ✏️ 편집 모드로 진입합니다.",
                "2. 피커 행 우측의 🎵 탭 템포 버튼을 찾습니다.",
                "3. 노래의 리듬에 맞춰 3회 이상 연속으로 탭합니다.",
                "4. 평균 간격이 계산되어 BPM 피커가 자동으로 맞춰집니다.",
                "5. 원하는 값이 나왔으면 손을 떼고 \"완료\"를 탭하세요."
            ],
            tips: [
                "처음 2탭은 기준을 잡는 데 사용되므로 3탭 이후부터 BPM이 안정됩니다.",
                "탭을 멈추면 마지막 계산값이 고정됩니다.",
                "탭 시 진동 피드백(햅틱)으로 리듬을 확인할 수 있어요."
            ],
            simulationKey: nil
        ),

        HelpArticle(
            id: "chord-picker-sound",
            category: .song,
            question: "조성(키) 피커를 돌리면 소리가 나는 건가요?",
            summary: "편집 모드에서 조성 피커를 돌려 멈추면 해당 코드 음이 자동으로 재생됩니다.",
            body: [
                "1. 곡 상세 또는 콘티 곡 상세의 ✏️ 편집 모드로 진입합니다.",
                "2. 조성(Key) 피커 휠을 손가락으로 돌립니다.",
                "3. 피커가 멈추고 약 0.25초 후 해당 음정의 피아노 코드 소리가 납니다.",
                "4. 이 기능은 설정 → '코드 피커 자동 재생' 토글로 켜고 끌 수 있습니다."
            ],
            tips: [
                "소리가 나지 않는다면 기기 볼륨을 확인하거나 측면 무음 스위치를 해제하세요.",
                "무음(Silent) 모드에서는 시스템 정책에 따라 소리가 나지 않을 수 있습니다.",
                "코드 미리듣기(🎹 버튼)와는 별개의 기능입니다 — 더 자세한 코드 탐색은 코드 미리듣기를 사용하세요."
            ],
            simulationKey: nil
        ),

        HelpArticle(
            id: "chord-preview",
            category: .chord,
            question: "코드 미리듣기는 어떻게 사용하나요?",
            summary: "곡/콘티 상세의 🎹 버튼으로 코드를 골라 재생합니다.",
            body: [
                "1. 곡 또는 콘티 상세 화면 우상단의 🎹 피아노 아이콘을 탭합니다.",
                "2. 좌측 ♭/♯ 토글로 음정 표기 방식을 선택합니다.",
                "3. \"심화\" 토글을 누르면 add9, m9, 7♭9 같은 확장 코드도 사용 가능합니다.",
                "4. 가운데 두 picker 에서 루트와 품질을 선택한 뒤 ▶ 재생 버튼을 누르세요.",
                "5. \"+ 진행\" 버튼으로 코드를 진행 빌더에 추가하고, 하단의 \"전체\" 버튼으로 진행 전체를 재생할 수 있습니다."
            ],
            tips: [
                "PiP 카드는 헤더의 빈 영역을 드래그해 위치를 옮길 수 있습니다.",
                "진행 칩을 탭하면 그 코드만 제거됩니다."
            ],
            simulationKey: "chord-preview"
        ),

        HelpArticle(
            id: "chord-pin",
            category: .chord,
            question: "악보 위에 코드 핀은 어떻게 다나요?",
            summary: "악보 보기 모드에서 코드 핀 편집을 활성화하고 위치를 탭합니다.",
            body: [
                "1. 곡 상세 화면 → 악보 이미지를 탭해 전체 화면 악보 보기 모드로 들어갑니다.",
                "2. 상단 도구 모음에서 \"코드 핀\" 아이콘을 탭해 편집 모드를 켭니다.",
                "3. 악보 위 원하는 위치를 탭하면 코드 선택 시트가 표시됩니다.",
                "4. 원하는 코드를 고른 후 시트를 닫으면 핀이 그 위치에 고정됩니다.",
                "5. 기존 핀을 드래그해서 위치를 미세 조정할 수 있습니다."
            ],
            tips: [
                "핀의 X 버튼으로 개별 핀을 삭제할 수 있어요.",
                "콘티에서도 같은 곡의 코드 핀이 자동 공유됩니다."
            ],
            simulationKey: "chord-pin"
        ),

        HelpArticle(
            id: "annotation",
            category: .chord,
            question: "악보에 필기는 어떻게 하나요?",
            summary: "악보 보기 모드의 필기 도구로 Apple Pencil 또는 손가락 필기가 가능합니다.",
            body: [
                "1. 악보 이미지를 탭해 전체 화면 보기 모드로 들어갑니다.",
                "2. 상단 도구 모음에서 \"필기\" 도구 아이콘을 탭합니다.",
                "3. PencilKit 도구 팔레트가 나타나면 펜·연필·형광펜 등을 선택해 필기합니다.",
                "4. 다른 곡으로 이동하거나 보기 모드를 닫으면 필기가 자동 저장됩니다."
            ],
            tips: [
                "필기는 디바이스 간 iCloud 로 자동 동기화됩니다.",
                "PDF 내보내기 시 필기를 포함하거나 제외할 수 있어요."
            ],
            simulationKey: "annotation"
        ),

        // MARK: 공유 / 동기화

        HelpArticle(
            id: "share-song",
            category: .sharing,
            question: "곡을 다른 사람에게 어떻게 공유하나요?",
            summary: "곡 상세의 📤 공유 버튼으로 URL 을 생성합니다.",
            body: [
                "1. 곡 상세 화면 우상단의 📤 공유 아이콘을 탭합니다.",
                "2. CloudKit 공유 URL 이 생성되어 공유 시트가 표시됩니다.",
                "3. 메시지·메일·링크 복사 등으로 받는 사람에게 전달합니다.",
                "4. 받는 사람은 URL 을 탭하면 앱이 자동으로 열리고 \"가져오기\" 확인 다이얼로그가 표시됩니다."
            ],
            tips: [
                "한 번에 여러 곡을 공유하려면 곡 목록에서 ☑️ 선택 모드를 켜고 여러 곡을 선택한 뒤 공유하세요.",
                "공유에 포함될 정보(악보·핀·필기 등)는 설정 > 공유 설정에서 조정할 수 있습니다."
            ],
            simulationKey: "share-song"
        ),

        HelpArticle(
            id: "icloud-sync",
            category: .sharing,
            question: "iCloud 로 다른 기기와 어떻게 동기화하나요?",
            summary: "iOS 설정에서 iCloud 로그인 후 자동 동기화됩니다.",
            body: [
                "1. iOS \"설정\" 앱 → 본인 Apple ID → iCloud 에 로그인되어 있는지 확인합니다.",
                "2. 같은 Apple ID 로 로그인된 iPhone·iPad 는 자동으로 데이터가 동기화됩니다.",
                "3. 앱 내 설정 > 공유 및 내보내기 > iCloud 동기화 항목에서 현재 상태를 확인할 수 있습니다.",
                "4. \"사용 가능\" 상태이면 정상 작동 중입니다."
            ],
            tips: [
                "처음 동기화 시 수 분 정도 걸릴 수 있어요. 네트워크에 연결된 상태로 잠시 기다리세요.",
                "iCloud 가 비활성화되어 있으면 데이터는 로컬에만 저장됩니다."
            ],
            simulationKey: "icloud-sync"
        ),

        HelpArticle(
            id: "receive-share",
            category: .sharing,
            question: "공유받은 곡/콘티는 어떻게 받나요?",
            summary: "받은 공유 URL 을 탭하면 앱이 자동으로 열리고 가져옵니다.",
            body: [
                "1. 메시지·메일 등에서 받은 공유 URL 을 탭합니다.",
                "2. Musicon 앱이 자동으로 열리고 \"가져오기\" 확인 다이얼로그가 표시됩니다.",
                "3. \"가져오기\" 를 누르면 곡(또는 콘티) 가 본인 라이브러리에 추가됩니다.",
                "4. 가져온 후 자유롭게 편집·수정할 수 있습니다."
            ],
            tips: [
                "공유받은 콘텐츠는 원본과 별개의 복사본이라 수정해도 보낸 사람에게 영향이 없습니다.",
                "URL 이 작동하지 않으면 보낸 사람에게 공유가 만료되었는지 확인하세요."
            ],
            simulationKey: "receive-share"
        ),

        // MARK: 분류 / 정리

        HelpArticle(
            id: "tag-management",
            category: .organize,
            question: "태그로 곡을 어떻게 분류하나요?",
            summary: "설정 > 태그 관리에서 태그를 만들고 곡 편집 시 적용합니다.",
            body: [
                "1. 설정 탭 → \"태그 관리\" 메뉴로 이동합니다.",
                "2. + 버튼으로 새 태그를 만들고 이름·색상을 지정합니다.",
                "3. 곡 상세 화면의 ✏️ 편집 모드 → 태그 추가 버튼을 탭합니다.",
                "4. 적용할 태그를 선택하면 곡 카드와 곡 목록에 태그 점이 표시됩니다."
            ],
            tips: [
                "곡 목록 좌상단의 필터 버튼으로 특정 태그의 곡만 볼 수 있습니다.",
                "태그 별 곡 수는 통계 화면에서 확인할 수 있어요."
            ],
            simulationKey: "tag-management"
        ),

        HelpArticle(
            id: "folder-organize",
            category: .organize,
            question: "폴더로 곡과 콘티를 어떻게 정리하나요?",
            summary: "설정 > 폴더 관리에서 폴더를 만들고 곡/콘티 편집 시 폴더를 지정합니다.",
            body: [
                "1. 설정 탭 → \"폴더 관리\" 메뉴로 이동합니다.",
                "2. + 버튼으로 새 폴더를 만들고 이름·아이콘·색상을 선택합니다.",
                "3. 폴더 안에 하위 폴더를 만들 수도 있습니다 (최대 2단계까지).",
                "4. 곡/콘티 편집 모드에서 폴더를 지정하면 그 폴더에 담깁니다."
            ],
            tips: [
                "필요한 폴더 구조는 \"테마별\" 또는 \"공연·연습용\" 등으로 자유롭게 구성할 수 있어요.",
                "폴더 삭제 시 그 안의 곡/콘티는 보관되며 폴더만 해제됩니다."
            ],
            simulationKey: "folder-organize"
        )
    ]

    /// 카테고리별 그룹화
    static func articles(in category: HelpCategory) -> [HelpArticle] {
        articles.filter { $0.category == category }
    }

    /// 검색
    static func search(_ query: String) -> [HelpArticle] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return articles
        }
        let lower = query.lowercased()
        return articles.filter { $0.searchableText.lowercased().contains(lower) }
    }
}
