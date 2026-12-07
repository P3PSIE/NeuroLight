//
//  FlareAudioService.swift
//  Flare (Native iOS) — Soft sensory-friendly Web-Audio-style sine/bell chimes via AVAudioEngine
//

import Foundation
import AVFoundation

final class FlareAudioService {
    static let shared = FlareAudioService()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var isSetup = false

    private init() {
        setupEngine()
    }

    private func setupEngine() {
        guard !isSetup else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
        isSetup = true
    }

    func playTap(soundEnabled: Bool, hapticsEnabled: Bool) {
        if hapticsEnabled { HapticManager.shared.light() }
        guard soundEnabled else { return }
        playTones([320], duration: 0.045, amplitude: 0.08, pack: .gentle)
    }

    func playSend(soundEnabled: Bool, hapticsEnabled: Bool, pack: FlareChimePack) {
        if hapticsEnabled { HapticManager.shared.success() }
        guard soundEnabled else { return }
        let notes: [Double] = pack == .softPulse ? [261.63, 329.63, 392.0]
            : pack == .warmBell ? [587.33, 739.99, 880.0]
            : [523.25, 659.25, 783.99]
        playTones(notes, duration: 0.42, amplitude: 0.14, pack: pack)
    }

    func playReassurance(soundEnabled: Bool, hapticsEnabled: Bool, pack: FlareChimePack) {
        if hapticsEnabled { HapticManager.shared.medium() }
        guard soundEnabled else { return }
        let notes: [Double] = pack == .softPulse ? [220.0, 277.18, 329.63]
            : pack == .warmBell ? [392.0, 493.88, 587.33]
            : [349.23, 440.0, 523.25]
        playTones(notes, duration: 0.72, amplitude: 0.15, pack: pack)
    }

    func playAlert(soundEnabled: Bool, hapticsEnabled: Bool, pack: FlareChimePack) {
        if hapticsEnabled { HapticManager.shared.warning() }
        guard soundEnabled else { return }
        let notes: [Double] = pack == .softPulse ? [293.66, 369.99] : [440.0, 554.37]
        playTones(notes, duration: 0.45, amplitude: 0.16, pack: pack)
    }

    func previewPack(_ pack: FlareChimePack) {
        playReassurance(soundEnabled: true, hapticsEnabled: true, pack: pack)
    }

    private func playTones(_ freqs: [Double], duration: Double, amplitude: Double, pack: FlareChimePack) {
        setupEngine()
        if !engine.isRunning {
            try? engine.start()
        }
        let sampleRate = 44100.0
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        guard let channel = buffer.floatChannelData?[0] else { return }
        let count = Int(frameCount)
        let attackFrames = max(1, Int(sampleRate * 0.03))
        let toneCount = Double(max(1, freqs.count))

        for i in 0..<count {
            let t = Double(i) / sampleRate
            let env: Double
            if i < attackFrames {
                env = Double(i) / Double(attackFrames)
            } else {
                let progress = Double(i - attackFrames) / Double(max(1, count - attackFrames))
                env = pow(max(0, 1.0 - progress), 1.8)
            }
            var sample = 0.0
            for f in freqs {
                let phase = 2.0 * Double.pi * f * t
                if pack == .warmBell {
                    sample += (sin(phase) + 0.28 * sin(phase * 2.0)) / 1.28
                } else {
                    sample += sin(phase)
                }
            }
            channel[i] = Float((sample / toneCount) * amplitude * env)
        }

        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }
}
