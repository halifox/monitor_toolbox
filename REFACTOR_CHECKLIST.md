# monitor_toolbox 重构与扩展清单

本文件记录专业级显示器工具箱的实施目标、阶段步骤、验收条件和恢复信息。后续会话开始时先阅读本文件，再检查 `git status` 和最近一次验证结果。

## 总目标

- [ ] 将项目发展为面向 Windows 的专业显示器工具箱。
- [ ] 保持 Windows Dxva2、Win32、SetupAPI、EDID 和协议解析行为正确。
- [ ] macOS 继续提供完整可操作的 UI 预览，所有硬件能力使用模拟 backend。
- [ ] Windows DLL、Win32 API 和 MethodChannel 与 macOS 代码严格隔离。
- [ ] UI 完全重写，不继续使用旧页面、控制组件和布局组件。
- [ ] 配置档、屏幕测试、诊断报告、设置、Windows 显示管理、托盘快捷操作全部通过真实逻辑完成。
- [ ] 所有页面具备加载、不可用、失败、断开、模拟模式、写入回读和危险操作反馈。

## 阶段一：分析基线

- [x] 阅读 README、docs、Dart 入口、Provider、API、UI、Windows runner、macOS runner 和测试。
- [x] 输出当前功能清单、架构、平台依赖、缺陷、风险和改造计划。
- [x] 识别 Windows DLL 顶层加载导致的 macOS 隔离风险。
- [x] 记录当前仓库未提交改动，不覆盖用户已有工作。
- [x] 尝试执行 `flutter analyze` 和 `flutter test`。
- [x] 记录 Flutter 工具链因无法写入 `/opt/homebrew/share/flutter/bin/cache` 而未进入项目验证阶段。

## 阶段二：平台抽象和数据层

- [x] 定义平台无关的显示器领域模型和初始 `DisplayBackend` 契约。
- [x] 建立配置档、诊断报告和屏幕测试的领域模型。
- [x] 建立平台无关的配置档存储契约和内存实现，支持 JSON 导入导出。
- [x] 建立配置档 Riverpod controller，支持保存、更新和删除。
- [x] 使用 Dart SDK 完成 `lib` 和 `test` 全量静态分析，项目代码无分析错误。
- [x] 实现可操作的 macOS 模拟显示器 backend。
- [x] 实现 callback-based native backend adapter，隔离 UI 与 FFI/MethodChannel。
- [x] 实现 JSON、文本和 HTML 诊断报告导出。
- [x] 实现可操作的屏幕测试视图，支持测试图切换、全屏切换和键盘左右切换。
- [x] 建立 Windows 显示管理状态模型，覆盖分辨率、刷新率、方向、主屏、缩放和 HDR。
- [x] 建立应用设置模型和 Riverpod controller，覆盖主题、语言、刷新、回读、确认、隐私和模拟模式。
- [x] 全量 Dart 分析恢复为 `No issues found`。
- [x] 将 macOS 模拟 backend 接入统一 `displayBackendProvider`。
- [x] 建立新的应用壳层、设备侧栏、顶层导航、诊断入口、屏幕测试入口和设置入口。
- [x] 应用入口已切换到新的 `ToolboxShell`。
- [x] 新调节页接入 backend，支持亮度和对比度读取、滑块写入、回读值和操作反馈。
- [x] 新壳层接入配置档页面，支持新建、列表查看和删除配置档。
- [x] 配置档 controller 支持复制和重命名，设备模型支持别名。
- [x] 建立跨平台设备注册表，支持别名保留、断开、重连中状态和设备变更事件流。
- [x] 实现统一 backend 诊断执行器，检查连接、能力、EDID、时序和 VCP，并生成分级报告。
- [x] 新诊断页面接入真实诊断执行器和报告导出。
- [x] 新壳层加入 `Ctrl+1` 到 `Ctrl+6` 全局页面快捷键和初始焦点。
- [x] 将现有 Windows Dxva2、EDID、显示模式和 MethodChannel 逻辑封装为统一 Windows backend 实现。
- [x] 更新 README 平台支持说明，明确 Windows 正式 backend 和 macOS 模拟 backend 的边界。
- [x] 重新执行 `dart analyze lib test`，结果为 `No issues found`。
- [x] 使用 Dart SDK 对新增和迁移文件执行 `dart format`。
- [ ] 定义 `DisplayBackend` 接口和统一错误、能力、状态、操作结果模型。
- [ ] 将 Windows FFI 绑定限制在 Windows backend 文件中。当前已确认 Dart 顶层变量本身是惰性初始化，但仍需完成文件级 backend 隔离。
- [ ] 将 Windows MethodChannel 限制在 Windows backend 文件中。
- [ ] 建立完整 macOS 模拟 backend，不加载任何 Windows DLL。
- [ ] 为模拟 backend 增加设备断开、重连、能力失败、读取失败、写入失败和回读不一致场景。
- [ ] 保留并迁移现有 Dxva2、EDID、MCCS、VCP、DDC/CI 和请求队列逻辑。
- [ ] 增加设备生命周期、热插拔、休眠唤醒恢复和过期会话保护。
- [ ] 建立跨平台 backend contract tests。
- [ ] 完成阶段二格式化、静态分析、单元测试和可用平台构建。

## 阶段三：全新 M3E UI

- [ ] 建立新的主题、色彩、排版、间距、形状和状态设计令牌。
- [ ] 建立新的应用壳层和全局工具栏。
- [ ] 建立新的设备侧栏，支持搜索、筛选、排序、多选和连接状态。
- [ ] 建立新的响应式导航，覆盖宽屏、普通窗口、窄窗口和 macOS 窗口。
- [ ] 重写概览页面。
- [ ] 重写调节页面。
- [ ] 重写设备信息页面。
- [ ] 重写诊断页面。
- [ ] 为所有设置项显示当前值、范围、可写性、失败原因和操作反馈。
- [ ] 建立统一加载、空状态、不可用、断开、模拟模式和错误状态组件。
- [ ] 建立危险操作确认和写入回读反馈流程。
- [ ] 加入键盘导航、焦点管理、快捷键和辅助功能语义。
- [ ] 删除旧 UI 组件的所有使用路径。
- [ ] 完成阶段三格式化、静态分析、单元测试、widget tests 和可用平台构建。

## 阶段四：专业功能扩展

### 设备管理

- [ ] 稳定设备身份、EDID、设备实例和逻辑/物理显示器关联。
- [ ] 显示器别名和重命名。
- [ ] 同型号设备区分和身份冲突确认。
- [ ] 批量选择、批量刷新和批量安全操作。

### 配置档和场景

- [ ] 配置档新建、编辑、删除、复制和重命名。
- [ ] JSON 导入导出和版本兼容。
- [ ] 单屏和多屏配置档。
- [ ] 工作、游戏、阅读、夜间、设计和自定义模式。
- [ ] 应用前差异预览、逐项结果、失败重试、自动保存和历史恢复。

### 屏幕测试

- [ ] 黑、白、红、绿、蓝和灰阶测试。
- [ ] 渐变、棋盘格、像素对齐、几何校正和边框裁切。
- [ ] 响应速度、坏点和均匀性辅助界面。
- [ ] 全屏测试模式、快捷切换、说明和退出提示。

### 诊断和报告

- [ ] 连接、DDC/CI、能力字符串、VCP、EDID、时序、输入源、电源和 DPVL 诊断。
- [ ] 数据包错误统计、最近操作、错误详情和分级结果。
- [ ] 一键生成 JSON、文本和 HTML 报告。
- [ ] 支持隐藏序列号和敏感信息。

### Windows 显示管理

- [ ] 分辨率、刷新率、方向、主显示器、排列、缩放、HDR 和色彩配置状态。
- [ ] 系统显示设置入口。
- [ ] 变更确认、倒计时、失败自动恢复和变更后验证。

### 托盘和设置

- [ ] Windows 系统托盘和快速配置档切换。
- [ ] 快速亮度、对比度、输入源和夜间模式操作。
- [ ] 快捷键、开机启动、最小化到托盘和操作通知。
- [ ] 语言、主题、默认设备、默认配置档、刷新间隔、回读策略、确认策略、日志级别、报告隐私、模拟模式、数据目录和恢复默认设置。

## 阶段五：最终验证

- [ ] 运行 `dart format`。
- [ ] 运行 `flutter analyze`。
- [ ] 运行 `flutter test`。
- [ ] 运行 `flutter build macos`。
- [ ] 运行 `flutter build windows`，或在无 Windows 环境时完成 Windows 代码路径静态检查并记录限制。
- [ ] 检查所有页面可访问。
- [ ] 检查所有按钮均连接真实逻辑。
- [ ] 检查所有错误状态、空状态和危险操作。
- [ ] 检查键盘操作、焦点顺序和辅助功能。
- [ ] 检查 Windows 原有通信功能无回归。
- [ ] 更新 README 和 docs，记录平台限制、构建方式和功能清单。
- [ ] 生成最终交付报告，列出已实现、未实现、验证命令、结果、限制和后续建议。

## 会话恢复步骤

1. 阅读本文件并定位第一个未完成的项目。
2. 执行 `git status --short`，保护已有未提交改动。
3. 查看最近一次 `git diff` 和阶段验证结果。
4. 继续完成当前阶段，不跳过未完成的验收条件。
5. 每次阶段性修改后更新本文件，并记录命令和结果。

## 当前工作点

- 当前阶段：阶段二，平台抽象和数据层。
- 下一步：将现有 Windows Provider 逻辑迁移到 Windows backend，并让 macOS 模拟 backend 实现同一契约。
- 最近验证：`flutter analyze` 和 `flutter test` 尚未进入项目执行阶段，Flutter 工具链无法写入系统缓存目录。
- 阶段五验证：`flutter analyze`、`flutter test`、`flutter build macos --debug` 均在 Flutter 工具链更新阶段失败，错误为无法写入 `/opt/homebrew/share/flutter/bin/cache/engine.*`。Dart 静态分析和格式化已通过。
- 交付审计：`git diff --check` 无输出，Dart 全量分析仍为 `No issues found`。
- 已生成最终交付报告：`FINAL_REPORT.md`。
- 额外验证尝试：建立 `/private/tmp/flutter-local` 可写 Flutter 脚本镜像并复用 SDK 缓存，Flutter tool 在 `pub upgrade` 阶段重试后仍无法启动，已终止，不影响项目文件。
