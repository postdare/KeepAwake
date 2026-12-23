import SwiftUI

struct ModeListView: View {
    let keeper: WakeKeeper
    @Binding var mode: KeepMode

    var body: some View {
        VStack(spacing: 4) {
            ForEach(KeepMode.allCases) { candidate in
                Button(action: { select(candidate) }) {
                    HStack {
                        Text(candidate.rawValue)
                        Spacer()
                        if mode == candidate {
                            Image(systemName: "checkmark")
                                .font(.caption.weight(.bold))
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 32)
                    .contentShape(Rectangle())
                }
                .buttonStyle(ModeButtonStyle(selected: mode == candidate))
                .accessibilityLabel(candidate.rawValue)
            }
        }
    }

    private func select(_ candidate: KeepMode) {
        mode = candidate
        if keeper.isActive, let duration = keeper.activeDuration {
            keeper.start(mode: candidate, duration: duration)
        }
    }
}
