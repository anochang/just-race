# Just Race

**专注真实驾驶手感的轻量级赛车计时游戏。**

Just Race is an independent lightweight racing time-trial game focused on responsive driving physics and performance on integrated graphics.

## 下载与运行 / Download

[Windows x64 下载 / Windows release](https://github.com/anochang/just-race/releases/latest)

完整解压 Windows 压缩包，双击 `JustRace.exe`。保持 `JustRace.pck` 与程序在同一目录。无需安装 Godot 或 Python，显卡需支持 OpenGL 3.3。

Extract the entire ZIP, then run `JustRace.exe`. Requires Windows x64 and OpenGL 3.3-compatible graphics.

![Just Race cockpit](docs/cockpit.png)

## 游戏特点 / Features

- 5 款车型，独立驾驶特性 / Five cars with individual handling.
- 6 条真实赛道布局（场景和参数近似模拟） / Six real-world circuit layouts with approximate scenery.
- 3 种难度、自动或手动变速箱 / Three difficulty levels and automatic or manual shifting.
- 左舵驾驶舱、四档画质、旋转地图和圈速记录 / Cockpit view, four graphics presets, rotating map and lap timing.
- 120 Hz 驾驶物理，针对核显优化 / 120 Hz driving simulation, optimized for integrated GPUs.

| 操作 | 键位 |
| --- | --- |
| 油门 / Throttle | ↑ |
| 刹车 / Brake | A |
| 转向 / Steer | ← / → |
| 降挡 / Downshift | Q |
| 升挡 / Upshift | E |
| 暂停 / Pause | Esc / P |
| 画质 / Graphics | F4 |
| 全屏 / Fullscreen | F11 |

## 源码 / Source

使用 Godot 4.4.1（Compatibility 渲染器）。在编辑器中打开 `game/project.godot`，或使用 Godot 命令行运行：

```powershell
godot --path game
```

Windows 打包使用项目脚本 `tools/pack.gd` 和同版本 Godot Windows x86_64 release 模板。

```powershell
New-Item -ItemType Directory -Force dist
godot --headless --path game --script ../tools/pack.gd
Copy-Item <Godot-windows-release-x86_64.exe> dist/JustRace.exe
```

将 `docs` 中的署名和许可文本与程序一并分发。

## Credits

Third-party track data, engine audio, and Godot notices are provided in [docs](docs/). Vehicle and circuit names identify the simulated subjects; artwork, circuit signage and interior visuals are approximations. This is an independent project without manufacturer or circuit endorsement.
