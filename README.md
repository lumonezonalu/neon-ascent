# Neon Ascent（霓虹冲刺）

一款使用 **Godot 4.8** 开发的 iOS 竖屏单手闪避冲刺街机游戏，零外部美术/音频资产依赖（纯矢量绘制 + 内存合成音效 + iOS 原生震动反馈）。

## 核心玩法
- **单指左右拖动**：控制飞船丝滑横向移动，躲避静止激光块与横向巡逻块。
- **擦弹充能（GRAZE）**：极近距离贴边掠过障碍触发金色火花，快速充能并叠加连击倍率（最高 `x12`）。
- **无敌冲刺（HYPER DASH）**：能量满 `100%` 时**点按屏幕**或**向上轻滑**，发动无敌冲刺并撞碎路径上的所有障碍。
- **能量水晶与护盾**：收集水晶加速充能；拾取绿色护盾球可抵挡一次致命碰撞。

---

## Mac + Godot 4.8 + Xcode 装到自己 iPhone（无需付费开发者账号）

### 第 1 步：拉取代码并安装 Godot 4.8
1. 在 Mac 终端拉取仓库：
   ```bash
   git clone https://github.com/lumonezonalu/neon-ascent.git
   ```
2. 下载并打开 **Godot 4.8-stable（macOS 版）**，导入 `neon-ascent/project.godot`。
3. 首次导出前，在 Godot 顶部菜单点击 **Editor → Manage Export Templates… → Download and Install** 安装 `4.8.stable` 导出模板。

### 第 2 步：导出 iOS Xcode 工程
1. 在 Godot 顶部菜单点击 **Project → Export…**。
2. 左侧选中已配好的 **iOS** 预设，点击下方 **Export Project…**，保存到 `export/ios/NeonAscent.xcodeproj`（默认路径已填好）。

### 第 3 步：用 Xcode 装到 iPhone
1. 双击打开 `export/ios/NeonAscent.xcodeproj`。
2. 左侧点击项目根节点 `NeonAscent` → 选择 **Signing & Capabilities** 标签页。
3. 勾选 **Automatically manage signing**：
   - **Team**：选择你登录的免费个人 Apple ID（Personal Team）。
   - **Bundle Identifier**：若提示重复，改为任意唯一值（例如 `com.yourname.neonascent`）。
4. 用数据线连上 iPhone（手机需开启 `设置 → 隐私与安全性 → 开发者模式`），在 Xcode 顶部选择你的 iPhone，点击 **Run (▶)**。
5. 首次安装若提示“未受信任的开发者”，在手机 `设置 → 通用 → VPN 与设备管理` 中信任你的 Apple ID 证书即可畅玩。

## 桌面 / 模拟器控制
- 鼠标左键拖动 / 方向键 `←` `→` / `A` `D`：移动
- 鼠标单击 / 上滑 / `Space` / `↑` / `W`：能量满时发动冲刺
