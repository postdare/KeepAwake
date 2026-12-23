# KeepAwake（常亮）

macOS 菜单栏小工具，可按 1h、2h、4h、8h、12h 或无限时长保持屏幕和/或任务不休眠（IOKit power assertion）。

## 安装

### Homebrew（推荐）

```bash
brew tap postdare/tap
brew install --cask keepawake
```

卸载：

```bash
brew uninstall --cask keepawake
```

### GitHub Release

从 [Releases](https://github.com/postdare/KeepAwake/releases) 下载最新的 `KeepAwake-*.zip`，解压后将 `KeepAwake.app` 拖入“应用程序”目录。

当前版本要求 macOS 14 Sonoma 或更高版本。

由于当前版本使用 ad-hoc 签名，首次打开时如果 macOS 提示无法验证开发者，请在 Finder 中右键点击 `KeepAwake.app`，选择“打开”，然后再次确认。

### 从源码构建

需要 macOS 14 或更高版本，以及系统 Swift 编译工具。执行：

```bash
git clone https://github.com/postdare/KeepAwake.git
cd KeepAwake
./build.sh
open KeepAwake.app
```

也可以将生成的 `KeepAwake.app` 拖入“应用程序”目录。

## 使用

- 左键点击菜单栏图标，展开或收起面板。
- 在面板中选择时长，开始保持屏幕和/或任务不休眠。
- 点击“停止”取消保持，点击“关闭”收起面板。
- 右键点击菜单栏图标，打开菜单并选择“退出”。
- 面板底部的“退出”按钮也可以退出应用。

## 结构

- `Sources/Models` — `KeepMode`（屏幕与任务、仅保持任务、仅保持屏幕）、`KeepDuration`
- `Sources/Engine/WakeKeeper.swift` — `@Observable` 的保持引擎（IOKit 断言和倒计时 Task）
- `Sources/Views` — `PanelView` 及头部、时长格、模式列表、底部栏子视图
- `Sources/Styles` — 按钮样式
- `Sources/App` — `AppDelegate`（菜单栏项、玻璃面板、右键退出、状态栏图标绘制、入口）
- `Resources/KeepAwake.icns` — macOS App 图标

## 构建

```bash
./build.sh
```

依赖系统 `swiftc`（Swift 6.x），无第三方依赖。产物为 `KeepAwake.app`，使用 ad-hoc 签名。
