//
//  ChordSoundPlayer.swift
//  Musicon
//
//  코드 소리 미리 듣기 — AVAudioUnitSampler + KAWAI good piano.sf2
//  MusicMaker의 SoundManager에서 코드 재생 부분만 이식
//

import AVFoundation

// MARK: - ChordSoundPlayer

@MainActor
final class ChordSoundPlayer: ObservableObject {

    static let shared = ChordSoundPlayer()

    @Published private(set) var isPlaying = false

    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private var playTask: Task<Void, Never>?

    private init() {
        setup()
    }

    // MARK: - Setup

    private func setup() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)

        do {
            try engine.start()
            if let sfURL = Bundle.main.url(forResource: "KAWAI good piano", withExtension: "sf2") {
                try sampler.loadSoundBankInstrument(
                    at: sfURL,
                    program: 0,
                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                    bankLSB: 0
                )
            }
        } catch {
            print("ChordSoundPlayer setup error: \(error)")
        }
    }

    // MARK: - Playback

    /// 루트 + 변주로 코드를 2초간 재생합니다.
    /// 예: play(root: "A", quality: "m7") → Am7 코드 재생
    func play(root: String, quality: String) {
        guard !isPlaying else { return }

        let flatRoot = ChordAnalyzer.normalizedRoot(root)
        let chordName = flatRoot + quality
        let pitches = ChordAnalyzer.midiPitches(from: chordName, baseOctave: 3)
        guard !pitches.isEmpty else { return }

        // 이전 재생 취소
        playTask?.cancel()

        isPlaying = true
        for pitch in pitches where pitch >= 0 && pitch <= 127 {
            sampler.startNote(UInt8(pitch), withVelocity: 70, onChannel: 0)
        }

        playTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000) // 2초
            guard !Task.isCancelled else { return }
            for pitch in pitches where pitch >= 0 && pitch <= 127 {
                sampler.stopNote(UInt8(pitch), onChannel: 0)
            }
            isPlaying = false
        }
    }
}
