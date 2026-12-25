import AVFoundation
import Foundation

public struct TunerAudioReading: Equatable, Sendable {
    public var frequencyHz: Double?
    public var confidence: Double
    public var rms: Double
    public var isListening: Bool
    public var error: String?

    public init(
        frequencyHz: Double? = nil,
        confidence: Double = 0.0,
        rms: Double = 0.0,
        isListening: Bool = false,
        error: String? = nil
    ) {
        self.frequencyHz = frequencyHz
        self.confidence = confidence
        self.rms = rms
        self.isListening = isListening
        self.error = error
    }
}

/// Real-time microphone capture & YIN pitch tracking engine powered by AVAudioEngine.
/// Automatically adapts to the hardware sample rate (44.1 kHz or 48 kHz on iPhone/iPad).
public final class TunerEngine: @unchecked Sendable {
    private let windowSize = 4096
    private let lock = NSLock()
    private let analysisQueue = DispatchQueue(label: "com.bigmilk.tune.analysis", qos: .userInteractive)

    private var audioEngine: AVAudioEngine?
    private var minFrequencyHz: Double = 55.0
    private var maxFrequencyHz: Double = 1200.0
    private var currentSampleRate: Double = 44100.0
    private var sensitivity: Float = 0.55
    private var minConfidence: Double = 0.65
    private var detector = YinPitchDetector(
        sampleRate: 44100.0,
        minFrequencyHz: 55.0,
        maxFrequencyHz: 1200.0,
        threshold: 0.20,
        minRms: 0.0025
    )

    private var ringBuffer: [Float]
    private var ringPos = 0
    private var filled = 0
    private var recentFreqs: [Double] = []
    private var smoothedFreq: Double?
    private var lastValidTime: TimeInterval = 0
    private var isRunning = false

    public var onReading: (@Sendable (TunerAudioReading) -> Void)?

    public init() {
        self.ringBuffer = [Float](repeating: 0, count: 4096)
    }

    private func buildDetector(sampleRate: Double, minHz: Double, maxHz: Double, sens: Float) -> YinPitchDetector {
        let s = Double(min(1.0, max(0.0, sens)))
        let minRms = 0.015 * pow(0.0006 / 0.015, s)
        let threshold = 0.14 + (0.25 - 0.14) * s
        minConfidence = 0.78 - (0.78 - 0.55) * s
        return YinPitchDetector(
            sampleRate: sampleRate,
            minFrequencyHz: minHz,
            maxFrequencyHz: maxHz,
            threshold: threshold,
            minRms: minRms
        )
    }

    public func setFrequencyRange(minHz: Double, maxHz: Double) {
        lock.lock()
        minFrequencyHz = minHz
        maxFrequencyHz = maxHz
        detector = buildDetector(sampleRate: currentSampleRate, minHz: minHz, maxHz: maxHz, sens: sensitivity)
        recentFreqs.removeAll()
        smoothedFreq = nil
        lock.unlock()
    }

    public func setSensitivity(_ value: Float) {
        lock.lock()
        sensitivity = min(1.0, max(0.0, value))
        detector = buildDetector(sampleRate: currentSampleRate, minHz: minFrequencyHz, maxHz: maxFrequencyHz, sens: sensitivity)
        lock.unlock()
    }

    public func start() {
        lock.lock()
        if isRunning {
            lock.unlock()
            return
        }
        isRunning = true
        ringBuffer = [Float](repeating: 0, count: windowSize)
        ringPos = 0
        filled = 0
        recentFreqs.removeAll()
        smoothedFreq = nil
        lastValidTime = 0
        lock.unlock()

        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            // Measurement mode disables voice high-pass filtering so low bass notes (B0/E1) remain intact.
            try session.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.defaultToSpeaker, .allowBluetoothA2DP]
            )
            try session.setPreferredIOBufferDuration(0.023)
            try session.setActive(true)
        } catch {
            markStopped(error: "Audio session error")
            return
        }
        #elseif os(watchOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement)
            try session.setActive(true)
        } catch {
            markStopped(error: "Audio session error")
            return
        }
        #endif

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0, inputFormat.channelCount > 0 else {
            markStopped(error: "Microphone unavailable")
            return
        }

        lock.lock()
        currentSampleRate = inputFormat.sampleRate
        detector = buildDetector(
            sampleRate: inputFormat.sampleRate,
            minHz: minFrequencyHz,
            maxHz: maxFrequencyHz,
            sens: sensitivity
        )
        lock.unlock()

        let monoFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: inputFormat.sampleRate,
            channels: 1,
            interleaved: false
        )

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: monoFormat ?? inputFormat) { [weak self] buffer, _ in
            guard let self, let channelData = buffer.floatChannelData?[0] else { return }
            let frameLength = Int(buffer.frameLength)
            guard frameLength > 0 else { return }
            let chunk = Array(UnsafeBufferPointer(start: channelData, count: frameLength))
            self.analysisQueue.async {
                self.processChunk(chunk)
            }
        }

        do {
            engine.prepare()
            try engine.start()
            lock.lock()
            audioEngine = engine
            lock.unlock()
            emit(TunerAudioReading(isListening: true))
        } catch {
            inputNode.removeTap(onBus: 0)
            markStopped(error: "Mic startup error")
        }
    }

    public func stop() {
        lock.lock()
        let engine = audioEngine
        audioEngine = nil
        isRunning = false
        recentFreqs.removeAll()
        smoothedFreq = nil
        lock.unlock()

        if let engine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        emit(TunerAudioReading(isListening: false))
    }

    private func markStopped(error: String) {
        lock.lock()
        isRunning = false
        audioEngine = nil
        lock.unlock()
        emit(TunerAudioReading(isListening: false, error: error))
    }

    private func processChunk(_ chunk: [Float]) {
        lock.lock()
        guard isRunning else {
            lock.unlock()
            return
        }

        for sample in chunk {
            ringBuffer[ringPos] = sample
            ringPos = (ringPos + 1) % windowSize
        }
        filled = min(windowSize, filled + chunk.count)
        guard filled >= windowSize else {
            lock.unlock()
            return
        }

        // Linearize ring buffer
        var analysisBuffer = [Float](repeating: 0, count: windowSize)
        let tailLen = windowSize - ringPos
        analysisBuffer.replaceSubrange(0..<tailLen, with: ringBuffer[ringPos..<windowSize])
        if ringPos > 0 {
            analysisBuffer.replaceSubrange(tailLen..<windowSize, with: ringBuffer[0..<ringPos])
        }

        let activeDetector = detector
        lock.unlock()

        let result = activeDetector.detect(samples: analysisBuffer)
        let now = Date().timeIntervalSince1970

        lock.lock()
        guard isRunning else {
            lock.unlock()
            return
        }

        if let result, result.confidence >= minConfidence {
            if recentFreqs.count == 3 { recentFreqs.removeFirst() }
            recentFreqs.append(result.frequencyHz)

            let sorted = recentFreqs.sorted()
            let medianFreq = sorted[sorted.count / 2]

            if let prev = smoothedFreq {
                // Reset quickly when switching to another string (> 80 cents jump)
                if abs(TuningPresets.centsDifference(detectedHz: medianFreq, targetHz: prev)) > 80.0 {
                    smoothedFreq = medianFreq
                } else {
                    smoothedFreq = prev * 0.65 + medianFreq * 0.35
                }
            } else {
                smoothedFreq = medianFreq
            }
            lastValidTime = now

            let reading = TunerAudioReading(
                frequencyHz: smoothedFreq,
                confidence: result.confidence,
                rms: result.rms,
                isListening: true
            )
            lock.unlock()
            emit(reading)
        } else if now - lastValidTime > 1.4 {
            recentFreqs.removeAll()
            smoothedFreq = nil
            let reading = TunerAudioReading(
                frequencyHz: nil,
                confidence: 0.0,
                rms: result?.rms ?? 0.0,
                isListening: true
            )
            lock.unlock()
            emit(reading)
        } else {
            lock.unlock()
        }
    }

    private func emit(_ reading: TunerAudioReading) {
        onReading?(reading)
    }
}
