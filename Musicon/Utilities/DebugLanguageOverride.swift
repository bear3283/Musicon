//
//  DebugLanguageOverride.swift
//  Musicon
//
//  DEBUG 전용: 런타임 언어 전환 (App Store 스크린샷 촬영용).
//  Bundle.main 의 클래스를 교체(스위즐)해 선택한 .lproj 번들에서 문자열을 찾게 한다.
//  기존 모든 `.localized`(NSLocalizedString) / `Text("key")` 호출이 그대로 새 언어로 해석된다.
//  릴리스 빌드에는 전혀 포함되지 않는다 (#if DEBUG).
//

#if DEBUG
import SwiftUI
import Combine
import ObjectiveC

// MARK: - 지원 언어 (프로젝트 .lproj 폴더명과 일치해야 함)

enum DebugLanguage: String, CaseIterable, Identifiable {
    case korean = "ko"
    case english = "en"
    case spanish = "es"
    case portugueseBR = "pt-BR"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .korean:       return "한국어"
        case .english:      return "English"
        case .spanish:      return "Español"
        case .portugueseBR: return "Português (BR)"
        }
    }
}

// MARK: - 언어 매니저

@MainActor
final class DebugLanguageManager: ObservableObject {
    static let shared = DebugLanguageManager()
    private static let storageKey = "debugAppLanguageOverride"

    /// nil = 시스템 기본 언어
    @Published private(set) var languageCode: String?

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        languageCode = saved
        DebugLocalizedBundle.activate(languageCode: saved)
    }

    /// 루트 뷰 `.environment(\.locale,)` 용 (날짜/숫자 포맷 반영)
    var locale: Locale {
        languageCode.map(Locale.init(identifier:)) ?? Locale.current
    }

    /// 루트 뷰 `.id()` 강제 리빌드 키
    var refreshID: String { languageCode ?? "system" }

    /// 언어 설정. code 가 nil 이면 시스템 기본으로 복원.
    func set(_ code: String?) {
        languageCode = code
        if let code {
            UserDefaults.standard.set(code, forKey: Self.storageKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.storageKey)
        }
        DebugLocalizedBundle.activate(languageCode: code)
    }
}

// MARK: - Bundle 스위즐링

/// Bundle.main 의 런타임 클래스를 이 클래스로 교체해 문자열 조회를 가로챈다.
final class DebugLocalizedBundle: Bundle, @unchecked Sendable {
    nonisolated(unsafe) private static var overrideBundle: Bundle?
    nonisolated(unsafe) private static var didSwizzle = false

    override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String {
        if let override = DebugLocalizedBundle.overrideBundle {
            return override.localizedString(forKey: key, value: value, table: tableName)
        }
        return super.localizedString(forKey: key, value: value, table: tableName)
    }

    /// 선택한 언어의 .lproj 번들을 Bundle.main 에 연결. nil 이면 시스템 기본 복원.
    static func activate(languageCode: String?) {
        if !didSwizzle {
            object_setClass(Bundle.main, DebugLocalizedBundle.self)
            didSwizzle = true
        }
        if let code = languageCode,
           let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            overrideBundle = bundle
        } else {
            overrideBundle = nil
        }
    }
}

// MARK: - 설정 디버그 섹션 (iPhone/iPad 설정 List 에 재사용)

struct DebugLanguageSection: View {
    @ObservedObject private var manager = DebugLanguageManager.shared

    var body: some View {
        Section {
            ForEach(DebugLanguage.allCases) { lang in
                row(title: lang.displayName, isSelected: manager.languageCode == lang.rawValue) {
                    manager.set(lang.rawValue)
                }
            }
            row(title: "시스템 기본", isSelected: manager.languageCode == nil) {
                manager.set(nil)
            }
        } header: {
            Label("디버그 — 언어 (스크린샷용)", systemImage: "ladybug")
        } footer: {
            Text("DEBUG 빌드 전용. 선택하면 앱 언어가 즉시 바뀝니다.")
        }
    }

    @ViewBuilder
    private func row(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.brandAccent)
                        .fontWeight(.semibold)
                }
            }
            .contentShape(Rectangle())
        }
    }
}
#endif
