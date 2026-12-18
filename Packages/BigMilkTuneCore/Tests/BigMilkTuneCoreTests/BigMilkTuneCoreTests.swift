import XCTest
@testable import BigMilkTuneCore

final class BigMilkTuneCoreTests: XCTestCase {

    private func synthesizeStringWave(
        freqHz: Double,
        sampleRate: Double = 44100.0,
        numSamples: Int = 4096
    ) -> [Float] {
        (0..<numSamples).map { i in
            let t = Double(i) / sampleRate
            return Float(
                0.60 * sin(2.0 * .pi * freqHz * t) +
                0.28 * sin(2.0 * .pi * 2.0 * freqHz * t) +
                0.12 * sin(2.0 * .pi * 3.0 * freqHz * t)
            )
        }
    }

    func testYinDetectsEveryInstrumentAndTuningPresetAt44100And48000Hz() {
        let nonChromatic = TuningPresets.all.filter { !$0.isChromatic }
        XCTAssertGreaterThanOrEqual(nonChromatic.count, 34)

        for sampleRate in [44100.0, 48000.0] {
            for tuning in nonChromatic {
                let detector = YinPitchDetector(
                    sampleRate: sampleRate,
                    minFrequencyHz: tuning.instrument.minFrequencyHz,
                    maxFrequencyHz: tuning.instrument.maxFrequencyHz
                )
                for string in tuning.strings {
                    let samples = synthesizeStringWave(freqHz: string.frequencyHz, sampleRate: sampleRate)
                    let result = detector.detect(samples: samples)
                    XCTAssertNotNil(
                        result,
                        "Expected pitch at \(sampleRate) Hz for \(tuning.instrument.displayName) \(tuning.name) \(string.noteName)\(string.octave)"
                    )
                    guard let result else { continue }

                    let centsError = abs(TuningPresets.centsDifference(
                        detectedHz: result.frequencyHz,
                        targetHz: string.frequencyHz
                    ))
                    XCTAssertLessThan(
                        centsError,
                        3.0,
                        "Expected < 3 cents error for \(tuning.instrument.displayName) \(tuning.name) \(string.noteName)\(string.octave) at \(sampleRate) Hz, got \(centsError)"
                    )

                    let match = TuningPresets.match(frequencyHz: result.frequencyHz, tuning: tuning)
                    XCTAssertEqual(match.matchedString?.number, string.number)
                    XCTAssertTrue(match.isInTune)
                }
            }
        }
    }

    func testFiveStringBassLowB0AndFourStringE1() {
        for sampleRate in [44100.0, 48000.0] {
            let detector = YinPitchDetector(
                sampleRate: sampleRate,
                minFrequencyHz: Instrument.bass.minFrequencyHz,
                maxFrequencyHz: Instrument.bass.maxFrequencyHz
            )
            let bass5 = TuningPresets.byId("bass_5_standard")
            let lowB0 = bass5.strings[0]
            let resB0 = detector.detect(samples: synthesizeStringWave(freqHz: lowB0.frequencyHz, sampleRate: sampleRate))
            XCTAssertNotNil(resB0)
            let matchB0 = TuningPresets.match(frequencyHz: resB0!.frequencyHz, tuning: bass5)
            XCTAssertEqual(matchB0.targetNoteName, "B")
            XCTAssertEqual(matchB0.targetOctave, 0)
            XCTAssertTrue(matchB0.isInTune)
        }
    }

    func testFlatAndSharpCentsMeasurement() {
        let detector = YinPitchDetector(
            sampleRate: 48000.0,
            minFrequencyHz: Instrument.electricGuitar.minFrequencyHz,
            maxFrequencyHz: Instrument.electricGuitar.maxFrequencyHz
        )
        let dropC = TuningPresets.byId("drop_c")
        let lowC = dropC.strings[0]
        let flatFreq = lowC.frequencyHz * pow(2.0, -15.0 / 1200.0)
        let res = detector.detect(samples: synthesizeStringWave(freqHz: flatFreq, sampleRate: 48000.0))
        XCTAssertNotNil(res)

        let match = TuningPresets.match(frequencyHz: res!.frequencyHz, tuning: dropC)
        XCTAssertEqual(match.targetNoteName, "C")
        XCTAssertEqual(match.targetOctave, 2)
        XCTAssertFalse(match.isInTune)
        XCTAssertEqual(match.centsOff, -15.0, accuracy: 2.5)
    }

    func testSilenceReturnsNil() {
        let detector = YinPitchDetector(sampleRate: 48000.0)
        XCTAssertNil(detector.detect(samples: [Float](repeating: 0, count: 4096)))
    }

    func testChromaticMatchesFullRange() {
        let chromatic = TuningPresets.byId("chromatic")
        let detector = YinPitchDetector(
            sampleRate: 48000.0,
            minFrequencyHz: Instrument.chromatic.minFrequencyHz,
            maxFrequencyHz: Instrument.chromatic.maxFrequencyHz
        )
        let refs: [(Double, String, Int)] = [
            (41.2034, "E", 1),
            (196.0, "G", 3),
            (440.0, "A", 4),
            (587.3295, "D", 5),
            (659.2551, "E", 5)
        ]
        for (freq, note, octave) in refs {
            let res = detector.detect(samples: synthesizeStringWave(freqHz: freq, sampleRate: 48000.0))
            XCTAssertNotNil(res)
            let match = TuningPresets.match(frequencyHz: res!.frequencyHz, tuning: chromatic)
            XCTAssertEqual(match.targetNoteName, note)
            XCTAssertEqual(match.targetOctave, octave)
            XCTAssertTrue(match.isInTune)
            XCTAssertNil(match.matchedString)
        }
    }

    func testAllInstrumentsHaveUniqueTuningIds() {
        let ids = TuningPresets.all.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
        for instrument in TuningPresets.instruments {
            XCTAssertFalse(TuningPresets.forInstrument(instrument).isEmpty)
        }
    }

    func testMetronomeTimingAndTapTempo() {
        XCTAssertEqual(MetronomeTiming.samplesPerPulse(bpm: 120, pulsesPerBeat: 1, sampleRate: 44100.0), 22050)
        XCTAssertEqual(MetronomeTiming.samplesPerPulse(bpm: 120, pulsesPerBeat: 2, sampleRate: 44100.0), 11025)
        XCTAssertEqual(MetronomeTiming.calculateTapTempo(timestampsMs: [1000, 1500, 2000, 2500]), 120)
        XCTAssertNil(MetronomeTiming.calculateTapTempo(timestampsMs: [1000]))
    }
}
