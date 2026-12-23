import SwiftUI

struct PanelView: View {
    let keeper: WakeKeeper
    var close: () -> Void = {}
    @State private var mode: KeepMode = .task

    var body: some View {
        VStack(spacing: 12) {
            PanelHeaderView(keeper: keeper, close: close)
            DurationGridView(keeper: keeper, mode: mode)
            Divider()
            ModeListView(keeper: keeper, mode: $mode)
            Divider()
            PanelFooterView(keeper: keeper, mode: mode)
        }
        .padding(14)
        .frame(width: 248)
        .focusEffectDisabled(true)
        .environment(\.colorScheme, .dark)
    }
}
