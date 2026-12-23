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
                .help("退出常亮")
                .accessibilityLabel("退出常亮")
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
        }
        // 未启用时不显示状态文字，只保留简洁图标与操作入口，避免“未激活”类授权歧义
    }

    private func quit() {
        NSApp.terminate(nil)
    }
}
