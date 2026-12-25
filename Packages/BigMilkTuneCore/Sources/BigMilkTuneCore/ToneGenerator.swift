import AVFoundation
import Foundation

/// Synthesizes instrument-appropriate reference tones on iPhone, iPad, or Mac speakers
/// so players can tune by ear or confirm the target string pitch.
public final class ToneGenerator: @unchecked Sendable {
    private let sampleRate: Double = 44100.0
    private let lock = NSLock()
    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?

    public init() {}

    public func playNote(
        frequencyHz: Double,
        timbre: InstrumentTimbre = .pluckedWarm,
        durationMs: Int = 1400
    ) {
        stop()

        let numSamples = Int((sampleRate * Double(durationMs)) / 1000.0)
        guard numSamples > 0,
              let format = AVAudioFormat(
                  commonFormat: .pcmFormatFloat32,
                  sampleRate: sampleRate,
                  channels: 1,
                  interleaved: false
              ),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(numSamples)),
              let channelData = buffer.floatChannelData?[0]
        else { return }

        buffer.frameLength = AVAudioFrameCount(numSamples)

        let twoPiF = 2.0 * Double.pi * frequencyHz
        let attackSec = timbre == .bowedString ? 0.085 : 0.010
        let attackSamples = max(1, Int(sampleRate * attackSec))
        let releaseSamples = max(1, Int(sampleRate * 0.12))

        for i in 0..<numSamples {
            let t = Double(i) / sampleRate
            let attack = i < attackSamples ? Double(i) / Double(attackSamples) : 1.0
            let release = i > numSamples - releaseSamples
                ? Double(numSamples - i) / Double(releaseSamples)
                : 1.0

            let envelope: Double
            switch timbre {
            case .bowedString:
                envelope = attack * release * exp(-0.45 * t)
            case .pluckedBright:
                envelope = attack * exp(-2.9 * t)
            case .bassDeep:
                envelope = attack * exp(-1.7 * t)
            case .pluckedElectric:
                envelope = attack * exp(-2.0 * t)
            case .pluckedWarm:
                envelope = attack * exp(-2.2 * t)
            }

            let wave: Double
            switch timbre {
            case .bassDeep:
                // Boost upper harmonics so low bass notes (30–60 Hz) remain clearly audible on small speakers
                wave = 0.40 * sin(twoPiF * t) +
                    0.34 * sin(2.0 * twoPiF * t) * exp(-0.8 * t) +
                    0.18 * sin(3.0 * twoPiF * t) * exp(-1.3 * t) +
                    0.08 * sin(4.0 * twoPiF * t) * exp(-1.9 * t)

            case .pluckedBright:
                wave = 0.50 * sin(twoPiF * t) +
                    0.28 * sin(2.0 * twoPiF * t) * exp(-1.5 * t) +
                    0.14 * sin(3.0 * twoPiF * t) * exp(-2.2 * t) +
                    0.08 * sin(4.0 * twoPiF * t) * exp(-3.0 * t)

            case .bowedString:
                wave = 0.56 * sin(twoPiF * t) +
                    0.24 * sin(2.0 * twoPiF * t) +
                    0.12 * sin(3.0 * twoPiF * t) +
                    0.06 * sin(4.0 * twoPiF * t) +
                    0.02 * sin(5.0 * twoPiF * t)

            case .pluckedElectric:
                wave = 0.58 * sin(twoPiF * t) +
                    0.26 * sin(2.0 * twoPiF * t) * exp(-1.0 * t) +
                    0.11 * sin(3.0 * twoPiF * t) * exp(-1.8 * t) +
                    0.05 * sin(4.0 * twoPiF * t) * exp(-2.6 * t)

            case .pluckedWarm:
                wave = 0.62 * sin(twoPiF * t) +
                    0.24 * sin(2.0 * twoPiF * t) * exp(-1.2 * t) +
                    0.10 * sin(3.0 * twoPiF * t) * exp(-2.4 * t) +
                    0.04 * sin(4.0 * twoPiF * t) * exp(-3.5 * t)
            }

            channelData[i] = Float(max(-1.0, min(1.0, wave * envelope * 0.72)))
        }

        let newEngine = AVAudioEngine()
        let node = AVAudioPlayerNode()
        newEngine.attach(node)
        newEngine.connect(node, to: newEngine.mainMixerNode, format: format)

        do {
            try newEngine.start()
            lock.lock()
            self.engine = newEngine
            self.playerNode = node
            lock.unlock()

            node.scheduleBuffer(buffer, at: nil, options: []) { [weak self] in
                DispatchQueue.global(qos: .utility).async {
                    self?.cleanupIfCurrent(newEngine)
                }
            }
            node.play()
        } catch {
            newEngine.stop()
        }
    }

    public func playContinuous(
        frequencyHz: Double,
        timbre: InstrumentTimbre = .bowedString
    ) {
        stop()

        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        ) else { return }

        let phaseInc = 2.0 * Double.pi * frequencyHz / sampleRate
        var phase = 0.0
        var totalSamples: Int64 = 0
        let fadeInSamples = max(1, Int64(sampleRate * 0.04))

        let sourceNode = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let ptr = abl.first?.mData?.assumingMemoryBound(to: Float.self) else {
                return noErr
            }
            for i in 0..<Int(frameCount) {
                let fade = totalSamples < fadeInSamples
                    ? Double(totalSamples) / Double(fadeInSamples)
                    : 1.0
                let wave: Double
                switch timbre {
                case .bassDeep:
                    wave = 0.42 * sin(phase) + 0.34 * sin(2.0 * phase) + 0.16 * sin(3.0 * phase) + 0.08 * sin(4.0 * phase)
                case .pluckedBright:
                    wave = 0.54 * sin(phase) + 0.26 * sin(2.0 * phase) + 0.14 * sin(3.0 * phase) + 0.06 * sin(4.0 * phase)
                case .bowedString:
                    wave = 0.56 * sin(phase) + 0.24 * sin(2.0 * phase) + 0.12 * sin(3.0 * phase) + 0.06 * sin(4.0 * phase) + 0.02 * sin(5.0 * phase)
                case .pluckedElectric:
                    wave = 0.60 * sin(phase) + 0.25 * sin(2.0 * phase) + 0.10 * sin(3.0 * phase) + 0.05 * sin(4.0 * phase)
                case .pluckedWarm:
                    wave = 0.62 * sin(phase) + 0.24 * sin(2.0 * phase) + 0.10 * sin(3.0 * phase) + 0.04 * sin(4.0 * phase)
                }
                ptr[i] = Float(max(-1.0, min(1.0, wave * fade * 0.58)))
                phase += phaseInc
                if phase >= 2.0 * Double.pi { phase -= 2.0 * Double.pi }
                totalSamples += 1
            }
            return noErr
        }

        let newEngine = AVAudioEngine()
        newEngine.attach(sourceNode)
        newEngine.connect(sourceNode, to: newEngine.mainMixerNode, format: format)

        do {
            try newEngine.start()
            lock.lock()
            self.engine = newEngine
            self.playerNode = nil
            lock.unlock()
        } catch {
            newEngine.stop()
        }
    }

    public func stop() {
        lock.lock()
        let oldNode = playerNode
        let oldEngine = engine
        playerNode = nil
        engine = nil
        lock.unlock()

        oldNode?.stop()
        oldEngine?.stop()
    }

    private func cleanupIfCurrent(_ targetEngine: AVAudioEngine) {
        lock.lock()
        if engine === targetEngine {
            playerNode = nil
            engine = nil
            lock.unlock()
            targetEngine.stop()
        } else {
            lock.unlock()
        }
    }
}
