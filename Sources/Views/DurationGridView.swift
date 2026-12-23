import SwiftUI

struct DurationGridView: View {
    let keeper: WakeKeeper
    let mode: KeepMode

    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        LazyVGrid(columns: Self.columns, spacing: 8) {
            ForEach(KeepDuration.allCases) { duration in
                Button(duration.label, action: { start(duration) })
                    .buttonStyle(DurationButtonStyle(
                        selected: keeper.isActive && keeper.activeDuration == duration
                    ))
                    .accessibilityLabel(duration.label)
            }
        }
    }

    private func start(_ duration: KeepDuration) {
        keeper.start(mode: mode, duration: duration)
    }
}
