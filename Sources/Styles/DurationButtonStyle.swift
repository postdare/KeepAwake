import SwiftUI

struct DurationButtonStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(selected ? 0.28 : (configuration.isPressed ? 0.16 : 0.08)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.white.opacity(selected ? 0.38 : 0.06))
            )
            .focusable(false)
    }
}
