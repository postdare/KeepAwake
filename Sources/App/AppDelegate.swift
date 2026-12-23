import AppKit
import Observation
import SwiftUI
import QuartzCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var hostingController: NSHostingController<PanelView>!
    private var presented = false
    private var panel: NSPanel!
    private var statusMenu: NSMenu!
    private var panelContainer: NSView!
    private var eventMonitor: Any?
    private var lastToggleAt: Date = .distantPast
    private var isAnimatingPanel = false
    private let keeper = WakeKeeper()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupMainMenu()
        setupStatusItem()
        setupPanel()
        observeKeeper()
        updateMenuBar()
        if CommandLine.arguments.contains("--selftest") {
            keeper.start(mode: .task, duration: .h1)
        }
        if CommandLine.arguments.contains("--preview") {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.6))
                self.showPanel()
            }
        }
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.setButtonType(.momentaryChange)
            // 禁止瞬时闪烁，选中态由 button.highlight(_:) 持续控制。
            (button.cell as? NSButtonCell)?.highlightsBy = []
            button.target = self
            button.action = #selector(togglePanel)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            // 模板图标 + 标题均由系统按菜单栏明暗着色，浅色/深色菜单栏都可见
            button.imagePosition = .imageLeading
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            applyMenuBarIcon(active: false, timeText: "")
        }
    }

    private func setupStatusMenu() {
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.minimumWidth = 248

        let contentItem = NSMenuItem()
        let contentView = NSHostingView(
            rootView: PanelView(keeper: keeper, close: { [weak self] in
                self?.statusMenu?.cancelTracking()
            })
        )
        contentView.frame = NSRect(x: 0, y: 0, width: 248, height: 320)
        contentItem.view = contentView
        menu.addItem(contentItem)

        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "")
        quitItem.target = self
        menu.addItem(quitItem)
        statusMenu = menu
        statusMenu.delegate = self
    }

    /// 最小应用主菜单：为「关于 / 退出 (⌘Q)」提供标准菜单栏命令与键盘快捷键。
    /// accessory 应用不显示主菜单栏，但保留 mainMenu 使快捷键在应用前台时生效。
    private func setupMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        let aboutItem = NSMenuItem(title: "关于", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        appMenu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        appMenu.addItem(quitItem)
        appMenuItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }

    private func setupPanel() {
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 248, height: 320),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        // 玻璃材质自身已有柔和层次，关闭窗口黑色投影，避免边缘发黑。
        panel.hasShadow = false
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        hostingController = NSHostingController(
            rootView: PanelView(keeper: keeper, close: { [weak self] in self?.closePanel() })
        )

        let container = NSView(frame: NSRect(x: 0, y: 0, width: 248, height: 320))
        panelContainer = container
        // 玻璃面板由系统材质负责绘制。不要再叠加不透明黑底或黑色 tint，
        // 否则背景内容无法透出，面板会变成纯黑色。
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor
        container.layer?.cornerRadius = 16
        container.layer?.masksToBounds = true
        let effect = NSVisualEffectView(frame: container.bounds)
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 16
        effect.layer?.masksToBounds = true
        effect.autoresizingMask = [.width, .height]
        container.addSubview(effect)

        let hostingView = hostingController.view
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        container.addSubview(hostingView)
        panel.contentView = container
    }

    /// @Observable 没有 objectWillChange，用 withObservationTracking 追踪计时/状态变化并重画菜单栏图标
    private func observeKeeper() {
        withObservationTracking {
            _ = keeper.isActive
            _ = keeper.activeDuration
            _ = keeper.remaining
            _ = keeper.lastError
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.observeKeeper()
                self.updateMenuBar()
            }
        }
    }

    private func updateMenuBar() {
        let active = keeper.isActive
        let timeText = active ? (keeper.activeDuration?.seconds == nil ? "∞" : keeper.remainingText) : ""
        applyMenuBarIcon(active: active, timeText: timeText)
    }

    /// 用 SF Symbol 模板图标表达状态：未激活为轮廓太阳，激活为填充太阳并附剩余时间。
    /// isTemplate = true，系统按菜单栏明暗自动着色，深浅菜单栏均清晰可见。
    private func applyMenuBarIcon(active: Bool, timeText: String) {
        guard let button = statusItem.button else { return }
        button.image = StatusIconRenderer.image(active: active)
        button.title = timeText.isEmpty ? "" : timeText
        button.setAccessibilityLabel(active ? "常亮中" : "常亮")
    }

    @objc private func togglePanel() {
        // 左键负责展开/收起自定义玻璃面板，右键负责显示退出菜单。
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseDown || event?.type == .rightMouseUp
            || (event?.modifierFlags.contains(.control) ?? false)
            || NSEvent.pressedMouseButtons == 2
        if isRightClick {
            showQuitMenu()
            return
        }
        lastToggleAt = .now
        if panel.isVisible {
            closePanel()
        } else {
            showPanel()
        }
    }

    private func showQuitMenu() {
        // 右键只弹菜单，绝不展开面板
        if panel.isVisible { closePanel() }
        let menu = NSMenu()
        let aboutItem = NSMenuItem(title: "关于", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出", action: #selector(quitApp), keyEquivalent: "")
        quitItem.target = self
        menu.addItem(quitItem)
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    @objc private func showAbout() {
        let credits = NSTextView(frame: NSRect(x: 0, y: 0, width: 320, height: 64))
        credits.isEditable = false
        credits.isSelectable = true
        credits.drawsBackground = false
        credits.textContainerInset = .zero
        credits.string = "防止 Mac 休眠的菜单栏工具\\nGitHub: github.com/postdare/KeepAwake"
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "常亮",
            .applicationVersion: "1.0",
            .credits: credits,
        ])
    }

    private func showPanel() {
        lastToggleAt = .now
        // 以鼠标所在屏幕为准：状态栏项在每块屏幕的菜单栏上各有一份，副屏点击时要落在副屏
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let buttonRect = statusItem.button?.window?.convertToScreen(statusItem.button?.bounds ?? .zero)
        let buttonOnScreen = buttonRect.flatMap { rect in
            screen.frame.contains(NSPoint(x: rect.midX, y: rect.midY)) ? rect.midX : nil
        }
        let anchorX = buttonOnScreen ?? (screen.frame.contains(mouse) ? mouse.x : visible.maxX - 45)
        let size = hostingController.view.fittingSize
        let width = max(size.width, 248)
        let height = max(size.height, 100)
        let x = min(max(anchorX - width / 2, visible.minX + 8), visible.maxX - width - 8)
        let y = visible.maxY - 6 - height
        let targetFrame = NSRect(x: x, y: y, width: width, height: height)
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.alphaValue = 1
        panel.setFrame(targetFrame, display: false)
        presented = true
        updateMenuBar()
        panel.orderFront(nil)
        panel.becomeKey()

        if reduceMotion {
            panelContainer.layer?.transform = CATransform3DIdentity
            panelContainer.layer?.opacity = 1
        } else {
            isAnimatingPanel = true
            // 从菜单栏 icon 正下方开始向下四散。顶部中心固定，面板向下展开。
            let layer = panelContainer.layer!
            layer.removeAllAnimations()
            layer.anchorPoint = CGPoint(x: 0.5, y: 1)
            layer.position = CGPoint(x: panelContainer.bounds.midX, y: panelContainer.bounds.maxY)
            layer.transform = CATransform3DMakeScale(0.72, 0.72, 1)
            layer.opacity = 0
            addExpansionAnimation(to: layer)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) { [weak self] in
                self?.isAnimatingPanel = false
            }
        }
        if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            Task { @MainActor in
                guard let self, self.panel.isVisible else { return }
                if Date.now.timeIntervalSince(self.lastToggleAt) < 0.35 { return }
                let location = event.locationInWindow
                // 菜单栏区域的点击交给系统/会话处理，不算点外部
                let inMenuBar = NSScreen.screens.contains { screen in
                    screen.frame.contains(location) && location.y > screen.visibleFrame.maxY
                }
                if inMenuBar { return }
                self.closePanel()
            }
        }
    }

    private func closePanel() {
        lastToggleAt = .now
        presented = false
        updateMenuBar()
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }

        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        guard panel.isVisible, !reduceMotion else {
            panel.alphaValue = 1
            panel.orderOut(nil)
            return
        }

        isAnimatingPanel = true
        let layer = panelContainer.layer!
        layer.removeAllAnimations()
        layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        layer.position = CGPoint(x: panelContainer.bounds.midX, y: panelContainer.bounds.maxY)
        layer.transform = CATransform3DMakeScale(0.72, 0.72, 1)
        layer.opacity = 0
        let scale = CASpringAnimation(keyPath: "transform")
        scale.fromValue = CATransform3DIdentity
        scale.toValue = CATransform3DMakeScale(0.72, 0.72, 1)
        scale.mass = 1
        scale.stiffness = 280
        scale.damping = 26
        scale.initialVelocity = 0
        scale.duration = scale.settlingDuration
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        fade.duration = 0.14
        fade.timingFunction = CAMediaTimingFunction(name: .easeIn)
        layer.add(scale, forKey: "panelCollapseScale")
        layer.add(fade, forKey: "panelCollapseFade")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self else { return }
            self.panel.orderOut(nil)
            layer.removeAllAnimations()
            layer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            layer.position = CGPoint(x: panelContainer.bounds.midX, y: panelContainer.bounds.midY)
            layer.transform = CATransform3DIdentity
            layer.opacity = 1
            self.isAnimatingPanel = false
        }
    }

    private func addExpansionAnimation(to layer: CALayer) {
        let scale = CASpringAnimation(keyPath: "transform")
        scale.fromValue = CATransform3DMakeScale(0.72, 0.72, 1)
        scale.toValue = CATransform3DIdentity
        scale.mass = 1
        scale.stiffness = 260
        scale.damping = 22
        scale.initialVelocity = 0
        scale.duration = scale.settlingDuration

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = 0.16
        fade.timingFunction = CAMediaTimingFunction(name: .easeOut)

        layer.add(scale, forKey: "panelExpansionScale")
        layer.add(fade, forKey: "panelExpansionFade")
        layer.transform = CATransform3DIdentity
        layer.opacity = 1
    }
}

extension AppDelegate: NSMenuDelegate {
    nonisolated func menuDidEndTracking(_ menu: NSMenu) {
        Task { @MainActor [weak self] in
            self?.presented = false
            self?.statusItem.button?.highlight(false)
        }
    }
}
