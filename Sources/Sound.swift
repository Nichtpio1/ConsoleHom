// ConsoleHome - the menu sounds: short tones made right here (no recorded sounds from any console).
import AVFoundation

final class Sound {
    static let shared = Sound()
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private let format: AVAudioFormat

    var enabled: Bool { UserDefaults.standard.object(forKey: "sounds") as? Bool ?? true }

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        buffers["move"] = tone([(1320, 0.035)], vol: 0.16)
        buffers["ok"] = tone([(880, 0.05), (1320, 0.07)], vol: 0.2)
        buffers["back"] = tone([(990, 0.05), (660, 0.07)], vol: 0.18)
        buffers["open"] = tone([(660, 0.05), (990, 0.05), (1320, 0.08)], vol: 0.18)
    }

    private func tone(_ parts: [(Double, Double)], vol: Float) -> AVAudioPCMBuffer? {
        let sr = format.sampleRate
        let total = parts.reduce(0.0) { $0 + $1.1 }
        let n = AVAudioFrameCount(total * sr)
        guard let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: n), let data = b.floatChannelData?[0] else { return nil }
        b.frameLength = n
        var i = 0
        for (f, d) in parts {
            let cnt = Int(d * sr)
            for k in 0..<cnt {
                if i >= Int(n) { break }
                let t = Double(k) / sr
                let env = min(1.0, Double(k) / 200.0) * exp(-t * 28.0)
                data[i] = Float(sin(2.0 * Double.pi * f * t) * env) * vol
                i += 1
            }
        }
        return b
    }

    func play(_ name: String) {
        guard enabled, let b = buffers[name] else { return }
        if !engine.isRunning {
            do { try engine.start() } catch { return }
        }
        player.scheduleBuffer(b, at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }
}
