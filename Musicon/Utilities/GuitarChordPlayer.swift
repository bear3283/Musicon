//
//  GuitarChordPlayer.swift
//  Musicon
//
//  기타 코드 포지션 재생기.
//  핵심 규칙: AVAudioPlayerNode는 반드시 engine.start() 전에 attach/connect 해야 함.
//  → setupEngine()에서 6개 노드를 모두 붙인 뒤 start.
//  버퍼 합성은 백그라운드 스레드, 노드 스케줄링은 메인 스레드.
//

import AVFoundation

@MainActor
final class GuitarChordPlayer {

    static let shared = GuitarChordPlayer()

    private var engine: AVAudioEngine?
    private var playerNodes: [AVAudioPlayerNode] = []

    private let sampleRate: Double = 44100
    private let openMidi: [Int] = [40, 45, 50, 55, 59, 64]   // 6번줄 E2 → 1번줄 e4

    private init() {
        setupEngine()
    }

    // MARK: - Public

    func playVoicing(_ voicing: GuitarChordVoicing) {
        // 엔진이 꺼졌으면 재시도
        if engine?.isRunning != true { setupEngine() }
        guard let engine, engine.isRunning else { return }

        let notes: [Int] = voicing.frets.enumerated().compactMap { idx, fret in
            guard let fret, idx < openMidi.count else { return nil }
            return openMidi[idx] + fret
        }
        guard !notes.isEmpty else { return }

        let sr = sampleRate
        let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!

        for (slot, midi) in notes.enumerated() {
            guard slot < playerNodes.count else { break }
            let node = playerNodes[slot]
            let delay = Double(slot) * 0.07

            // 버퍼 생성은 백그라운드
            DispatchQueue.global(qos: .userInitiated).async {
                guard let buf = Self.makePluckBuffer(midi: midi, sampleRate: sr, format: fmt) else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    node.stop()
                    node.scheduleBuffer(buf, completionHandler: nil)
                    if !node.isPlaying { node.play() }
                }
            }
        }
    }

    // MARK: - Setup

    private func setupEngine() {
        let eng = AVAudioEngine()
        let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

        // ⚠️ 모든 노드를 start() 전에 attach/connect
        var nodes: [AVAudioPlayerNode] = []
        for _ in 0..<6 {
            let node = AVAudioPlayerNode()
            eng.attach(node)
            eng.connect(node, to: eng.mainMixerNode, format: fmt)
            node.volume = 0.5
            nodes.append(node)
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
            try session.setActive(true)
            try eng.start()
            self.engine = eng
            self.playerNodes = nodes
        } catch {
            // 오디오 초기화 실패 — 조용히 처리
        }
    }

    // MARK: - PCM Buffer (static: 백그라운드 스레드에서 안전)

    private static func makePluckBuffer(midi: Int, sampleRate: Double, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let count = Int(sampleRate * 1.5)
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count)) else { return nil }
        buf.frameLength = AVAudioFrameCount(count)

        let out   = buf.floatChannelData![0]
        let freq  = 440.0 * pow(2.0, Float(midi - 69) / 12.0)
        let decay: Float = 3.8

        for t in 0..<count {
            let time    = Float(t) / Float(sampleRate)
            let env     = exp(-decay * time)
            var sample: Float = 0
            for n in 1...7 {
                let w: Float = (n % 2 == 0) ? 0.6 / Float(n) : 1.0 / Float(n)
                sample += w * sin(2.0 * .pi * Float(n) * freq * time)
            }
            out[t] = sample * env * 0.22
        }
        return buf
    }
}
