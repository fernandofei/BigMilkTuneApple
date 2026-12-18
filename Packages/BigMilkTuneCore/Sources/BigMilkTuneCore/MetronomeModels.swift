import Foundation

public enum TimeSignature: String, CaseIterable, Identifiable, Sendable {
    case twoFour = "TWO_FOUR"
    case threeFour = "THREE_FOUR"
    case fourFour = "FOUR_FOUR"
    case fiveFour = "FIVE_FOUR"
    case sixEight = "SIX_EIGHT"
    case sevenEight = "SEVEN_EIGHT"
    case free = "FREE"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .twoFour: return "2/4"
        case .threeFour: return "3/4"
        case .fourFour: return "4/4"
        case .fiveFour: return "5/4"
        case .sixEight: return "6/8"
        case .sevenEight: return "7/8"
        case .free: return "Free"
        }
    }

    public var beatsPerMeasure: Int {
        switch self {
        case .twoFour: return 2
        case .threeFour: return 3
        case .fourFour: return 4
        case .fiveFour: return 5
        case .sixEight: return 6
        case .sevenEight: return 7
        case .free: return 1
        }
    }
}

public enum Subdivision: String, CaseIterable, Identifiable, Sendable {
    case quarter = "QUARTER"
    case eighth = "EIGHTH"
    case triplet = "TRIPLET"
    case sixteenth = "SIXTEENTH"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .quarter: return "Quarter (1x)"
        case .eighth: return "Eighth (2x)"
        case .triplet: return "Triplet (3x)"
        case .sixteenth: return "Sixteenth (4x)"
        }
    }

    public var shortLabel: String {
        switch self {
        case .quarter: return "1x"
        case .eighth: return "2x"
        case .triplet: return "3x"
        case .sixteenth: return "4x"
        }
    }

    public var pulsesPerBeat: Int {
        switch self {
        case .quarter: return 1
        case .eighth: return 2
        case .triplet: return 3
        case .sixteenth: return 4
        }
    }
}

public enum MetronomeSound: String, CaseIterable, Identifiable, Sendable {
    case classic = "CLASSIC"
    case click = "CLICK"
    case drum = "DRUM"
    case silent = "SILENT"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .classic: return "Classic"
        case .click: return "Click"
        case .drum: return "Drum"
        case .silent: return "Silent"
        }
    }
}

public struct MetronomeConfig: Equatable, Sendable {
    public static let minBpm = 30
    public static let maxBpm = 240

    public var bpm: Int
    public var timeSignature: TimeSignature
    public var subdivision: Subdivision
    public var sound: MetronomeSound
    public var accentFirstBeat: Bool
    public var vibrateOnBeat: Bool

    public init(
        bpm: Int = 120,
        timeSignature: TimeSignature = .fourFour,
        subdivision: Subdivision = .quarter,
        sound: MetronomeSound = .classic,
        accentFirstBeat: Bool = true,
        vibrateOnBeat: Bool = true
    ) {
        self.bpm = min(Self.maxBpm, max(Self.minBpm, bpm))
        self.timeSignature = timeSignature
        self.subdivision = subdivision
        self.sound = sound
        self.accentFirstBeat = accentFirstBeat
        self.vibrateOnBeat = vibrateOnBeat
    }
}

public struct MetronomeBeatState: Equatable, Sendable {
    public var isPlaying: Bool
    public var currentBeat: Int
    public var currentSubBeat: Int
    public var pulseCounter: Int64

    public init(
        isPlaying: Bool = false,
        currentBeat: Int = 0,
        currentSubBeat: Int = 0,
        pulseCounter: Int64 = 0
    ) {
        self.isPlaying = isPlaying
        self.currentBeat = currentBeat
        self.currentSubBeat = currentSubBeat
        self.pulseCounter = pulseCounter
    }
}

public enum MetronomeTiming {
    public static func samplesPerPulse(
        bpm: Int,
        pulsesPerBeat: Int,
        sampleRate: Double = 44100.0
    ) -> Int {
        let clampedBpm = min(MetronomeConfig.maxBpm, max(MetronomeConfig.minBpm, bpm))
        let pulsesPerSecond = (Double(clampedBpm) / 60.0) * Double(pulsesPerBeat)
        return max(1, Int((sampleRate / pulsesPerSecond).rounded()))
    }

    public static func calculateTapTempo(timestampsMs: [Int64]) -> Int? {
        guard timestampsMs.count >= 2 else { return nil }
        var sumIntervals: Double = 0
        var validCount = 0
        for i in 1..<timestampsMs.count {
            let diff = timestampsMs[i] - timestampsMs[i - 1]
            if diff >= 200 && diff <= 2200 {
                sumIntervals += Double(diff)
                validCount += 1
            }
        }
        guard validCount > 0 else { return nil }
        let avgIntervalMs = sumIntervals / Double(validCount)
        let bpm = Int((60000.0 / avgIntervalMs).rounded())
        return min(MetronomeConfig.maxBpm, max(MetronomeConfig.minBpm, bpm))
    }
}
