import SwiftUI

struct ModeButtonStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: selected ? .semibold : .regular))
            .foregroundStyle(.white.opacity(selected ? 1 : 0.85))
            .background(
                RoundedRectangle(cornerRadius: 9)
                    .fill(Color.white.opacity(selected ? 0.16 : 0))
            )
            .focusable(false)
    }
}
