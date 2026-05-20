//
//  PerformanceHUD.swift
//  Musicon
//
//  공연 모드 하단 페이지 인디케이터 + 좌/우 페이지 이동 버튼.
//

import SwiftUI

struct PerformanceHUD: View {
    @Binding var currentPage: Int
    let totalPages: Int

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation {
                    if currentPage > 0 { currentPage -= 1 }
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .disabled(currentPage == 0)
            .opacity(currentPage == 0 ? 0.3 : 1.0)

            Text("\(currentPage + 1) / \(totalPages)")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())

            Button {
                withAnimation {
                    if currentPage < totalPages - 1 { currentPage += 1 }
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .disabled(currentPage == totalPages - 1)
            .opacity(currentPage == totalPages - 1 ? 0.3 : 1.0)
        }
        .padding(.bottom, 50)
        .transition(.opacity)
    }
}
