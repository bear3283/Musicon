//
//  TrailingScrollFade.swift
//  Musicon
//
//  가로 스크롤 바가 잘렸다는 걸 알려주는 오른쪽 끝 페이드.
//

import SwiftUI

extension View {
    /// 가로 스크롤 영역의 오른쪽 끝을 짧게 페이드해 "더 있음"을 알린다.
    ///
    /// 빠른 추가 버튼 바처럼 항목 수가 가변인 가로 ScrollView에 붙인다.
    /// 기본 섹션이 8개가 되면서 마지막 버튼(T)과 자율 섹션 추가 버튼이 화면 밖으로
    /// 밀리는데, 잘렸다는 신호가 전혀 없어 사용자가 존재 자체를 모르는 문제를 막는다.
    ///
    /// 넘침 여부를 따로 측정하지 않는다 — 콘텐츠가 뷰포트보다 짧으면 페이드가 걸리는
    /// 구간이 빈 공간이라 아무것도 흐려지지 않기 때문이다. 덕분에 상태 없이 동작한다.
    ///
    /// - Parameter width: 페이드 구간 폭. 뷰포트 폭에 비례시키지 않고 고정값을 쓴다.
    ///   비율로 잡으면 좁은 기기에서 버튼 하나가 통째로 흐려진다.
    func trailingScrollFade(width: CGFloat = 18) -> some View {
        mask(
            HStack(spacing: 0) {
                Rectangle()
                LinearGradient(
                    colors: [Color.black, Color.black.opacity(0)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: width)
            }
        )
    }
}
