import AVFoundation
import Foundation

/// Sample-accurate CoreAudio metronome engine powered by AVAudioSourceNode.
/// Generates PCM audio directly on the real-time render thread so timing never drifts (30–240 BPM).
public final class MetronomeEngine: @unchecked Sendable {
    private let sampleRate: Double = 44100.0
    private let lock = NSLock()

    private var engine: AVAudioEngine?
    private var config = MetronomeConfig()
    private var isPlaying = false

    private var samplesUntilNextPulse = 0
    private var activeClick: [Float]?
    private var activeClickPos = 0
    private var currentBeat = 0
    private var currentSub = 0
    private var pulseCounter: Int64 = 0

    // Pre-synthesized 35ms click buffers per sound preset
    private let classicAccent: [Float]
    private let classicBeat: [Float]
    private let classicSub: [Float]

    private let clickAccent: [Float]
    private let clickBeat: [Float]
    private let clickSub: [Float]

    private let drumAccent: [Float]
    private let drumBeat: [Float]
    private let drumSub: [Float]

    private let silentClick: [Float] = [0.0]

    public var onBeat: (@Sendable (MetronomeBeatState, Bool, Bool) -> Void)?

    public init() {
        classicAccent = Self.synthWoodblock(freqHz: 1320.0, volume: 0.92, sampleRate: 44100.0)
        classicBeat = Self.synthWoodblock(freqHz: 920.0, volume: 0.72, sampleRate: 44100.0)
        classicSub = Self.synthWoodblock(freqHz: 640.0, volume: 0.42, sampleRate: 44100.0)

        clickAccent = Self.synthClick(freqHz: 2200.0, volume: 0.90, sampleRate: 44100.0)
        clickBeat = Self.synthClick(freqHz: 1500.0, volume: 0.68, sampleRate: 44100.0)
        clickSub = Self.synthClick(freqHz: 1050.0, volume: 0.38, sampleRate: 44100.0)

        drumAccent = Self.synthRimshot(freqHz: 520.0, volume: 0.92, noiseMix: 0.55, sampleRate: 44100.0)
        drumBeat = Self.synthRimshot(freqHz: 360.0, volume: 0.72, noiseMix: 0.38, sampleRate: 44100.0)
        drumSub = Self.synthHiHat(volume: 0.36, sampleRate: 44100.0)
    }

    public func updateConfig(_ newConfig: MetronomeConfig) {
        lock.lock()
        config = newConfig
        lock.unlock()
    }

    public func start(initialConfig: MetronomeConfig) {
        lock.lock()
        config = initialConfig
        if isPlaying {
            lock.unlock()
            return
        }
        isPlaying = true
        samplesUntilNextPulse = 0
        activeClick = nil
        activeClickPos = 0
        currentBeat = 0
        currentSub = 0
        pulseCounter = 0
        lock.unlock()

        #if os(iOS) || os(watchOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Continue attempting audio engine startup
        }
        #endif

        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: 1,
            interleaved: false
        ) else { return }

        let newEngine = AVAudioEngine()
        let sourceNode = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let buffer = abl.first,
                  let data = buffer.mData?.assumingMemoryBound(to: Float.self)
            else { return noErr }

            self.render(into: data, frameCount: Int(frameCount))
            return noErr
        }

        newEngine.attach(sourceNode)
        newEngine.connect(sourceNode, to: newEngine.mainMixerNode, format: format)

        do {
            newEngine.prepare()
            try newEngine.start()
            lock.lock()
            engine = newEngine
            lock.unlock()
            onBeat?(MetronomeBeatState(isPlaying: true, currentBeat: 1, currentSubBeat: 0, pulseCounter: 0), false, false)
        } catch {
            stop()
        }
    }

    public func stop() {
        lock.lock()
        let oldEngine = engine
        engine = nil
        isPlaying = false
        activeClick = nil
        lock.unlock()

        oldEngine?.stop()
        onBeat?(MetronomeBeatState(isPlaying: false, currentBeat: 0, currentSubBeat: 0, pulseCounter: 0), false, false)
    }

    private func render(into output: UnsafeMutablePointer<Float>, frameCount: Int) {
        var pendingEvent: (MetronomeBeatState, Bool, Bool)?

        lock.lock()
        guard isPlaying else {
            lock.unlock()
            for i in 0..<frameCount { output[i] = 0 }
            return
        }

        let cfg = config
        let totalBeats = cfg.timeSignature.beatsPerMeasure
        let subsPerBeat = cfg.subdivision.pulsesPerBeat
        let samplesPerPulse = MetronomeTiming.samplesPerPulse(
            bpm: cfg.bpm,
            pulsesPerBeat: subsPerBeat,
            sampleRate: sampleRate
        )

        for i in 0..<frameCount {
            if samplesUntilNextPulse <= 0 {
                let isMainBeat = currentSub == 0
                if isMainBeat {
                    currentBeat = (currentBeat % totalBeats) + 1
                }
                let isAccent = isMainBeat && currentBeat == 1 && cfg.accentFirstBeat && totalBeats > 1

                activeClick = selectSample(sound: cfg.sound, isMainBeat: isMainBeat, isAccent: isAccent)
                activeClickPos = 0
                pulseCounter += 1

                let state = MetronomeBeatState(
                    isPlaying: true,
                    currentBeat: currentBeat,
                    currentSubBeat: currentSub,
                    pulseCounter: pulseCounter
                )
                pendingEvent = (state, isMainBeat && cfg.vibrateOnBeat, isAccent)

                currentSub = (currentSub + 1) % subsPerBeat
                samplesUntilNextPulse = samplesPerPulse
            }

            if let click = activeClick, activeClickPos < click.count {
                output[i] = click[activeClickPos]
                activeClickPos += 1
            } else {
                output[i] = 0
                activeClick = nil
            }

            samplesUntilNextPulse -= 1
        }
        lock.unlock()

        if let event = pendingEvent {
            onBeat?(event.0, event.1, event.2)
        }
    }

    private func selectSample(sound: MetronomeSound, isMainBeat: Bool, isAccent: Bool) -> [Float] {
        switch sound {
        case .classic:
            if isAccent { return classicAccent }
            return isMainBeat ? classicBeat : classicSub
        case .click:
            if isAccent { return clickAccent }
            return isMainBeat ? clickBeat : clickSub
        case .drum:
            if isAccent { return drumAccent }
            return isMainBeat ? drumBeat : drumSub
        case .silent:
            return silentClick
        }
    }

    private static func synthWoodblock(freqHz: Double, volume: Double, sampleRate: Double) -> [Float] {
        let len = Int(sampleRate * 0.036)
        return (0..<len).map { i in
            let t = Double(i) / sampleRate
            let env = exp(-120.0 * t)
            let body = sin(2.0 * .pi * freqHz * t) + 0.35 * sin(2.0 * .pi * freqHz * 2.4 * t) * exp(-220.0 * t)
            return Float(max(-1.0, min(1.0, body * env * volume)))
        }
    }

    private static func synthClick(freqHz: Double, volume: Double, sampleRate: Double) -> [Float] {
        let len = Int(sampleRate * 0.020)
        return (0..<len).map { i in
            let t = Double(i) / sampleRate
            let env = exp(-260.0 * t)
            let body = sin(2.0 * .pi * freqHz * t)
            return Float(max(-1.0, min(1.0, body * env * volume)))
        }
    }

    private static func synthRimshot(freqHz: Double, volume: Double, noiseMix: Double, sampleRate: Double) -> [Float] {
        let len = Int(sampleRate * 0.042)
        var seed: UInt64 = 42
        return (0..<len).map { i in
            let t = Double(i) / sampleRate
            let tone = sin(2.0 * .pi * freqHz * t) * exp(-95.0 * t)
            seed = seed &* 6364136223846793005 &+ 1
            let white = (Double(seed >> 33) / Double(UInt32.max)) * 2.0 - 1.0
            let snap = white * exp(-180.0 * t)
            let mixed = (1.0 - noiseMix) * tone + noiseMix * snap
            return Float(max(-1.0, min(1.0, mixed * volume)))
        }
    }

    private static func synthHiHat(volume: Double, sampleRate: Double) -> [Float] {
        let len = Int(sampleRate * 0.025)
        var seed: UInt64 = 99
        var prev = 0.0
        return (0..<len).map { i in
            let t = Double(i) / sampleRate
            seed = seed &* 6364136223846793005 &+ 1
            let white = (Double(seed >> 33) / Double(UInt32.max)) * 2.0 - 1.0
            let hp = white - prev * 0.85
            prev = white
            let env = exp(-210.0 * t)
            return Float(max(-1.0, min(1.0, hp * env * volume)))
        }
    }
}
