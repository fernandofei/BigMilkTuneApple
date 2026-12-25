import AVFoundation
import Foundation
#if os(iOS)
import UIKit
#elseif os(watchOS)
import WatchKit
#endif

public enum MicPermissionState: Equatable, Sendable {
    case undetermined
    case granted
    case denied
}

@MainActor
public final class BigMilkTuneViewModel: ObservableObject {
    private enum Keys {
        static let tuning = "bigmilktune_tuning_id"
        static let micSensitivity = "bigmilktune_mic_sensitivity"
        static let bpm = "bigmilktune_metronome_bpm"
        static let timeSignature = "bigmilktune_metronome_time_sig"
        static let subdivision = "bigmilktune_metronome_subdiv"
        static let sound = "bigmilktune_metronome_sound"
        static let accent = "bigmilktune_metronome_accent"
        static let vibrate = "bigmilktune_metronome_vibrate"
    }

    private let defaults: UserDefaults
    private let tunerEngine = TunerEngine()
    private let toneGenerator = ToneGenerator()
    private let metronomeEngine = MetronomeEngine()

    @Published public private(set) var selectedTuning: InstrumentTuning
    @Published public private(set) var lockedString: InstrumentString?
    @Published public private(set) var lastPlayedStringNumber: Int?
    @Published public private(set) var toneRepeatIntervalSeconds: Int?
    @Published public private(set) var micSensitivity: Float = 0.55
    @Published public private(set) var tunerAudioReading = TunerAudioReading()
    @Published public private(set) var micPermission: MicPermissionState = .undetermined

    @Published public private(set) var metronomeConfig: MetronomeConfig
    @Published public private(set) var metronomeBeatState = MetronomeBeatState()

    private var tapTimestampsMs: [Int64] = []
    private var repeatTask: Task<Void, Never>?

    public var selectedInstrument: Instrument {
        selectedTuning.instrument
    }

    public var currentPitchMatch: PitchMatch? {
        guard let freq = tunerAudioReading.frequencyHz else { return nil }
        return TuningPresets.match(
            frequencyHz: freq,
            tuning: selectedTuning,
            lockedString: lockedString
        )
    }

    public var shouldKeepScreenAwake: Bool {
        tunerAudioReading.isListening || metronomeBeatState.isPlaying
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let savedTuningId = defaults.string(forKey: Keys.tuning) ?? "standard"
        let initialTuning = TuningPresets.byId(savedTuningId)
        self.selectedTuning = initialTuning
        self.metronomeConfig = Self.loadMetronomeConfig(from: defaults)
        let savedSens = defaults.object(forKey: Keys.micSensitivity) as? Float ?? 0.55
        self.micSensitivity = min(1.0, max(0.0, savedSens))

        tunerEngine.setSensitivity(self.micSensitivity)

        tunerEngine.setFrequencyRange(
            minHz: initialTuning.instrument.minFrequencyHz,
            maxHz: initialTuning.instrument.maxFrequencyHz
        )

        tunerEngine.onReading = { [weak self] reading in
            Task { @MainActor [weak self] in
                self?.tunerAudioReading = reading
            }
        }

        metronomeEngine.onBeat = { [weak self] beatState, shouldVibrate, isAccent in
            Task { @MainActor [weak self] in
                self?.metronomeBeatState = beatState
                if shouldVibrate {
                    self?.triggerBeatHaptic(isAccent: isAccent)
                }
            }
        }

        refreshMicPermission()
    }

    // MARK: - Microphone Permission

    public func refreshMicPermission() {
        #if os(iOS) || os(watchOS)
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            micPermission = .granted
        case .denied:
            micPermission = .denied
        case .undetermined:
            micPermission = .undetermined
        @unknown default:
            micPermission = .undetermined
        }
        #else
        micPermission = .granted
        #endif
    }

    public func requestMicPermissionAndStart() {
        #if os(iOS) || os(watchOS)
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.micPermission = granted ? .granted : .denied
                if granted {
                    self.startTuner()
                }
            }
        }
        #else
        micPermission = .granted
        startTuner()
        #endif
    }

    // MARK: - Tuner Controls

    public func startTuner() {
        refreshMicPermission()
        guard micPermission == .granted else { return }
        stopMetronome()
        let inst = selectedTuning.instrument
        tunerEngine.setFrequencyRange(minHz: inst.minFrequencyHz, maxHz: inst.maxFrequencyHz)
        tunerEngine.start()
    }

    public func stopTuner() {
        stopToneRepeat()
        tunerEngine.stop()
        toneGenerator.stop()
    }

    public func selectInstrument(_ instrument: Instrument) {
        guard selectedTuning.instrument != instrument else { return }
        selectTuning(TuningPresets.defaultForInstrument(instrument))
    }

    public func selectTuning(_ tuning: InstrumentTuning) {
        stopToneRepeat()
        defaults.set(tuning.id, forKey: Keys.tuning)
        tunerEngine.setFrequencyRange(
            minHz: tuning.instrument.minFrequencyHz,
            maxHz: tuning.instrument.maxFrequencyHz
        )
        selectedTuning = tuning
        lockedString = nil
        lastPlayedStringNumber = nil
    }

    public func toggleLockString(_ string: InstrumentString) {
        if lockedString?.number == string.number {
            lockedString = nil
        } else {
            lockedString = string
        }
    }

    public func clearLockedString() {
        stopToneRepeat()
        lockedString = nil
    }

    public func playReferenceString(_ string: InstrumentString) {
        lastPlayedStringNumber = string.number
        if toneRepeatIntervalSeconds == 0 {
            repeatTask?.cancel()
            repeatTask = nil
            toneGenerator.playContinuous(frequencyHz: string.frequencyHz, timbre: selectedInstrument.timbre)
        } else {
            toneGenerator.playNote(frequencyHz: string.frequencyHz, timbre: selectedInstrument.timbre)
            restartToneRepeatIfNeeded(for: string)
        }
    }

    public func setMicSensitivity(_ value: Float) {
        let clamped = min(1.0, max(0.0, value))
        micSensitivity = clamped
        defaults.set(clamped, forKey: Keys.micSensitivity)
        tunerEngine.setSensitivity(clamped)
    }

    public func cycleToneRepeatInterval() {
        let next: Int?
        switch toneRepeatIntervalSeconds {
        case nil: next = 1
        case 1: next = 3
        case 3: next = 5
        case 5: next = 0 // Continuous
        default: next = nil
        }
        toneRepeatIntervalSeconds = next

        if next == nil {
            stopToneRepeat()
        } else if let target = lockedString ?? selectedTuning.strings.first(where: { $0.number == lastPlayedStringNumber }) {
            restartToneRepeatIfNeeded(for: target)
        }
    }

    private func restartToneRepeatIfNeeded(for string: InstrumentString) {
        repeatTask?.cancel()
        repeatTask = nil
        guard let interval = toneRepeatIntervalSeconds else { return }
        let freq = string.frequencyHz
        let timbre = selectedInstrument.timbre
        if interval == 0 {
            toneGenerator.playContinuous(frequencyHz: freq, timbre: timbre)
            return
        }
        let sleepNs = UInt64(interval) * 1_000_000_000
        repeatTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: sleepNs)
                guard !Task.isCancelled, let self, self.toneRepeatIntervalSeconds == interval else { break }
                self.toneGenerator.playNote(frequencyHz: freq, timbre: timbre)
            }
        }
    }

    private func stopToneRepeat() {
        repeatTask?.cancel()
        repeatTask = nil
        toneGenerator.stop()
    }

    public func triggerInTuneHaptic() {
        #if os(iOS)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
    }

    // MARK: - Metronome Controls

    public func toggleMetronome() {
        if metronomeBeatState.isPlaying {
            stopMetronome()
        } else {
            stopTuner()
            metronomeEngine.start(initialConfig: metronomeConfig)
        }
    }

    public func stopMetronome() {
        metronomeEngine.stop()
    }

    public func adjustBpm(_ delta: Int) {
        setBpm(metronomeConfig.bpm + delta)
    }

    public func setBpm(_ bpm: Int) {
        updateMetronomeConfig { cfg in
            cfg.bpm = min(MetronomeConfig.maxBpm, max(MetronomeConfig.minBpm, bpm))
        }
    }

    public func onTapTempo() {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000.0)
        if let last = tapTimestampsMs.last, nowMs - last > 2500 {
            tapTimestampsMs.removeAll()
        }
        tapTimestampsMs.append(nowMs)
        while tapTimestampsMs.count > 6 {
            tapTimestampsMs.removeFirst()
        }
        if let estimated = MetronomeTiming.calculateTapTempo(timestampsMs: tapTimestampsMs) {
            setBpm(estimated)
        }
    }

    public func setTimeSignature(_ ts: TimeSignature) {
        updateMetronomeConfig { $0.timeSignature = ts }
    }

    public func setSubdivision(_ sub: Subdivision) {
        updateMetronomeConfig { $0.subdivision = sub }
    }

    public func setSound(_ sound: MetronomeSound) {
        updateMetronomeConfig { $0.sound = sound }
    }

    public func toggleAccentFirstBeat() {
        updateMetronomeConfig { $0.accentFirstBeat.toggle() }
    }

    public func toggleVibrateOnBeat() {
        updateMetronomeConfig { $0.vibrateOnBeat.toggle() }
    }

    public func stopAllAudio() {
        stopTuner()
        stopMetronome()
    }

    private func triggerBeatHaptic(isAccent: Bool) {
        #if os(iOS)
        let generator = UIImpactFeedbackGenerator(style: isAccent ? .heavy : .light)
        generator.impactOccurred()
        #elseif os(watchOS)
        WKInterfaceDevice.current().play(isAccent ? .directionUp : .click)
        #endif
    }

    private func updateMetronomeConfig(_ mutate: (inout MetronomeConfig) -> Void) {
        var updated = metronomeConfig
        mutate(&updated)
        metronomeConfig = updated
        metronomeEngine.updateConfig(updated)
        saveMetronomeConfig(updated)
    }

    private static func loadMetronomeConfig(from defaults: UserDefaults) -> MetronomeConfig {
        let rawBpm = defaults.object(forKey: Keys.bpm) as? Int ?? 120
        let ts = TimeSignature(rawValue: defaults.string(forKey: Keys.timeSignature) ?? "") ?? .fourFour
        let sub = Subdivision(rawValue: defaults.string(forKey: Keys.subdivision) ?? "") ?? .quarter
        let sound = MetronomeSound(rawValue: defaults.string(forKey: Keys.sound) ?? "") ?? .classic
        let accent = defaults.object(forKey: Keys.accent) as? Bool ?? true
        let vibrate = defaults.object(forKey: Keys.vibrate) as? Bool ?? true
        return MetronomeConfig(
            bpm: rawBpm,
            timeSignature: ts,
            subdivision: sub,
            sound: sound,
            accentFirstBeat: accent,
            vibrateOnBeat: vibrate
        )
    }

    private func saveMetronomeConfig(_ cfg: MetronomeConfig) {
        defaults.set(cfg.bpm, forKey: Keys.bpm)
        defaults.set(cfg.timeSignature.rawValue, forKey: Keys.timeSignature)
        defaults.set(cfg.subdivision.rawValue, forKey: Keys.subdivision)
        defaults.set(cfg.sound.rawValue, forKey: Keys.sound)
        defaults.set(cfg.accentFirstBeat, forKey: Keys.accent)
        defaults.set(cfg.vibrateOnBeat, forKey: Keys.vibrate)
    }
}
