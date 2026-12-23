# Just Race Android / 红米 K70 适配

## 安装
将 `JustRace-v1.1.6-Android-arm64.apk` 复制到 Android 手机，点击安装。首次安装本地 APK 时，系统可能要求允许当前文件管理器安装未知来源应用。应用为独立签名的 ARM64 安装包，无需单独安装 Godot、Java 或额外游戏数据包。

## 操作
- 横屏握持，左右倾斜手机转向。陀螺仪负责快速响应，重力传感器负责角度修正。首次发车时自动校准，驾驶中可轻触“校准”重新设定中位。
- 油门、刹车及手动升降挡按钮集中在屏幕上部两侧；长按油门或刹车，支持多指同时触控。
- 手动挡模式下，触屏“升挡”“降挡”按钮分别对应顺序加减挡。
- 暂停、回正以及菜单和成绩均支持触控；回正会将车辆放回赛道并把本圈标记为无效。草地上也可以加速驶回赛道。
- 主菜单设置或比赛暂停中点击“按键布局”，拖动各按钮并保存。恢复默认可恢复原始上半屏布局。
- 60 FPS 为目标，驾驶物理采用 120 Hz 固定步长。

## 图形
低 768×432、中 1280×720、高（默认）1600×900、极高 1920×1080。持续帧耗时超标时自动降低渲染分辨率。高档位增加沥青颗粒、橡胶磨痕、金属门架和空看台的结构细节。超宽屏利用侧边区域容纳驾驶按钮，保持驾驶舱比例。

Redmi K70 定位参考：[小米官方规格](https://www.mi.com/redmi-k70/specs)。本机已验证传感器融合算法的输入输出、触控逻辑、Windows 移动布局预览和 APK 签名，尚未连接 K70 真机，实际帧率待验证。

## 构建
使用 Godot 4.4.1、Android SDK 34、OpenJDK 17 和 Android release export template。Android 导出预设位于 `game/export_presets.cfg`。签名使用本地保存的 release keystore；签名文件和密码保留于 Git 忽略的本地工具目录。可通过 Godot 的 Android 导出环境变量提供签名参数。

```powershell
godot --headless --path game --export-release Android dist/JustRace-v1.1.6-Android-arm64.apk
```

参考：[Godot Android 导出文档](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_android.html)。移动端中文字体为 Noto Sans SC 的子集，许可见 [NotoSansSC-OFL.txt](NotoSansSC-OFL.txt)。

V1.1.6：成绩保留有效及无效的实际单圈用时；历史成绩提供单圈记录。左下角显示左右横向 G 值。桌面版在设置和暂停页面可自定义键位。

V1.1.6：新增车后方跟车视角，键盘默认 V 键切换，安卓点击“视角”按钮。视角可在键位或按键布局设置中调整。
