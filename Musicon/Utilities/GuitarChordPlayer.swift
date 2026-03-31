//
//  GuitarChordPlayer.swift
//  Musicon
//
//  기타 코드 포지션 재생기.
//  AVAudioEngine으로 PCM 버퍼를 직접 합성하여 플렉 사운드를 재현.
//  각 줄을 70ms 간격으로 아르페지오 재생, 음 길이 약 1.5초.
//

import AVFoundation
import SwiftUI

@MainActor
final class GuitarChordPlayer {

    static let shared = GuitarChordPlayer()

    // MARK: - Audio Engine

    private let engine     = AVAudioEngine()
    private let sampleRate: Double = 44100
    private lazy var format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

    /// 현별 플레이어 노드 (최대 6현)
    private var nodes: [AVAudioPlayerNode] = []
    private var isEngineStarted = false

    // MARK: - 표준 튜닝 개방현 MIDI 번호 (6번줄 E2 → 1번줄 e4)
    private let openMidi: [Int] = [40, 45, 50, 55, 59, 64]

    // MARK: - Init

    private init() {}

    // MARK: - Public

    func playVoicing(_ voicing: GuitarChordVoicing) {
        ensureEngineStarted()

        // 뮤트 현 제외, 낮은 줄(index 0)부터 순서대로 수집
        let notes: [(nodeSlot: Int, midi: Int)] = voicing.frets.enumerated()
            .compactMap { idx, fret in
                guard let fret else { return nil }
                return (idx, openMidi[idx] + fret)
            }

        guard !notes.isEmpty else { return }

        // 필요한 노드 수 보장
        ensureNodes(count: notes.count)

        let delayPerString: TimeInterval = 0.07

        for (slot, (_, midi)) in notes.enumerated() {
            let node = nodes[slot]
            let delay = Double(slot) * delayPerString

            guard let buffer = makePluckBuffer(midiNote: midi) else { continue }

            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                node.stop()
                node.scheduleBuffer(buffer, completionHandler: nil)
                if !node.isPlaying { node.play() }
            }
        }
    }

    // MARK: - Private

    private func ensureEngineStarted() {
        guard !isEngineStarted else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
            try session.setActive(true)
            try engine.start()
            isEngineStarted = true
        } catch {
            // 오디오 세션 오류는 조용히 처리
        }
    }

    private func ensureNodes(count: Int) {
        while nodes.count < count {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            node.volume = 0.55
            nodes.append(node)
            if isEngineStarted, !node.isPlaying {
                node.play()
                node.pause()   // 재생 준비 상태로
            }
        }
    }

    /// MIDI 번호 → 주파수
    private func midiToHz(_ midi: Int) -> Float {
        440.0 * pow(2.0, Float(midi - 69) / 12.0)
    }

    /// 플렉 사운드 PCM 버퍼 생성
    /// 여러 배음의 합 × 지수 감쇠 (약 1.5초)
    private func makePluckBuffer(midiNote: Int) -> AVAudioPCMBuffer? {
        let totalSamples = Int(sampleRate * 1.5)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format,
                                             frameCapacity: AVAudioFrameCount(totalSamples)) else { return nil }
        buffer.frameLength = AVAudioFrameCount(totalSamples)

        let out    = buffer.floatChannelData![0]
        let freq   = midiToHz(midiNote)
        let decay: Float = 3.8

        for t in 0..<totalSamples {
            let time    = Float(t) / Float(sampleRate)
            let env     = exp(-decay * time)
            var sample: Float = 0
            // 배음 7개 합성 (짝수 배음 약화 → 기타 음색 근사)
            for n in 1...7 {
                let weight: Float = (n % 2 == 0) ? 0.6 / Float(n) : 1.0 / Float(n)
                sample += weight * sin(2.0 * .pi * Float(n) * freq * time)
            }
            out[t] = sample * env * 0.22
        }

        return buffer
    }
}
