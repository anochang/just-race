# Just Race macOS 使用说明

## 安装
将 JustRace-v1.1.6-macOS-Universal.zip 传到 Mac，在 Finder 中解压后打开 Just Race.app。应用内置游戏引擎和资源，无需安装 Godot、Python 或 Java。

此通用版本包含 Apple Silicon（M 系列）与 Intel x86-64 原生程序。目标系统为 Apple Silicon macOS 11 或更新版本、Intel macOS 10.13 或更新版本，采用 Compatibility 渲染器。实际性能取决于电脑配置。

本构建采用 Godot 内置 ad-hoc 签名，尚未通过 Apple 公证。首次打开若系统提示无法验证开发者，可在“系统设置 → 隐私与安全性”中确认打开本应用。参考 [Godot macOS 运行说明](https://docs.godotengine.org/en/4.4/tutorials/export/running_on_macos.html)。

## 操作
- ↑ 油门，A 刹车，← / → 转向。
- Q 降挡，E 升挡（手动挡），Esc / P 暂停。
- Cmd+F 或 F11 全屏；F4 切换画质（部分键盘需同时按 fn）。
- 可使用兼容 macOS 的游戏手柄。

成绩保存于 ~/Library/Application Support/Godot/app_userdata/Just Race/results.cfg。

## 导出
Godot 4.4.1 官方 macOS 通用导出模板，macOS 预设使用内置 ad-hoc 签名并输出 ZIP。Windows 下使用项目副本进行导出，将副本的 application/config/name 设置为 Just Race，保留原项目名称以兼容现有桌面历史成绩。参考 [Godot macOS 导出文档](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_macos.html)。

本版本已在 Windows 构建环境中检查 ZIP 完整性、Universal 2 Mach-O 架构、可执行权限和签名，并测试导出的游戏资源。没有在实际 Mac 上测试帧率。

V1.1.6：成绩保留有效及无效的实际单圈用时；历史成绩提供单圈记录。左下角显示左右横向 G 值。桌面版在设置和暂停页面可自定义键位。

V1.1.6：新增车后方跟车视角，键盘默认 V 键切换，安卓点击“视角”按钮。视角可在键位或按键布局设置中调整。
