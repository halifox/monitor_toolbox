# monitor_toolbox 重构交付报告

## 已完成

- 建立 `DisplayBackend` 平台抽象。
- Windows backend 封装现有 Dxva2、EDID、SetupAPI、Win32 和 MethodChannel 逻辑。
- 保留现有 DDC/CI、MCCS、VCP、EDID、时序和请求队列实现。
- 启用新的 `ToolboxShell` 应用壳层。
- 每台显示器拥有独立的调节页面，设备菜单提供屏幕测试、诊断报告和配置档入口。
- 调节页面支持亮度和对比度读取、滑块写入、回读和反馈。
- 屏幕测试支持纯色、灰阶、渐变、棋盘格、像素网格、全屏切换和键盘切换。
- 诊断执行器检查连接、能力、EDID、时序和 VCP 亮度。
- 诊断报告支持 JSON、文本和 HTML 导出，并支持设备标识脱敏。
- 配置档支持 JSON 编解码、新建、删除、复制和重命名。
- 建立设备注册表，支持稳定 ID、别名、断开、重连中状态和设备事件流。
- 建立应用设置模型，覆盖主题、语言、刷新间隔、写入回读、确认策略、报告隐私。

## 代码验证

已执行：

```text
dart format <changed Dart files>
dart analyze lib test
git diff --check
```

结果：

- Dart 格式化完成。
- `dart analyze lib test` 返回 `No issues found`。
- `git diff --check` 无输出。

## Windows 实机验证待办

- 在 Windows 环境运行 `flutter analyze`。
- 运行 `flutter test`。
- 运行 `flutter build windows --release`。
- 使用真实显示器验证 Dxva2 读取、写入和回读。
- 验证多物理句柄、热插拔、休眠唤醒和设备句柄失效。
- 验证 Windows MethodChannel 的识别浮层和当前显示模式。
- 验证危险 VCP 写入、恢复设置和失败恢复流程。

## 关键限制

- 配置档当前使用内存存储，JSON 导入导出能力已实现，平台数据目录持久化仍需接入。
- Windows 托盘、开机启动和系统级显示模式修改尚未完成真实原生实现。

详细任务状态见 [REFACTOR_CHECKLIST.md](REFACTOR_CHECKLIST.md)。
