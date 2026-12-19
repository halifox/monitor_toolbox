# Windows DDC/CI 传输与参考实现

## 已核查的源码

| 项目 | 核查版本 | Windows 实现 |
| --- | --- | --- |
| winddcutil | [6127c3e](https://github.com/scottaxcell/winddcutil/tree/6127c3e09c8872b1604d988d82c0a5fb375ad892) | CLI 按枚举序号选屏，将能力查询、读值和写值交给 [固定版本的 monitorcontrol](https://github.com/scottaxcell/monitorcontrol/blob/0befac81d29331fb4d062e45af23d4804e54bb55/monitorcontrol/vcp/vcp_windows.py#L40-L152)。该依赖通过 ctypes 调用 Dxva2。 |
| DDC Monitor Controller | [b4ea59e](https://github.com/DreamNya/DDC-Monitor-Controller/tree/b4ea59e4888f678c9e4e38b1bda677311977b924) | Node 原生扩展使用 [Dxva2 标量读取、写入和能力查询](https://github.com/DreamNya/DDC-Monitor-Controller/blob/b4ea59e4888f678c9e4e38b1bda677311977b924/native/MonitorNative/addon.cpp#L272-L377)。高级操作提供读、写和按最大值计算的相对调节。 |
| monitor_toolbox | 当前分支 | Dart FFI 调用同一组 Dxva2 API，按物理显示器串行调度。普通控件按 MCCS 版本和访问权限限制操作，可回读的参数写入后刷新。 |

三者查询能力都使用 `GetCapabilitiesStringLength` 和 `CapabilitiesRequestAndCapabilitiesReply`。标量读写使用 `GetVCPFeatureAndVCPFeatureReply` 和 `SetVCPFeature`。DDC Monitor Controller 的高级 VCP 输入框接收代码和值，传输层仍使用标量 API。这组公共 API 提供标量传输，三份实现都未接入能在 Windows 实机交换原始 DDC/CI 字节的厂商通道。 [Microsoft 显示器控制 API 清单](https://learn.microsoft.com/en-us/windows/desktop/Monitor/monitor-configuration-functions)

## 适用的做法

- **Win32 返回值。** Dxva2 以 BOOL 指示成功或失败。winddcutil 的固定依赖在这些调用后没有检查 BOOL，因而可能把失败读成预置零值，或在写入失败时以成功退出。DDC Monitor Controller 和本项目都检查返回值。 [Python 读取与写入](https://github.com/scottaxcell/monitorcontrol/blob/0befac81d29331fb4d062e45af23d4804e54bb55/monitorcontrol/vcp/vcp_windows.py#L80-L152) · [微软 SetVCPFeature 返回值](https://learn.microsoft.com/en-us/windows/win32/api/lowlevelmonitorconfigurationapi/nf-lowlevelmonitorconfigurationapi-setvcpfeature)
- **普通控件与诊断。** 本项目的权限检查适合亮度、复位等面向用户的控件。DDC Monitor Controller 允许操作者明确指定一个标量代码，适合排查能力字符串漏报或厂商私有码。将来可为诊断面板提供独立的显式标量探测入口，同时保留普通控件的权限判断。 [高级 VCP 操作](https://github.com/DreamNya/DDC-Monitor-Controller/blob/b4ea59e4888f678c9e4e38b1bda677311977b924/src/main/services/monitor-controller.ts#L112-L159)
- **设备身份。** DDC Monitor Controller 把 GDI 设备接口与 WMI 实例名称关联，读取产品码和序列号。在一个逻辑屏对应多个物理句柄时，它不按数组位置猜测身份。本项目通过 SetupAPI 解析接口对应的设备实例，读取该实例的 EDID 硬件键，也在映射不唯一时保留未知状态。winddcutil 的固定依赖直接拒绝一对多的逻辑屏。 [WMI 实例匹配](https://github.com/DreamNya/DDC-Monitor-Controller/blob/b4ea59e4888f678c9e4e38b1bda677311977b924/native/MonitorNative/monitor-identity.cpp#L100-L174) · [Windows 监视器设备接口](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-enumdisplaydevicesw)

## 表格型 VCP 与原始报文的 Windows 路径

保留 Dxva2 处理普通控制和 `GetTimingReport`。表格型读写需要能交换字节的传输层。以 GPU 厂商的公开用户态 API 作为候选，按实例关联到已连接的显示输出。SDK 函数存在只代表可尝试，实际是否能发送和收到回复取决于驱动、GPU、连接方式和显示器。同一物理连接上的 Dxva2 和原始请求也需要走同一条队列。 [Microsoft SetVCPFeature 的类型限制](https://learn.microsoft.com/en-us/windows/win32/api/lowlevelmonitorconfigurationapi/nf-lowlevelmonitorconfigurationapi-setvcpfeature)

| 候选 | Windows 实机需要验证的部分 |
| --- | --- |
| NVIDIA [NVAPI I²C](https://docs.nvidia.com/nvapi/group__i2capi.html) | 选中目标输出的 DDC 端口，用 `NvAPI_I2CWrite` 和 `NvAPI_I2CRead` 做分离的请求与回复。核对 SDK 地址格式、无寄存器前缀模式及最大读取长度。 |
| AMD [ADL2 DDC Block Access](https://gpuopen-librariesandsdks.github.io/adl/group__I2CDDCEDIDAPI.html) | `ADL2_Display_DDCBlockAccess_Get` 提供发送和接收缓冲区。核对驱动对帧首部、返回长度和请求后等待的处理。 |
| Intel [IGCL](https://intel.github.io/drivers.gpu.control-library/Control/api.html#ctli2caccess) | `ctlI2CAccess` 接收输出句柄及 I²C 参数。逐条验证 HDMI、DP 和驱动版本，Intel 对部分 I²C override flags 明确限定 HDMI。 |

首轮实机验证只做读取：

1. 绑定一个已确认身份的物理屏。在同一块屏上用 Dxva2 读取 `0x10`，再用供应商通道向 DDC/CI I²C 地址 `0x37` 发送 Get VCP 请求。保存发送和接收字节、调用状态和耗时，验证回复的代码、长度、校验与当前亮度。
2. 选一台声明支持可读表格码的屏。通过 Table Read 请求和回复（`0xE2` / `0xE4`）验证偏移递增、单片最多 32 字节及末尾空片，分别记录空消息、校验错误和不支持。完整表格事务保持独占，避免另一条请求打断逐片读取。VESA 1.1 的表格读取图给出的长度字节与图中列出的四个载荷字节不一致。用规范的一般帧长度规则和 ddcutil 的四字节实现作为实机测试起点。 [VESA DDC/CI 1.1 第 4.8 节](https://glenwing.github.io/docs/VESA-DDCCI-1.1.pdf#page=24) · [ddcutil 表格请求实现](https://github.com/rockowitz/ddcutil/blob/master/src/base/ddc_packets.c#L334-L367)
3. 通过读取后再验证表格写入。使用厂商说明明确允许改写、可备份并恢复的测试表。用两台显示器重复目标匹配，记录 Windows 版本、GPU、驱动、连接方式和显示器固件。

本次核查已在本地对照固定版本源码并验证应用的支持控制码和时序界面。厂商通道仍处于方案验证阶段，当前 macOS 环境没有 Windows 目标 GPU 及驱动，尚无实机报文结果。

## 当前实现

项目已加入 DDC/CI 原始帧编解码和 E2/E4 表格读取。传输接口接收 7 位 I²C 地址和不含地址字节的报文，并负责在发送后按要求等待再读取。编码器使用包含四字节载荷的 E2 请求，读表会校验片段偏移，并区分空消息重试和表示结束的零数据 E4 片段。模拟测试已覆盖分片、异常帧及同屏队列独占。

厂商适配器可按物理显示器句柄提供 `ddcCiTransportProvider`，由 `tableVcpProvider` 在现有同屏队列中读取整张表。默认没有原始通道，现有 Dxva2 标量操作照常使用原有路径。
