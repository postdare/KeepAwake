import AppKit
import SwiftUI

struct PanelFooterView: View {
    let keeper: WakeKeeper
    let mode: KeepMode

    var body: some View {
        HStack {
            Text(mode.rawValue)
            Spacer()
            statusText
            Divider().frame(height: 10)
            Button("退出", action: quit)
                .buttonStyle(.plain)
                .focusable(false)
                .help("退出")
                .accessibilityLabel("退出")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var statusText: some View {
        if keeper.isActive, let active = keeper.activeDuration {
            if active.seconds != nil {
                Text("剩余 \(keeper.remainingText)")
                    .monospacedDigit()
            } else {
                Text("无限")
            }
        } else if let error = keeper.lastError {
            Text(error)
                .foregroundStyle(.orange)
        }
    }

    private func quit() {
        NSApp.terminate(nil)
    }
}
