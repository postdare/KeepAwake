# KeepAwake（常亮）

macOS 菜单栏小工具：按 1h/2h/4h/8h/12h/∞ 保持屏幕和/或任务不休眠（IOKit power assertion）。

## 使用

```bash
open -a "$(pwd)/KeepAwake.app"
```

- 左键点菜单栏图标：展开/收起面板。
- 面板里选时长即开始保持；「停止」取消保持，「关闭」收起面板。
- 右键菜单栏图标：退出常亮。
- 面板底部「退出」也可退出。

## 结构

- `Sources/Models` — `KeepMode`（屏幕与任务/仅保持任务/仅保持屏幕）、`KeepDuration`
- `Sources/Engine/WakeKeeper.swift` — `@Observable` 的保持引擎（IOKit 断言 + 倒计时 Task）
- `Sources/Views` — `PanelView` 及头部、时长格、模式列表、底部栏子视图
- `Sources/Styles` — 按钮样式
- `Sources/App` — `AppDelegate`（菜单栏项、面板、右键退出、macOS 27 expanded-interface 会话）、状态栏图标绘制、入口

## 构建

```bash
./build.sh
```

依赖系统 `swiftc`（Swift 6.x），无第三方依赖。产物为 `KeepAwake.app`（ad-hoc 签名）。
