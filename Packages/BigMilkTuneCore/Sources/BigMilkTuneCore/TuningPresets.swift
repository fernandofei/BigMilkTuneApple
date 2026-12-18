import Foundation

public enum InstrumentTimbre: String, Sendable, CaseIterable {
    case pluckedElectric
    case pluckedWarm
    case pluckedBright
    case bassDeep
    case bowedString
}

public enum Instrument: String, CaseIterable, Identifiable, Sendable {
    case electricGuitar = "electric_guitar"
    case acousticGuitar = "acoustic_guitar"
    case bass = "bass"
    case ukulele = "ukulele"
    case banjo = "banjo"
    case cavaquinho = "cavaquinho"
    case violaCaipira = "viola_caipira"
    case classicalViola = "classical_viola"
    case violin = "violin"
    case mandolin = "mandolin"
    case cello = "cello"
    case chromatic = "chromatic"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .electricGuitar: return "Electric Guitar"
        case .acousticGuitar: return "Acoustic Guitar"
        case .bass: return "Bass Guitar"
        case .ukulele: return "Ukulele"
        case .banjo: return "Banjo"
        case .cavaquinho: return "Cavaquinho"
        case .violaCaipira: return "Viola Caipira"
        case .classicalViola: return "Classical Viola"
        case .violin: return "Violin"
        case .mandolin: return "Mandolin"
        case .cello: return "Cello"
        case .chromatic: return "Chromatic"
        }
    }

    public var shortName: String {
        switch self {
        case .electricGuitar: return "Electric"
        case .acousticGuitar: return "Acoustic"
        case .bass: return "Bass"
        case .ukulele: return "Ukulele"
        case .banjo: return "Banjo"
        case .cavaquinho: return "Cavaquinho"
        case .violaCaipira: return "Viola Caipira"
        case .classicalViola: return "Viola"
        case .violin: return "Violin"
        case .mandolin: return "Mandolin"
        case .cello: return "Cello"
        case .chromatic: return "Chromatic"
        }
    }

    public var subtitle: String {
        switch self {
        case .electricGuitar: return "6 & 7-string"
        case .acousticGuitar: return "6-string"
        case .bass: return "4 & 5-string"
        case .ukulele: return "4-string"
        case .banjo: return "4 & 5-string"
        case .cavaquinho: return "4-string"
        case .violaCaipira: return "10-string (5 courses)"
        case .classicalViola: return "4-string bowed"
        case .violin: return "4-string bowed"
        case .mandolin: return "8-string (4 courses)"
        case .cello: return "4-string bowed"
        case .chromatic: return "All 12 notes"
        }
    }

    public var minFrequencyHz: Double {
        switch self {
        case .electricGuitar, .acousticGuitar, .cello: return 55.0
        case .bass, .chromatic: return 27.5
        case .ukulele: return 110.0
        case .banjo, .classicalViola: return 100.0
        case .cavaquinho: return 180.0
        case .violaCaipira: return 80.0
        case .violin, .mandolin: return 160.0
        }
    }

    public var maxFrequencyHz: Double {
        switch self {
        case .electricGuitar, .acousticGuitar: return 1200.0
        case .bass: return 480.0
        case .ukulele, .banjo, .violaCaipira, .classicalViola: return 1400.0
        case .cavaquinho: return 1500.0
        case .violin, .mandolin, .chromatic: return 1600.0
        case .cello: return 1000.0
        }
    }

    public var timbre: InstrumentTimbre {
        switch self {
        case .electricGuitar: return .pluckedElectric
        case .acousticGuitar, .violaCaipira, .chromatic: return .pluckedWarm
        case .bass: return .bassDeep
        case .ukulele, .banjo, .cavaquinho, .mandolin: return .pluckedBright
        case .classicalViola, .violin, .cello: return .bowedString
        }
    }
}

public struct InstrumentString: Identifiable, Equatable, Sendable {
    public var id: Int { number }
    public let number: Int
    public let noteName: String
    public let octave: Int
    public let frequencyHz: Double
    public let shortLabel: String

    public init(
        number: Int,
        noteName: String,
        octave: Int,
        frequencyHz: Double,
        shortLabel: String? = nil
    ) {
        self.number = number
        self.noteName = noteName
        self.octave = octave
        self.frequencyHz = frequencyHz
        self.shortLabel = shortLabel ?? noteName
    }
}

public struct InstrumentTuning: Identifiable, Equatable, Sendable {
    public let id: String
    public let instrument: Instrument
    public let name: String
    public let subtitle: String
    public let strings: [InstrumentString]
    public let isChromatic: Bool

    public init(
        id: String,
        instrument: Instrument,
        name: String,
        subtitle: String,
        strings: [InstrumentString],
        isChromatic: Bool = false
    ) {
        self.id = id
        self.instrument = instrument
        self.name = name
        self.subtitle = subtitle
        self.strings = strings
        self.isChromatic = isChromatic
    }
}

public struct PitchMatch: Equatable, Sendable {
    public static let inTuneThresholdCents: Double = 5.0

    public let detectedHz: Double
    public let targetNoteName: String
    public let targetOctave: Int
    public let targetHz: Double
    public let centsOff: Double
    public let matchedString: InstrumentString?

    public var isInTune: Bool {
        abs(centsOff) <= Self.inTuneThresholdCents
    }
}

public enum TuningPresets {
    private static let noteNames = [
        "C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"
    ]

    public static func midiToFrequency(_ midi: Int) -> Double {
        440.0 * pow(2.0, Double(midi - 69) / 12.0)
    }

    private static func s(
        _ number: Int,
        _ noteName: String,
        _ octave: Int,
        _ midi: Int,
        _ shortLabel: String? = nil
    ) -> InstrumentString {
        InstrumentString(
            number: number,
            noteName: noteName,
            octave: octave,
            frequencyHz: midiToFrequency(midi),
            shortLabel: shortLabel ?? noteName
        )
    }

    public static let all: [InstrumentTuning] = [
        // --- Electric Guitar ---
        InstrumentTuning(
            id: "standard",
            instrument: .electricGuitar,
            name: "Standard",
            subtitle: "E A D G B e",
            strings: [
                s(6, "E", 2, 40, "E"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "E", 4, 64, "e")
            ]
        ),
        InstrumentTuning(
            id: "drop_d",
            instrument: .electricGuitar,
            name: "Drop D",
            subtitle: "D A D G B e",
            strings: [
                s(6, "D", 2, 38, "D"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "E", 4, 64, "e")
            ]
        ),
        InstrumentTuning(
            id: "eb_standard",
            instrument: .electricGuitar,
            name: "Eb (Half-Step Down)",
            subtitle: "Eb Ab Db Gb Bb eb",
            strings: [
                s(6, "Eb", 2, 39, "Eb"),
                s(5, "Ab", 2, 44, "Ab"),
                s(4, "Db", 3, 49, "Db"),
                s(3, "Gb", 3, 54, "Gb"),
                s(2, "Bb", 3, 58, "Bb"),
                s(1, "Eb", 4, 63, "eb")
            ]
        ),
        InstrumentTuning(
            id: "d_standard",
            instrument: .electricGuitar,
            name: "D Standard",
            subtitle: "D G C F A d",
            strings: [
                s(6, "D", 2, 38, "D"),
                s(5, "G", 2, 43, "G"),
                s(4, "C", 3, 48, "C"),
                s(3, "F", 3, 53, "F"),
                s(2, "A", 3, 57, "A"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "drop_c",
            instrument: .electricGuitar,
            name: "Drop C",
            subtitle: "C G C F A d",
            strings: [
                s(6, "C", 2, 36, "C"),
                s(5, "G", 2, 43, "G"),
                s(4, "C", 3, 48, "C"),
                s(3, "F", 3, 53, "F"),
                s(2, "A", 3, 57, "A"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "electric_7_standard",
            instrument: .electricGuitar,
            name: "7-String Standard",
            subtitle: "B E A D G B e",
            strings: [
                s(7, "B", 1, 35, "B"),
                s(6, "E", 2, 40, "E"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "b"),
                s(1, "E", 4, 64, "e")
            ]
        ),

        // --- Acoustic Guitar ---
        InstrumentTuning(
            id: "acoustic_standard",
            instrument: .acousticGuitar,
            name: "Standard",
            subtitle: "E A D G B e",
            strings: [
                s(6, "E", 2, 40, "E"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "E", 4, 64, "e")
            ]
        ),
        InstrumentTuning(
            id: "acoustic_drop_d",
            instrument: .acousticGuitar,
            name: "Drop D",
            subtitle: "D A D G B e",
            strings: [
                s(6, "D", 2, 38, "D"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "E", 4, 64, "e")
            ]
        ),
        InstrumentTuning(
            id: "open_g",
            instrument: .acousticGuitar,
            name: "Open G",
            subtitle: "D G D G B d",
            strings: [
                s(6, "D", 2, 38, "D"),
                s(5, "G", 2, 43, "G"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "open_d",
            instrument: .acousticGuitar,
            name: "Open D",
            subtitle: "D A D F# A d",
            strings: [
                s(6, "D", 2, 38, "D"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "F#", 3, 54, "F#"),
                s(2, "A", 3, 57, "A"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "dadgad",
            instrument: .acousticGuitar,
            name: "DADGAD",
            subtitle: "D A D G A d",
            strings: [
                s(6, "D", 2, 38, "D"),
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "A", 3, 57, "A"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "open_c",
            instrument: .acousticGuitar,
            name: "Open C",
            subtitle: "C G C G C e",
            strings: [
                s(6, "C", 2, 36, "C"),
                s(5, "G", 2, 43, "G"),
                s(4, "C", 3, 48, "C"),
                s(3, "G", 3, 55, "G"),
                s(2, "C", 4, 60, "c"),
                s(1, "E", 4, 64, "e")
            ]
        ),

        // --- Bass Guitar ---
        InstrumentTuning(
            id: "bass_4_standard",
            instrument: .bass,
            name: "4-String Standard",
            subtitle: "E1 A1 D2 G2",
            strings: [
                s(4, "E", 1, 28, "E"),
                s(3, "A", 1, 33, "A"),
                s(2, "D", 2, 38, "D"),
                s(1, "G", 2, 43, "G")
            ]
        ),
        InstrumentTuning(
            id: "bass_4_drop_d",
            instrument: .bass,
            name: "4-String Drop D",
            subtitle: "D1 A1 D2 G2",
            strings: [
                s(4, "D", 1, 26, "D"),
                s(3, "A", 1, 33, "A"),
                s(2, "D", 2, 38, "d"),
                s(1, "G", 2, 43, "G")
            ]
        ),
        InstrumentTuning(
            id: "bass_4_eb",
            instrument: .bass,
            name: "4-String Eb (Half-Step)",
            subtitle: "Eb1 Ab1 Db2 Gb2",
            strings: [
                s(4, "Eb", 1, 27, "Eb"),
                s(3, "Ab", 1, 32, "Ab"),
                s(2, "Db", 2, 37, "Db"),
                s(1, "Gb", 2, 42, "Gb")
            ]
        ),
        InstrumentTuning(
            id: "bass_5_standard",
            instrument: .bass,
            name: "5-String Standard",
            subtitle: "B0 E1 A1 D2 G2",
            strings: [
                s(5, "B", 0, 23, "B"),
                s(4, "E", 1, 28, "E"),
                s(3, "A", 1, 33, "A"),
                s(2, "D", 2, 38, "D"),
                s(1, "G", 2, 43, "G")
            ]
        ),

        // --- Ukulele ---
        InstrumentTuning(
            id: "ukulele_standard",
            instrument: .ukulele,
            name: "Standard (High-G)",
            subtitle: "G4 C4 E4 A4",
            strings: [
                s(4, "G", 4, 67, "G"),
                s(3, "C", 4, 60, "C"),
                s(2, "E", 4, 64, "E"),
                s(1, "A", 4, 69, "A")
            ]
        ),
        InstrumentTuning(
            id: "ukulele_low_g",
            instrument: .ukulele,
            name: "Low-G",
            subtitle: "G3 C4 E4 A4",
            strings: [
                s(4, "G", 3, 55, "G"),
                s(3, "C", 4, 60, "C"),
                s(2, "E", 4, 64, "E"),
                s(1, "A", 4, 69, "A")
            ]
        ),
        InstrumentTuning(
            id: "ukulele_baritone",
            instrument: .ukulele,
            name: "Baritone",
            subtitle: "D3 G3 B3 E4",
            strings: [
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "E", 4, 64, "E")
            ]
        ),
        InstrumentTuning(
            id: "ukulele_d_tuning",
            instrument: .ukulele,
            name: "D Tuning (Traditional)",
            subtitle: "A4 D4 F#4 B4",
            strings: [
                s(4, "A", 4, 69, "A"),
                s(3, "D", 4, 62, "D"),
                s(2, "F#", 4, 66, "F#"),
                s(1, "B", 4, 71, "B")
            ]
        ),

        // --- Banjo ---
        InstrumentTuning(
            id: "banjo_open_g",
            instrument: .banjo,
            name: "5-String Open G",
            subtitle: "g4 D3 G3 B3 D4",
            strings: [
                s(5, "G", 4, 67, "g"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "G"),
                s(2, "B", 3, 59, "B"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "banjo_double_c",
            instrument: .banjo,
            name: "5-String Double C",
            subtitle: "g4 C3 G3 C4 D4",
            strings: [
                s(5, "G", 4, 67, "g"),
                s(4, "C", 3, 48, "C"),
                s(3, "G", 3, 55, "G"),
                s(2, "C", 4, 60, "c"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "banjo_open_d",
            instrument: .banjo,
            name: "5-String Open D",
            subtitle: "f#4 D3 F#3 A3 D4",
            strings: [
                s(5, "F#", 4, 66, "f#"),
                s(4, "D", 3, 50, "D"),
                s(3, "F#", 3, 54, "F#"),
                s(2, "A", 3, 57, "A"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "banjo_tenor",
            instrument: .banjo,
            name: "4-String Tenor (Jazz)",
            subtitle: "C3 G3 D4 A4",
            strings: [
                s(4, "C", 3, 48, "C"),
                s(3, "G", 3, 55, "G"),
                s(2, "D", 4, 62, "D"),
                s(1, "A", 4, 69, "A")
            ]
        ),

        // --- Cavaquinho ---
        InstrumentTuning(
            id: "cavaquinho_br",
            instrument: .cavaquinho,
            name: "Brazilian Standard",
            subtitle: "D4 G4 B4 D5",
            strings: [
                s(4, "D", 4, 62, "D"),
                s(3, "G", 4, 67, "G"),
                s(2, "B", 4, 71, "B"),
                s(1, "D", 5, 74, "d")
            ]
        ),
        InstrumentTuning(
            id: "cavaquinho_pt",
            instrument: .cavaquinho,
            name: "Portuguese Standard",
            subtitle: "D4 G4 B4 E5",
            strings: [
                s(4, "D", 4, 62, "D"),
                s(3, "G", 4, 67, "G"),
                s(2, "B", 4, 71, "B"),
                s(1, "E", 5, 76, "e")
            ]
        ),
        InstrumentTuning(
            id: "cavaquinho_c",
            instrument: .cavaquinho,
            name: "C Tuning (Minho)",
            subtitle: "C4 G4 A4 D5",
            strings: [
                s(4, "C", 4, 60, "C"),
                s(3, "G", 4, 67, "G"),
                s(2, "A", 4, 69, "A"),
                s(1, "D", 5, 74, "d")
            ]
        ),

        // --- Viola Caipira (10-string / 5 courses) ---
        InstrumentTuning(
            id: "viola_caipira_cebolao_d",
            instrument: .violaCaipira,
            name: "Cebolao in D",
            subtitle: "A2 D3 F#3 A3 D4",
            strings: [
                s(5, "A", 2, 45, "A"),
                s(4, "D", 3, 50, "D"),
                s(3, "F#", 3, 54, "F#"),
                s(2, "A", 3, 57, "a"),
                s(1, "D", 4, 62, "d")
            ]
        ),
        InstrumentTuning(
            id: "viola_caipira_cebolao_e",
            instrument: .violaCaipira,
            name: "Cebolao in E",
            subtitle: "B2 E3 G#3 B3 E4",
            strings: [
                s(5, "B", 2, 47, "B"),
                s(4, "E", 3, 52, "E"),
                s(3, "G#", 3, 56, "G#"),
                s(2, "B", 3, 59, "b"),
                s(1, "E", 4, 64, "e")
            ]
        ),
        InstrumentTuning(
            id: "viola_caipira_rio_abaixo",
            instrument: .violaCaipira,
            name: "Rio Abaixo (Open G)",
            subtitle: "G2 D3 G3 B3 D4",
            strings: [
                s(5, "G", 2, 43, "G"),
                s(4, "D", 3, 50, "D"),
                s(3, "G", 3, 55, "g"),
                s(2, "B", 3, 59, "B"),
                s(1, "D", 4, 62, "d")
            ]
        ),

        // --- Classical Viola ---
        InstrumentTuning(
            id: "classical_viola_standard",
            instrument: .classicalViola,
            name: "Standard",
            subtitle: "C3 G3 D4 A4",
            strings: [
                s(4, "C", 3, 48, "C"),
                s(3, "G", 3, 55, "G"),
                s(2, "D", 4, 62, "D"),
                s(1, "A", 4, 69, "A")
            ]
        ),

        // --- Violin ---
        InstrumentTuning(
            id: "violin_standard",
            instrument: .violin,
            name: "Standard",
            subtitle: "G3 D4 A4 E5",
            strings: [
                s(4, "G", 3, 55, "G"),
                s(3, "D", 4, 62, "D"),
                s(2, "A", 4, 69, "A"),
                s(1, "E", 5, 76, "E")
            ]
        ),

        // --- Mandolin ---
        InstrumentTuning(
            id: "mandolin_standard",
            instrument: .mandolin,
            name: "Standard (4 Courses)",
            subtitle: "G3 D4 A4 E5",
            strings: [
                s(4, "G", 3, 55, "G"),
                s(3, "D", 4, 62, "D"),
                s(2, "A", 4, 69, "A"),
                s(1, "E", 5, 76, "E")
            ]
        ),

        // --- Cello ---
        InstrumentTuning(
            id: "cello_standard",
            instrument: .cello,
            name: "Standard",
            subtitle: "C2 G2 D3 A3",
            strings: [
                s(4, "C", 2, 36, "C"),
                s(3, "G", 2, 43, "G"),
                s(2, "D", 3, 50, "D"),
                s(1, "A", 3, 57, "A")
            ]
        ),

        // --- Chromatic ---
        InstrumentTuning(
            id: "chromatic",
            instrument: .chromatic,
            name: "Chromatic",
            subtitle: "All 12 notes (28–1600 Hz)",
            strings: [],
            isChromatic: true
        )
    ]

    public static let instruments: [Instrument] = Instrument.allCases

    public static func forInstrument(_ instrument: Instrument) -> [InstrumentTuning] {
        all.filter { $0.instrument == instrument }
    }

    public static func defaultForInstrument(_ instrument: Instrument) -> InstrumentTuning {
        forInstrument(instrument).first ?? all[0]
    }

    public static func byId(_ id: String) -> InstrumentTuning {
        all.first { $0.id == id } ?? all[0]
    }

    public static func centsDifference(detectedHz: Double, targetHz: Double) -> Double {
        1200.0 * (log(detectedHz / targetHz) / log(2.0))
    }

    public static func match(
        frequencyHz: Double,
        tuning: InstrumentTuning,
        lockedString: InstrumentString? = nil
    ) -> PitchMatch {
        if let locked = lockedString {
            return PitchMatch(
                detectedHz: frequencyHz,
                targetNoteName: locked.noteName,
                targetOctave: locked.octave,
                targetHz: locked.frequencyHz,
                centsOff: centsDifference(detectedHz: frequencyHz, targetHz: locked.frequencyHz),
                matchedString: locked
            )
        }

        if tuning.isChromatic || tuning.strings.isEmpty {
            let exactMidi = 69.0 + 12.0 * (log(frequencyHz / 440.0) / log(2.0))
            let nearestMidi = Int(exactMidi.rounded())
            let noteIndex = ((nearestMidi % 12) + 12) % 12
            let octave = (nearestMidi / 12) - 1
            let targetHz = midiToFrequency(nearestMidi)
            return PitchMatch(
                detectedHz: frequencyHz,
                targetNoteName: noteNames[noteIndex],
                targetOctave: octave,
                targetHz: targetHz,
                centsOff: centsDifference(detectedHz: frequencyHz, targetHz: targetHz),
                matchedString: nil
            )
        }

        let closest = tuning.strings.min { a, b in
            abs(centsDifference(detectedHz: frequencyHz, targetHz: a.frequencyHz)) <
                abs(centsDifference(detectedHz: frequencyHz, targetHz: b.frequencyHz))
        } ?? tuning.strings[0]

        return PitchMatch(
            detectedHz: frequencyHz,
            targetNoteName: closest.noteName,
            targetOctave: closest.octave,
            targetHz: closest.frequencyHz,
            centsOff: centsDifference(detectedHz: frequencyHz, targetHz: closest.frequencyHz),
            matchedString: closest
        )
    }
}
