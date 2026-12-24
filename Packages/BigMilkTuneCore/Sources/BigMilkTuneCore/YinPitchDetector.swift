import Foundation

public struct YinPitchResult: Equatable, Sendable {
    public let frequencyHz: Double
    public let confidence: Double
    public let rms: Double
}

/// Pure Swift implementation of the YIN fundamental frequency estimator
/// (de Cheveigne & Kawahara, 2002), supporting multi-instrument string tuning
/// from 5-string bass (B0 ~ 30.87 Hz) up to violin, mandolin, and cavaquinho (1600 Hz).
public struct YinPitchDetector: Sendable {
    public let sampleRate: Double
    public let minFrequencyHz: Double
    public let maxFrequencyHz: Double
    public let threshold: Double
    public let minRms: Double

    private let decimationFactor: Int
    private let effectiveSampleRate: Double
    private let minTau: Int
    private let maxTau: Int

    public init(
        sampleRate: Double = 44100.0,
        minFrequencyHz: Double = 27.5,
        maxFrequencyHz: Double = 1600.0,
        threshold: Double = 0.20,
        minRms: Double = 0.0015
    ) {
        self.sampleRate = sampleRate
        self.minFrequencyHz = minFrequencyHz
        self.maxFrequencyHz = maxFrequencyHz
        self.threshold = threshold
        self.minRms = minRms

        // For bass-range instruments (<= 600 Hz), 2x decimation cuts CPU cost by 4x
        // while acting as a gentle low-pass filter and preserving sub-cent precision.
        self.decimationFactor = (maxFrequencyHz <= 600.0 && sampleRate >= 44100.0) ? 2 : 1
        self.effectiveSampleRate = sampleRate / Double(decimationFactor)
        self.minTau = max(2, Int(effectiveSampleRate / maxFrequencyHz))
        self.maxTau = Int(effectiveSampleRate / minFrequencyHz)
    }

    public func detect(samples: [Float]) -> YinPitchResult? {
        guard !samples.isEmpty else { return nil }

        // 1. Compute DC-removed RMS energy on original samples
        var mean = 0.0
        for s in samples { mean += Double(s) }
        mean /= Double(samples.count)

        var sumSq = 0.0
        for s in samples {
            let centered = Double(s) - mean
            sumSq += centered * centered
        }
        let rms = sqrt(sumSq / Double(samples.count))
        if rms < minRms { return nil }

        let workSamples: [Float]
        if decimationFactor == 2 {
            let decSize = samples.count / 2
            let meanF = Float(mean)
            workSamples = (0..<decSize).map { i in
                let idx = i * 2
                return ((samples[idx] + samples[idx + 1]) * 0.5) - meanF
            }
        } else {
            workSamples = samples
        }

        let halfSize = workSamples.count / 2
        if halfSize <= maxTau { return nil }

        let limitTau = min(maxTau, halfSize - 1)
        var yinBuffer = [Double](repeating: 0.0, count: limitTau + 1)

        // 2. Difference function d(tau)
        workSamples.withUnsafeBufferPointer { ptr in
            for tau in 1...limitTau {
                var sum = 0.0
                for i in 0..<halfSize {
                    let delta = Double(ptr[i] - ptr[i + tau])
                    sum += delta * delta
                }
                yinBuffer[tau] = sum
            }
        }

        // 3. Cumulative mean normalized difference function d'(tau)
        yinBuffer[0] = 1.0
        var runningSum = 0.0
        for tau in 1...limitTau {
            runningSum += yinBuffer[tau]
            yinBuffer[tau] = runningSum == 0.0 ? 1.0 : yinBuffer[tau] * Double(tau) / runningSum
        }

        // 4. Absolute threshold search within active instrument pitch range
        var tauEstimate = -1
        var tau = minTau
        while tau < limitTau {
            if yinBuffer[tau] < threshold {
                while tau + 1 < limitTau && yinBuffer[tau + 1] < yinBuffer[tau] {
                    tau += 1
                }
                tauEstimate = tau
                break
            }
            tau += 1
        }

        // Fallback to global minimum if reasonably periodic
        if tauEstimate == -1 {
            var bestTau = -1
            var bestVal = 0.35
            for t in minTau..<limitTau {
                if yinBuffer[t] < bestVal {
                    bestVal = yinBuffer[t]
                    bestTau = t
                }
            }
            tauEstimate = bestTau
        }

        if tauEstimate == -1 { return nil }

        // 5. Parabolic interpolation for sub-sample precision
        let betterTau = parabolicInterpolation(buffer: yinBuffer, tau: tauEstimate)
        let frequency = effectiveSampleRate / betterTau
        if frequency < minFrequencyHz || frequency > maxFrequencyHz { return nil }

        let confidence = min(1.0, max(0.0, 1.0 - yinBuffer[tauEstimate]))
        return YinPitchResult(
            frequencyHz: frequency,
            confidence: confidence,
            rms: rms
        )
    }

    private func parabolicInterpolation(buffer: [Double], tau: Int) -> Double {
        if tau <= 0 || tau >= buffer.count - 1 { return Double(tau) }
        let s0 = buffer[tau - 1]
        let s1 = buffer[tau]
        let s2 = buffer[tau + 1]
        let denominator = 2.0 * (2.0 * s1 - s2 - s0)
        if abs(denominator) < 1e-12 { return Double(tau) }
        let adjustment = min(1.0, max(-1.0, (s2 - s0) / denominator))
        return Double(tau) + adjustment
    }
}
