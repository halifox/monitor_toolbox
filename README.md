<p align="center">
  <img src="assets/app_icon.png" 应用图标" width="128" />
</p>

# monitor_toolbox

一款基于 DDC/CI 协议的显示器硬件控制工具，支持通过软件直接调节亮度、色彩、几何参数等显示器设置，支持 Windows 平台。

## 使用显示器工作区

宽度达到 840 逻辑像素时，左侧列出物理显示器，右侧显示当前设备。更窄时先选设备，使用返回按钮或 `Alt+←` 回到列表。应用编号只在本次枚举中有效。点击“识别”可以在对应的 Windows 逻辑屏幕上短暂显示标识。如果多个物理句柄共用一个逻辑屏幕，浮层无法区分它们。

每台显示器有一个独立页面。常用调节、输入与声音、画质、色彩、几何、OSD、电源及保存与恢复按设备能力分组。展开设备信息、协议数据和诊断，可以查看 EDID、时序、VCP 代码与本次会话记录。设备菜单提供屏幕测试、配置文件和诊断报告。

在“设置”中选择控制策略。设置会保存到 %APPDATA%/MonitorToolbox/settings.json。

| 模式 | 控件和写入规则 |
| --- | --- |
| 标准（默认） | 根据设备回报筛选控件和选项。读取能力失败时尝试基础功能。 |
| B · 探测模式 | 可逐项、按组或批量探测。未声明的功能读取成功后才能调节，遵循设备回报的枚举范围。 |
| C · 强制模式 | 允许尝试写入未声明的标量功能和选项，读取失败时可手动指定值。 |

- Ctrl+5 打开诊断，Ctrl+, 打开设置，F5 刷新当前设备。
- 滑块松开后提交。使用方向键连续调节时，软件等待 300 毫秒后发送最后一个值。可在提交前按 `Esc` 取消，或直接在数值框输入并按 `Enter`。
- 输入切换、电源、恢复出厂和高级写入需要核对目标。“命令已发送”表示系统接口已接受请求。输入和电源切换可能中断连接，请在重新连接后刷新确认。恢复出厂没有自动备份。
- 控件和高级诊断均遵循 MCCS 访问权限。只读、表格型和权限未知的功能无法通过标量接口写入。
- 重新扫描会清空诊断草稿与会话记录，并取消尚未开始的旧会话写入。已经发送到硬件的操作无法撤销。

## 旧版界面预览

<div align="center">
  <img src="./screenshots/1.webp" width="80%" />
</div>

<details>
<summary>查看更多界面截图</summary>

<div align="center">
  <img src="./screenshots/2.webp" width="80%" />
  <br><br>
  <img src="./screenshots/3.webp" width="80%" />
  <br><br>
  <img src="./screenshots/4.webp" width="80%" />
  <br><br>
  <img src="./screenshots/5.webp" width="80%" />
  <br><br>
  <img src="./screenshots/6.webp" width="80%" />
  <br><br>
  <img src="./screenshots/7.webp" width="80%" />
  <br><br>
  <img src="./screenshots/8.webp" width="80%" />
  <br><br>
  <img src="./screenshots/9.webp" width="80%" />
</div>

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

Windows 构建需要 Visual Studio 的 C++ 桌面开发工具和创建符号链接的权限。Material 3 Expressive 引入了 `dynamic_color` 插件，Flutter 会在构建目录中为它创建链接。分发便携版时请保留整个 Release 目录，包括插件 DLL 和 data 文件夹。

```powershell
# 克隆仓库
git clone https://github.com/halifox/monitor.git monitor_toolbox
cd monitor_toolbox

# 安装依赖
flutter pub get

# 运行应用
flutter run -d windows

# 构建发布版本
flutter build windows --release

# 构建便携版
Compress-Archive -Path build\windows\x64\runner\Release\* -DestinationPath monitor_toolbox_Portable_v1.0.0.zip

# 构建安装程序
# 下载并安装 [Inno Setup](https://jrsoftware.org/isdl.php)
# 生成的安装程序位于 `installer_output\monitor_toolbox_Setup_v1.0.0.exe`
ISCC.exe ./installer.iss
```

## 技术栈

- **UI 框架** - Flutter 3.50.1+ / Material UI 1.14+ / Material 3 Expressive 1.2.4+
- **状态管理** - Riverpod 3.5+ / Hooks Riverpod / Flutter Hooks
- **原生交互** - Dart FFI 与 Windows MethodChannel（屏幕识别与当前显示模式）
- **DDC/CI 通信** - Windows Dxva2.dll API
- **字体** - 使用 Material 3 Expressive 排版，明暗主题跟随系统

## 平台支持

项目仅支持 Windows。应用通过 Dxva2、Win32、SetupAPI、EDID 和 MethodChannel 识别显示器、执行 DDC/CI 控制并读取显示模式。

## 许可证

本项目遵循 [GPL-3.0 License](LICENSE)。
