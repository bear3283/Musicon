//
//  ChordPickerAutoSound.swift
//  Musicon
//
//  코드/조성 wheel 피커를 돌려 멈추면 해당 코드를 자동 재생하는 공용 modifier.
//  - debounce(0.25초): wheel 이 도는 동안 onChange 가 연속 발생 → 멈춘 뒤 한 번만 재생
//  - 등장 직후(onAppear 의 초기값 세팅)에는 재생하지 않도록 armed 지연
//  - 설정("chordPickerAutoSound", 기본 ON)으로 끌 수 있음. 무음 스위치는 시스템이 존중
//

import SwiftUI

extension View {
    /// wheel 피커 값이 바뀌고 멈추면 해당 코드를 자동 재생한다.
    /// - Parameters:
    ///   - root: 코드 루트 (예: "C", "Eb")
    ///   - quality: 코드 품질 (예: "", "m", "maj7"). 조성 picker 는 "" 사용
    ///   - suppress: 자동 재생을 막아야 할 때(예: 진행 재생 중) true
    func chordPickerAutoSound(root: String, quality: String, suppress: Bool = false) -> some View {
        modifier(ChordPickerAutoSoundModifier(root: root, quality: quality, suppress: suppress))
    }
}

private struct ChordPickerAutoSoundModifier: ViewModifier {
    let root: String
    let quality: String
    let suppress: Bool

    @AppStorage("chordPickerAutoSound") private var autoSoundEnabled = true
    @State private var armed = false
    @State private var debounceTask: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .onAppear {
                // 등장 직후의 초기값 onChange 는 무시 (사용자 조작만 재생)
                Task {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    armed = true
                }
            }
            .onDisappear {
                debounceTask?.cancel()
                debounceTask = nil
                armed = false
            }
            .onChange(of: root + "|" + quality) { _, _ in
                guard autoSoundEnabled, armed, !suppress else { return }
                debounceTask?.cancel()
                let r = root
                let q = quality
                debounceTask = Task {
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    guard !Task.isCancelled else { return }
                    ChordSoundPlayer.shared.playForced(root: r, quality: q)
                }
            }
    }
}
