//
//  AdaptiveLayout.swift
//  Musicon
//
//  Created by Claude Code on 11/05/25.
//

import SwiftUI

/// 적응형 레이아웃 유틸리티
/// Size Class에 따라 UI 레이아웃을 조정합니다.
struct AdaptiveLayout {
    let horizontalSizeClass: UserInterfaceSizeClass?
    let verticalSizeClass: UserInterfaceSizeClass?

    /// 컴팩트 모드 (iPhone)
    var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    /// 레귤러 모드 (iPad)
    var isRegular: Bool {
        horizontalSizeClass == .regular
    }

    /// 그리드 컬럼 수
    var gridColumns: Int {
        if isRegular {
            return 3 // iPad: 3 columns
        } else {
            return 1 // iPhone: 1 column
        }
    }

    /// 콘텐츠 패딩
    var contentPadding: CGFloat {
        if isRegular {
            return Spacing.xl // iPad: 24pt
        } else {
            return Spacing.md // iPhone: 16pt
        }
    }

    /// 카드 패딩
    var cardPadding: CGFloat {
        if isRegular {
            return Spacing.lg // iPad: 20pt
        } else {
            return Spacing.md // iPhone: 16pt
        }
    }

    /// Master-Detail 레이아웃 사용 여부
    var shouldShowMasterDetail: Bool {
        isRegular
    }

    /// Grid 사용 여부
    var shouldUseGrid: Bool {
        isRegular
    }
}

/// Environment Key for AdaptiveLayout
private struct AdaptiveLayoutKey: EnvironmentKey {
    static let defaultValue = AdaptiveLayout(
        horizontalSizeClass: .compact,
        verticalSizeClass: .regular
    )
}

extension EnvironmentValues {
    var adaptiveLayout: AdaptiveLayout {
        get { self[AdaptiveLayoutKey.self] }
        set { self[AdaptiveLayoutKey.self] = newValue }
    }
}

/// View Extension for AdaptiveLayout
extension View {
    /// 현재 Size Class에 기반한 AdaptiveLayout을 Environment에 추가합니다.
    func provideAdaptiveLayout() -> some View {
        modifier(AdaptiveLayoutModifier())
    }
}

/// Modifier to inject AdaptiveLayout into Environment
private struct AdaptiveLayoutModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.verticalSizeClass) var verticalSizeClass

    func body(content: Content) -> some View {
        content
            .environment(\.adaptiveLayout, AdaptiveLayout(
                horizontalSizeClass: horizontalSizeClass,
                verticalSizeClass: verticalSizeClass
            ))
    }
}

/// Grid Item Helper
extension AdaptiveLayout {
    /// LazyVGrid용 컬럼 배열 생성
    var gridItems: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.md), count: gridColumns)
    }
}

/// Spacing Helper
extension AdaptiveLayout {
    /// 아이템 간 간격
    var itemSpacing: CGFloat {
        if isRegular {
            return Spacing.lg // iPad: 20pt
        } else {
            return Spacing.md // iPhone: 16pt
        }
    }

    /// 섹션 간 간격
    var sectionSpacing: CGFloat {
        if isRegular {
            return Spacing.xxl // iPad: 32pt
        } else {
            return Spacing.xl // iPhone: 24pt
        }
    }
}
