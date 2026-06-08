//
//  ChordSoundHintView.swift
//  Musicon
//
//  조성 피커 아래에 표시되는 소리 안내 배너.
//  - 앱 볼륨(출력)이 0이거나, 처음 코드 피커 편집을 여는 시점에 한 번 보여준다.
//  - "이해했어요" 버튼으로 영구 숨김 가능.
//

import AVFoundation
import SwiftUI

struct ChordSoundHintView: View {
    // 영구 숨김 여부 (한 번 닫으면 다시 안 나옴)
    @AppStorage("chordSoundHintDismissed") private var dismissed = false
    @AppStorage("chordPickerAutoSound") private var autoSoundEnabled = true

    // 현재 디바이스 출력 볼륨 (0.0 ~ 1.0)
    @State private var outputVolume: Float = AVAudioSession.sharedInstance().outputVolume

    var body: some View {
        // 자동 소리가 꺼져있거나, 사용자가 닫은 경우 숨김
        if !dismissed && autoSoundEnabled && shouldShow {
            HStack(spacing: Spacing.sm) {
                Image(systemName: outputVolume == 0 ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(outputVolume == 0 ? Color.orange : Color.brandAccent)

                Text(hintText)
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)

                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        dismissed = true
                    }
                } label: {
                    Text("이해했어요")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.brandAccent)
                }
            }
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(
                (outputVolume == 0 ? Color.orange : Color.brandAccent).opacity(0.08)
            )
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.small))
            .transition(.opacity.combined(with: .move(edge: .top)))
            .onAppear {
                updateVolume()
            }
        }
    }

    // MARK: - Private

    private var shouldShow: Bool {
        // 볼륨이 0이면 항상 표시 (닫기 전까지)
        // 볼륨이 있어도 dismissed 가 false 이면 처음 한 번은 보여줌
        true
    }

    private var hintText: String {
        if outputVolume == 0 {
            return "조성 피커를 돌리면 코드 소리가 납니다. 지금은 볼륨이 꺼져 있어요 — 볼륨을 올리거나 무음 스위치를 해제하세요."
        } else {
            return "조성 피커를 돌려 멈추면 코드 소리가 납니다. 소리가 나지 않으면 볼륨이나 무음 스위치를 확인하세요."
        }
    }

    private func updateVolume() {
        outputVolume = AVAudioSession.sharedInstance().outputVolume
    }
}
