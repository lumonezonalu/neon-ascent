# Neon Ascent（霓虹冲刺）

一款使用 **Godot 4.8** 开发的 iOS 竖屏单手闪避冲刺街机游戏，零外部美术/音频资产依赖（纯矢量绘制 + 内存合成音效 + iOS 原生震动反馈）。

## 核心玩法
- **单指左右拖动**：控制飞船丝滑横向移动，躲避静止激光块与横向巡逻块。
- **擦弹充能（GRAZE）**：极近距离贴边掠过障碍触发金色火花，快速充能并叠加连击倍率（最高 `x12`）。
- **无敌冲刺（HYPER DASH）**：能量满 `100%` 时**点按屏幕**或**向上轻滑**，发动无敌冲刺并撞碎路径上的所有障碍。
- **能量水晶与护盾**：收集水晶加速充能；拾取绿色护盾球可抵挡一次致命碰撞。

## 如何在自己的 iPhone 上运行（无需付费开发者账号）
1. 在 Mac 上打开 `export/ios/NeonAscent.xcodeproj`。
2. 在左侧点击项目根节点 `NeonAscent` → 选择 `Signing & Capabilities` 标签页。
3. 勾选 **Automatically manage signing**：
   - **Team**：选择你登录的个人 Apple ID（Personal Team）。
   - **Bundle Identifier**：若提示已被占用，改为任意唯一值（例如 `com.yourname.neonascent`）。
4. 用数据线连接 iPhone，在 Xcode 顶部设备栏选择你的 iPhone，点击 **Run (▶)**。
5. 首次安装若 iPhone 提示未受信任开发者：打开手机 `设置 → 通用 → VPN 与设备管理`，信任你的 Apple ID 证书后即可运行。

## 桌面 / 模拟器控制
- 鼠标左键拖动 / 方向键 `←` `→` / `A` `D`：移动
- 鼠标单击 / 上滑 / `Space` / `↑` / `W`：能量满时发动冲刺
