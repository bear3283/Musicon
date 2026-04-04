//
//  ChordSoundPlayer.swift
//  Musicon
//
//  코드 소리 미리 듣기 — AVAudioUnitSampler + KAWAI good piano.sf2
//  MusicMaker의 SoundManager에서 코드 재생 부분만 이식
//

import AVFoundation
import Observation

// MARK: - ChordSoundPlayer

@Observable
@MainActor
final class ChordSoundPlayer {

    static let shared = ChordSoundPlayer()

    private(set) var isPlaying = false
    /// 진행 재생 중 현재 재생되는 코드 인덱스 (nil이면 진행 재생 아님)
    private(set) var progressionIndex: Int? = nil

    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private var playTask: Task<Void, Never>?
    private var currentPitches: [Int] = []

    private init() {
        setup()
    }

    // MARK: - Setup

    private func setup() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)

        do {
            try engine.start()
            if let sfURL = Bundle.main.url(forResource: "pianosound", withExtension: "sf2") {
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

        playTask?.cancel()

        isPlaying = true
        currentPitches = pitches
        for pitch in pitches where pitch >= 0 && pitch <= 127 {
            sampler.startNote(UInt8(pitch), withVelocity: 70, onChannel: 0)
        }

        playTask = Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5초
            guard !Task.isCancelled else { return }
            for pitch in pitches where pitch >= 0 && pitch <= 127 {
                sampler.stopNote(UInt8(pitch), onChannel: 0)
            }
            isPlaying = false
        }
    }

    /// 현재 재생 중인 코드를 즉시 멈춥니다.
    func stop() {
        playTask?.cancel()
        playTask = nil
        for pitch in currentPitches where pitch >= 0 && pitch <= 127 {
            sampler.stopNote(UInt8(pitch), onChannel: 0)
        }
        currentPitches = []
        isPlaying = false
        progressionIndex = nil
    }

    /// 코드 진행을 순서대로 재생합니다.
    /// - Parameters:
    ///   - chords: 재생할 코드명 배열 (예: ["C", "Am", "F", "G"])
    ///   - beatDuration: 코드당 재생 시간 (초, 기본 1.5초)
    func playProgression(_ chords: [String], beatDuration: Double = 1.5) {
        guard !isPlaying, !chords.isEmpty else { return }
        playTask?.cancel()
        isPlaying = true
        progressionIndex = 0

        playTask = Task {
            for (index, chord) in chords.enumerated() {
                guard !Task.isCancelled else { break }
                progressionIndex = index

                // 이전 음 중지
                for pitch in currentPitches where pitch >= 0 && pitch <= 127 {
                    sampler.stopNote(UInt8(pitch), onChannel: 0)
                }

                // 새 코드 시작
                let pitches = ChordAnalyzer.midiPitches(from: chord, baseOctave: 3)
                currentPitches = pitches
                for pitch in pitches where pitch >= 0 && pitch <= 127 {
                    sampler.startNote(UInt8(pitch), withVelocity: 70, onChannel: 0)
                }

                try? await Task.sleep(nanoseconds: UInt64(beatDuration * 1_000_000_000))
            }
            // 마지막 코드 중지
            for pitch in currentPitches where pitch >= 0 && pitch <= 127 {
                sampler.stopNote(UInt8(pitch), onChannel: 0)
            }
            currentPitches = []
            isPlaying = false
            progressionIndex = nil
        }
    }

    /// 이전 재생을 즉시 중단하고 새 코드를 재생합니다 (추천 진행 순차 재생용).
    func playForced(root: String, quality: String) {
        stop()
        play(root: root, quality: quality)
    }
}
