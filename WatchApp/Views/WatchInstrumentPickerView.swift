import BigMilkTuneCore
import SwiftUI

struct WatchInstrumentPickerView: View {
    let selectedTuning: InstrumentTuning
    let onSelectTuning: (InstrumentTuning) -> Void

    var body: some View {
        List {
            ForEach(TuningPresets.instruments) { instrument in
                let tunings = TuningPresets.forInstrument(instrument)
                let isSelected = instrument == selectedTuning.instrument

                if tunings.count <= 1, let onlyTuning = tunings.first {
                    Button {
                        onSelectTuning(onlyTuning)
                    } label: {
                        instrumentRow(instrument: instrument, count: 1, isSelected: isSelected)
                    }
                } else {
                    NavigationLink {
                        WatchTuningPickerView(
                            instrument: instrument,
                            selectedTuning: selectedTuning,
                            onSelectTuning: onSelectTuning
                        )
                    } label: {
                        instrumentRow(instrument: instrument, count: tunings.count, isSelected: isSelected)
                    }
                }
            }
        }
        .navigationTitle("Instrument")
    }

    private func instrumentRow(instrument: Instrument, count: Int, isSelected: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(instrument.displayName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(isSelected ? BigMilkColors.candyAppleRed : BigMilkColors.textPrimary)
                Text(count > 1 ? "\(instrument.subtitle) · \(count) tunings" : instrument.subtitle)
                    .font(.system(size: 10.5))
                    .foregroundColor(BigMilkColors.textSecondary)
            }
            Spacer()
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(BigMilkColors.candyAppleRed)
            }
        }
    }
}

struct WatchTuningPickerView: View {
    let instrument: Instrument
    let selectedTuning: InstrumentTuning
    let onSelectTuning: (InstrumentTuning) -> Void

    var body: some View {
        List {
            ForEach(TuningPresets.forInstrument(instrument)) { tuning in
                let isSelected = tuning.id == selectedTuning.id
                Button {
                    onSelectTuning(tuning)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tuning.name)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundColor(isSelected ? BigMilkColors.candyAppleRed : BigMilkColors.textPrimary)
                            Text(tuning.subtitle)
                                .font(.system(size: 10.5))
                                .foregroundColor(BigMilkColors.textSecondary)
                        }
                        Spacer()
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(BigMilkColors.candyAppleRed)
                        }
                    }
                }
            }
        }
        .navigationTitle(instrument.shortName)
    }
}
