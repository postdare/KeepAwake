import SwiftUI

struct PanelHeaderView: View {
    let keeper: WakeKeeper
    let close: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "sun.max.fill")
                .foregroundStyle(.white.opacity(0.9))
                .accessibilityHidden(true)
            Text("常亮")
                .font(.headline)
            Spacer()
            Button(keeper.isActive ? "停止" : "关闭", action: primaryAction)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .focusable(false)
                .accessibilityLabel(keeper.isActive ? "停止" : "关闭")
        }
    }

    private func primaryAction() {
        if keeper.isActive {
            keeper.stop()
        } else {
            close()
        }
    }
}
