import AppKit

/// 菜单栏图标统一使用 SF Symbol 模板样式：`isTemplate = true` 后由系统按菜单栏明暗
/// 自动着色，浅色/深色菜单栏都清晰可见，避免自绘图标与系统模板图标风格混杂。
/// 未使用时为轮廓太阳，保持常亮时为填充太阳。
enum StatusIconRenderer {
    static func image(active: Bool) -> NSImage? {
        let name = active ? "sun.max.fill" : "sun.max"
        let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "常亮")?
            .withSymbolConfiguration(config)
        image?.isTemplate = true
        return image
    }
}
