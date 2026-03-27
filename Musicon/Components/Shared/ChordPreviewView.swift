//
//  ChordPreviewView.swift
//  Musicon
//
//  코드 | 변주 | 재생 버튼 — 코드 소리 미리 듣기
//  SongInfoSection 및 SetlistItemOrderAndInfoSection에서 사용
//

import SwiftUI

struct ChordPreviewView: View {
    /// 외부에서 초기 루트 음을 전달 (예: song.key → "C", "Am" 등)
    var initialRoot: String = "C"

    @State private var selectedRoot = "C"
    @State private var selectedQuality = ""
    @ObservedObject private var player: ChordSoundPlayer = .shared

    // 루트 음 12개 (flat 기반 — ChordAnalyzer와 동일)
    private let roots = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]

    // 변주 목록 (표시명, 내부값)
    private let qualities: [(display: String, value: String)] = [
        ("Major", ""),
        ("m", "m"),
        ("7", "7"),
        ("maj7", "maj7"),
        ("m7", "m7"),
        ("dim", "dim"),
        ("aug", "aug"),
        ("sus2", "sus2"),
        ("sus4", "sus4"),
        ("m7b5", "m7b5"),
        ("dim7", "dim7"),
        ("mM7", "mM7"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(LocalizedString.chordPreviewTitle.localized)
                .font(.labelMedium)
                .foregroundStyle(Color.textSecondary)

            HStack(spacing: 0) {
                // 코드 피커
                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.chordPreviewRootLabel.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.chordPreviewRootLabel.localized, selection: $selectedRoot) {
                        ForEach(roots, id: \.self) { root in
                            Text(root).tag(root)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                }
                .frame(maxWidth: .infinity)

                // 변주 피커
                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.chordPreviewQualityLabel.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.chordPreviewQualityLabel.localized, selection: $selectedQuality) {
                        ForEach(qualities, id: \.value) { q in
                            Text(q.display).tag(q.value)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                }
                .frame(maxWidth: .infinity)

                // 재생 버튼
                VStack(spacing: Spacing.xs) {
                    Text(" ")
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)

                    Button {
                        player.play(root: selectedRoot, quality: selectedQuality)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(player.isPlaying ? Color(.systemGray3) : Color.accentGold)
                                .frame(width: 52, height: 52)

                            if player.isPlaying {
                                ProgressView()
                                    .scaleEffect(0.85)
                                    .tint(.white)
                            } else {
                                Image(systemName: "play.fill")
                                    .font(.title3)
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .disabled(player.isPlaying)
                    .accessibilityLabel(LocalizedString.chordPreviewPlayButton.localized)
                    .accessibilityHint("\(selectedRoot)\(selectedQuality) 코드 재생")
                }
                .padding(.horizontal, DeviceType.isIPad ? 16 : 10)
            }
            .frame(height: DeviceType.isIPad ? 120 : 100)
            .padding(.horizontal, DeviceType.isIPad ? 12 : 6)
            .padding(.vertical, DeviceType.isIPad ? 12 : 8)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        }
        .onAppear {
            selectedRoot = ChordAnalyzer.normalizedRoot(initialRoot)
        }
    }
}

#Preview {
    VStack(spacing: 24) {
        ChordPreviewView(initialRoot: "A")
        ChordPreviewView(initialRoot: "C#")
    }
    .padding()
}
