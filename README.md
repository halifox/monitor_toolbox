<p align="center">
  <img src="assets/app_icon.png" alt="Monitor Toolbox 应用图标" width="128" />
</p>

# monitor_toolbox

一款基于 DDC/CI 协议的显示器硬件控制工具，支持通过软件直接调节亮度、色彩、几何参数等显示器设置，支持 Windows 平台。

## 使用显示器工作区

宽度达到 840 逻辑像素时，左侧列出物理显示器，右侧显示当前设备。更窄时先选设备，使用返回按钮或 `Alt+←` 回到列表。应用编号只在本次枚举中有效。点击“识别”可以在对应的 Windows 逻辑屏幕上短暂显示标识。如果多个物理句柄共用一个逻辑屏幕，浮层无法区分它们。

每台显示器有一个独立页面。常用调节、输入与声音、画质、色彩、几何、OSD、电源及保存与恢复按设备能力分组。展开设备信息、协议数据和诊断，可以查看 EDID、时序、VCP 代码与本次会话记录。

- **配置和多屏场景**。从设备菜单打开“配置文件”，输入名称并保存已读取的亮度、对比度和音量。点击配置查看应用预览。创建多屏场景时，可以为每台能唯一识别的显示器选择一个已保存的配置，并设置每日时间或重连触发。应用运行期间才会执行自动触发。
- **托盘和全局热键**。关闭主窗口后可从托盘重新打开、调节亮度或退出。按 Ctrl+Alt+↑ 或 Ctrl+Alt+↓ 可调节所有可控外接屏。先在配置页收藏一个配置或场景，再按 Ctrl+Alt+M 应用。
- **屏幕测试**。从所选设备打开测试后，可进入该屏的原生全屏，用方向键切换图案并按 Esc 退出。测试包含近黑、近白、文字清晰度和运动拖影。运动图案显示应用帧间隔。
- **Windows 显示模式**。设备菜单提供分辨率、刷新率、旋转方向、主屏、位置、复制与扩展，以及 HDR 状态。改动可预览 15 秒，确认后保存，超时会尝试恢复。
- **连接诊断**。设备菜单的诊断报告分别检查 Windows 显示枚举、物理句柄、EDID、DDC/CI 能力和亮度。调整连接后可重新检测并查看前后有变化的项目，也可复制 JSON 报告。

在“设置”中选择控制策略。设置会保存到 %APPDATA%/MonitorToolbox/settings.json。

| 模式 | 控件和写入规则 |
| --- | --- |
| 标准（默认） | 根据设备回报筛选控件和选项。读取能力失败时尝试基础功能。 |
| 探测模式 | 可逐项、按组或批量探测。未声明的功能读取成功后才能调节，遵循设备回报的枚举范围。 |
| 强制模式 | 允许尝试写入未声明的标量功能和选项，读取失败时可手动指定值。 |

- Ctrl+5 打开诊断，Ctrl+, 打开设置，F5 刷新当前设备。
- 滑块松开后提交。使用方向键连续调节时，软件等待 300 毫秒后发送最后一个值。可在提交前按 `Esc` 取消，或直接在数值框输入并按 `Enter`。
- 输入切换、电源、恢复出厂和高级写入需要核对目标。“命令已发送”表示系统接口已接受请求。输入和电源切换可能中断连接，请在重新连接后刷新确认。恢复出厂没有自动备份。
- 控件和高级诊断均遵循 MCCS 访问权限。只读、表格型和权限未知的功能无法通过标量接口写入。
- 重新扫描会清空诊断草稿与会话记录，并取消尚未开始的旧会话写入。已经发送到硬件的操作无法撤销。

## 命令行自动化

在 Windows 发布目录中，用 PowerShell 等待 CLI 进程并捕获 JSON。例如：

```powershell
$command = Start-Process ./monitor_toolbox.exe -ArgumentList '--cli list' -Wait -PassThru -RedirectStandardOutput displays.json -RedirectStandardError monitor-toolbox.log
Get-Content -Raw displays.json | ConvertFrom-Json
$command.ExitCode
```

命令包括 `list`、`get-brightness <display>`、`set-brightness <display> <percent>` 和 `apply-profile <profile> [display]`。优先使用列表返回的设备 ID，也可使用唯一的显示器名称。亮度百分比范围为 0–100。未绑定显示器的单屏配置需要显式指定目标，多屏场景使用保存时的目标。命令退出码为 0 表示操作已提交或确认，1 表示失败。写入结果包含具体状态，可区分已提交和已回读确认。


## Windows 实机验证范围

当前实机验证使用一台活动外接屏。已验证 CLI 枚举、亮度读写与回读、单屏配置和场景应用、跨进程 DDC/CI 锁等待，以及 Windows 托盘关闭、打开和退出。向应用发送热键回调后也确认了亮度变化，测试结束时恢复原值。

测试环境只有一台活动显示器，以下三项记录为硬件验证限制：

- 双屏布局切换后的确认保存与超时回退，包括主屏、位置、复制与扩展。
- 不同 DPI 缩放下，指定屏幕的全屏窗口位置与退出恢复。
- 双屏场景中拔插一台显示器后，只向重新接入的目标屏写入。

自动化测试覆盖全屏和模式预览的界面请求，以及模拟设备的重连选屏逻辑。

## 界面预览

![浅色主题下的显示器工作区，调节项、设备信息与诊断沿双列连续排列](screenshots/workspace.png)

截图使用测试设备数据。实际显示的功能和数值取决于显示器的能力和读取结果。

<details>
<summary>查看开发者模式和设置</summary>

### 开发者模式

![深色主题下的探测进度、VCP 代码和单项探测按钮](screenshots/developer.png)

### 设置

![显示器控制策略、主题色与语言设置](screenshots/settings.png)

</details>

## 快速开始

### 系统要求

- Windows 10/11
- 支持 DDC/CI 协议的显示器
- Flutter SDK 3.50.1 或更高版本（Dart 3.14.0 或更高版本）

### 启用 DDC/CI

在使用本工具前，请确保显示器的 DDC/CI 功能已启用：

1. 进入显示器的 OSD 菜单
2. 找到 "DDC/CI" 或 "外部控制" 选项
3. 将其设置为 "开启" 或 "启用"

### 从源码构建

Windows 构建需要 Visual Studio 的 C++ 桌面开发工具。分发便携版时请保留整个 Release 目录，包括 DLL 和 data 文件夹。

```powershell
# 克隆仓库
git clone https://github.com/halifox/monitor_toolbox.git
cd monitor_toolbox

# 安装依赖
flutter pub get

# 运行应用
flutter run -d windows

# 构建发布版本
flutter build windows --release

# 构建便携版
$version = ((Select-String -Path pubspec.yaml -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value -split '\+')[0]
Compress-Archive -Path build\windows\x64\runner\Release\* -DestinationPath "monitor_toolbox-windows-x64-portable-unsigned-$version.zip"

# 构建安装程序
# 下载并安装 [Inno Setup](https://jrsoftware.org/isdl.php)
ISCC.exe "/DMyAppVersion=$version" ./installer.iss
```

### GitHub Release

发布版本使用 CalVer `YYYY.M.PATCH`。月份不补零，每月首版的 `PATCH` 为 `0`，同月每发一版递增一次，例如 `2026.12.0`、`2026.12.1`、`2027.1.0`。

- 推送或合并到 `master` 后，工作流按 UTC 月份自动分配下一个版本号。测试、打包和附件校验通过后，工作流才创建标签并发布 Release。同一提交已有 CalVer 标签时会复用该标签。
- 自动发布使用 `pubspec.yaml` 的 `+BUILD` 作为 Windows 构建序号的下限，并在历史自动构建序号的基础上递增。序号记录在标签注释中，跨月继续递增，重发同一标签时复用原序号。
- 也可以推送自建的 CalVer 标签，例如 `v2026.12.0`。自建标签的 Windows 构建序号取自该提交的 `pubspec.yaml`。
- 在 Actions 的 **Build Windows x64** 工作流中填写已有标签，可构建该标签的提交并重新上传附件。留空则使用所选 ref 的 `pubspec.yaml`，仅生成工作流产物。PR 也只构建。

标签 `v2026.12.0` 对应两个附件。

- `monitor_toolbox-windows-x64-portable-unsigned-2026.12.0.zip`
- `monitor_toolbox-windows-x64-setup-unsigned-2026.12.0.exe`

## 技术栈

- **UI 框架** - Flutter 3.50.1+ / fluent_ui 4.18.2+
- **状态管理** - Riverpod 3.5+ / Hooks Riverpod / Flutter Hooks
- **原生交互** - Dart FFI 与 Windows MethodChannel（屏幕识别与当前显示模式）
- **DDC/CI 通信** - Windows Dxva2.dll API
- **字体** - 使用 Fluent UI 排版和 Segoe UI，明暗主题可跟随系统

## 平台支持

项目仅支持 Windows。应用通过 Dxva2、Win32、SetupAPI、EDID 和 MethodChannel 识别显示器、执行 DDC/CI 控制并读取显示模式。

## 许可证

本项目遵循 [GPL-3.0 License](LICENSE)。
