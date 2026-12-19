// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'monitor_toolbox';

  @override
  String get vcpCommandSent => '已发送显示器指令。';

  @override
  String get vcpWriteFailed => '无法应用显示器设置。';

  @override
  String get monitorControlsTab => '控制';

  @override
  String get monitorInformationTab => '设备信息';

  @override
  String get monitorDiagnosticsTab => '诊断';

  @override
  String get copyProtocolData => '复制';

  @override
  String get protocolDataCopied => '已复制';

  @override
  String get monitorListTitle => '显示器';

  @override
  String get noMonitorsFound => '未找到兼容的显示器。';

  @override
  String get unknownMonitor => '未知显示器';

  @override
  String get displayIdentification => '显示器识别';

  @override
  String get manufacturerName => '制造商名称';

  @override
  String get productCode => '产品代码';

  @override
  String get serialNumber => '序列号';

  @override
  String get manufactured => '制造日期';

  @override
  String get edidVersion => 'EDID 版本';

  @override
  String get inputType => '输入类型';

  @override
  String get preferredTiming => '首选时序';

  @override
  String get extensionBlocks => '扩展块';

  @override
  String get rawData => '原始数据';

  @override
  String get ddcciSupported => '支持';

  @override
  String get commandInterface => '命令接口';

  @override
  String get capabilitiesString => '功能字符串';

  @override
  String get controlCodesSupported => '支持的控制代码';

  @override
  String monitorTimingSummary(int horizontal, int vertical, String status) {
    return '水平 $horizontal Hz · 垂直 $vertical Hz · 状态 $status';
  }

  @override
  String get currentTiming => '当前时序';

  @override
  String get mccsCompliance => 'MCCS 兼容性';

  @override
  String get advancedVcp => '高级 VCP 诊断';

  @override
  String get advancedVcpDescription => '向当前显示器发送标量 VCP 请求，可显式探测能力列表未列出的代码。';

  @override
  String get advancedVcpCode => 'VCP 代码（十六进制）';

  @override
  String get advancedVcpValue => '写入值';

  @override
  String get advancedVcpRead => '读取';

  @override
  String get advancedVcpInvalidCode => '请输入 00 至 FF 的十六进制代码。';

  @override
  String get advancedVcpInvalidValue => '请输入 0 至 65535 的十进制值，或带 0x 前缀的十六进制值。';

  @override
  String advancedVcpRequestFailed(String details) {
    return 'VCP 请求失败。$details';
  }

  @override
  String advancedVcpReadResult(
    String code,
    String current,
    String maximum,
    int type,
  ) {
    return 'VCP $code · 当前值 $current · 报告的最大值 $maximum · 类型 $type';
  }

  @override
  String advancedVcpWriteResult(String code, String value) {
    return 'VCP $code · 已发送值 $value';
  }

  @override
  String get displayControl => '显示器控制';

  @override
  String get horizontalFrequency => '水平频率';

  @override
  String get verticalFrequency => '垂直频率';

  @override
  String get displayUsageTime => '显示器使用时间';

  @override
  String get displayControllerType => '显示控制器类型';

  @override
  String get displayFirmwareLevel => '显示固件版本';

  @override
  String get osdButtonControl => 'OSD/按钮控制';

  @override
  String get osdLanguage => 'OSD 语言';

  @override
  String get powerMode => '电源模式';

  @override
  String get vcpVersion => 'VCP 版本';

  @override
  String get presetOperations => '预设操作';

  @override
  String get restoreFactoryDefaults => '恢复出厂默认设置';

  @override
  String get restoreFactoryLuminanceContrast => '恢复出厂亮度/对比度默认值';

  @override
  String get restoreFactoryGeometry => '恢复出厂几何默认值';

  @override
  String get restoreFactoryColor => '恢复出厂颜色默认值';

  @override
  String get restoreFactoryTV => '恢复出厂电视默认值';

  @override
  String get settings => '设置';

  @override
  String get geometry => '几何';

  @override
  String get imageAdjustment => '图像调整';

  @override
  String get audioFunctions => '音频功能';

  @override
  String get dpvlFunctions => 'DPVL 功能';

  @override
  String get miscellaneousFunctions => '其他功能';

  @override
  String get restore => '恢复';

  @override
  String get hours => '小时';

  @override
  String get osdDisabled => 'OSD 已禁用';

  @override
  String get osdEnabled => 'OSD 已启用';

  @override
  String get cannotSupplyInfo => '显示器无法提供此信息';

  @override
  String get storeCurrentSettings => '保存当前设置';

  @override
  String get horizontalPosition => '水平位置（相位）';

  @override
  String get horizontalSize => '水平尺寸';

  @override
  String get horizontalPincushion => '水平枕形失真';

  @override
  String get horizontalPincushionBalance => '水平枕形失真平衡';

  @override
  String get horizontalConvergenceRB => '水平会聚 R/B';

  @override
  String get horizontalConvergenceMG => '水平会聚 M/G';

  @override
  String get horizontalLinearity => '水平线性度';

  @override
  String get horizontalLinearityBalance => '水平线性度平衡';

  @override
  String get verticalPosition => '垂直位置（相位）';

  @override
  String get verticalSize => '垂直尺寸';

  @override
  String get verticalPincushion => '垂直枕形失真';

  @override
  String get verticalPincushionBalance => '垂直枕形失真平衡';

  @override
  String get verticalConvergenceRB => '垂直会聚 R/B';

  @override
  String get verticalConvergenceMG => '垂直会聚 M/G';

  @override
  String get verticalLinearity => '垂直线性度';

  @override
  String get verticalLinearityBalance => '垂直线性度平衡';

  @override
  String get horizontalParallelogram => '水平平行四边形';

  @override
  String get verticalParallelogram => '垂直平行四边形';

  @override
  String get horizontalKeystone => '水平梯形失真';

  @override
  String get verticalKeystone => '垂直梯形失真';

  @override
  String get rotation => '旋转';

  @override
  String get topCornerFlare => '顶角扩散';

  @override
  String get topCornerHook => '顶角钩形';

  @override
  String get bottomCornerFlare => '底角扩散';

  @override
  String get bottomCornerHook => '底角钩形';

  @override
  String get adjustFocalPlane => '调整焦平面';

  @override
  String get adjustZoom => '调整缩放';

  @override
  String get trapezoid => '梯形';

  @override
  String get keystone => '梯形失真';

  @override
  String get horizontalMirror => '水平镜像（翻转）';

  @override
  String get verticalMirror => '垂直镜像（翻转）';

  @override
  String get displayScaling => '显示缩放';

  @override
  String get windowPositionTLX => '窗口位置（左上 X）';

  @override
  String get windowPositionTLY => '窗口位置（左上 Y）';

  @override
  String get windowPositionBRX => '窗口位置（右下 X）';

  @override
  String get windowPositionBRY => '窗口位置（右下 Y）';

  @override
  String get windowControlOnOff => '窗口控制开/关';

  @override
  String get windowControlValue => '窗口控制值';

  @override
  String get scanMode => '扫描模式（电视）';

  @override
  String get normalMode => '正常模式';

  @override
  String get mirroredHorizontally => '水平镜像模式';

  @override
  String get mirroredVertically => '垂直镜像模式';

  @override
  String get noScaling => '无缩放';

  @override
  String get maxImageNoDistortion => '最大图像，无纵横比失真';

  @override
  String get maxVerticalNoDistortion => '最大垂直图像，无纵横比失真';

  @override
  String get maxHorizontalNoDistortion => '最大水平图像，无纵横比失真';

  @override
  String get maxVerticalWithDistortion => '最大垂直图像，有纵横比失真';

  @override
  String get maxHorizontalWithDistortion => '最大水平图像，有纵横比失真';

  @override
  String get linearExpansionH => '水平轴线性扩展（压缩）';

  @override
  String get linearExpansionHV => '水平和垂直轴线性扩展（压缩）';

  @override
  String get squeezeMode => '挤压模式';

  @override
  String get nonLinearExpansion => '非线性扩展';

  @override
  String get noEffect => '无效果';

  @override
  String get off => '关';

  @override
  String get on => '开';

  @override
  String get normalOperation => '正常操作';

  @override
  String get underscan => '欠扫描';

  @override
  String get overscan => '过扫描';

  @override
  String get widescreen => '宽屏';

  @override
  String get colorTemperatureIncrement => '色温增量';

  @override
  String get colorTemperatureRequest => '色温请求';

  @override
  String get clock => '时钟';

  @override
  String get luminance => '亮度';

  @override
  String get fleshToneEnhancement => '肤色增强';

  @override
  String get contrast => '对比度';

  @override
  String get backlightControl => '背光控制';

  @override
  String get selectColorPreset => '选择颜色预设';

  @override
  String get redVideoGain => '红色视频增益';

  @override
  String get userColorCompensation => '用户颜色补偿';

  @override
  String get greenVideoGain => '绿色视频增益';

  @override
  String get blueVideoGain => '蓝色视频增益';

  @override
  String get focus => '焦点';

  @override
  String get autoSetup => '自动设置';

  @override
  String get autoColorSetup => '自动颜色设置';

  @override
  String get grayScaleExpansion => '灰度扩展';

  @override
  String get clockPhase => '时钟相位';

  @override
  String get horizontalMoire => '水平波纹';

  @override
  String get verticalMoire => '垂直波纹';

  @override
  String get sixAxisSaturationRed => '六轴饱和度：红';

  @override
  String get sixAxisSaturationYellow => '六轴饱和度：黄';

  @override
  String get sixAxisSaturationGreen => '六轴饱和度：绿';

  @override
  String get sixAxisSaturationCyan => '六轴饱和度：青';

  @override
  String get sixAxisSaturationBlue => '六轴饱和度：蓝';

  @override
  String get sixAxisSaturationMagenta => '六轴饱和度：品红';

  @override
  String get backlightLevelWhite => '背光级别：白';

  @override
  String get videoBlackLevelRed => '视频黑电平：红';

  @override
  String get backlightLevelRed => '背光级别：红';

  @override
  String get videoBlackLevelGreen => '视频黑电平：绿';

  @override
  String get backlightLevelGreen => '背光级别：绿';

  @override
  String get videoBlackLevelBlue => '视频黑电平：蓝';

  @override
  String get backlightLevelBlue => '背光级别：蓝';

  @override
  String get gamma => '伽马';

  @override
  String get lutSize => 'LUT 大小';

  @override
  String get singlePointLutOperation => '单点 LUT 操作';

  @override
  String get blockLutOperation => '块 LUT 操作';

  @override
  String get whiteLedBacklightControl => '白色 LED 背光控制';

  @override
  String get redLedBacklightControl => '红色 LED 背光控制';

  @override
  String get greenLedBacklightControl => '绿色 LED 背光控制';

  @override
  String get blueLedBacklightControl => '蓝色 LED 背光控制';

  @override
  String get sharpness => '锐度';

  @override
  String get velocityScanModulation => '速度扫描调制';

  @override
  String get tvSaturation => '电视饱和度';

  @override
  String get tvContrast => '电视对比度';

  @override
  String get hue => '色调';

  @override
  String get tvBlackLevelLuminance => '电视黑电平亮度';

  @override
  String get windowBackground => '窗口背景';

  @override
  String get sixAxisHueRed => '六轴色调控制：红';

  @override
  String get sixAxisHueYellow => '六轴色调控制：黄';

  @override
  String get sixAxisHueGreen => '六轴色调控制：绿';

  @override
  String get sixAxisHueCyan => '六轴色调控制：青';

  @override
  String get sixAxisHueBlue => '六轴色调控制：蓝';

  @override
  String get sixAxisHueMagenta => '六轴色调控制：品红';

  @override
  String get autoSetupOnOff => '自动设置开/关';

  @override
  String get changeSelectedWindow => '更改选定的窗口';

  @override
  String get screenOrientation => '屏幕方向';

  @override
  String get stereoVideoMode => '立体视频模式';

  @override
  String get displayMode => '显示模式';

  @override
  String get speakerVolume => '扬声器音量';

  @override
  String get speakerSelect => '扬声器选择';

  @override
  String get microphoneVolume => '麦克风音量';

  @override
  String get tvSharpness => '电视锐度';

  @override
  String get audioMute => '音频静音';

  @override
  String get treble => '高音';

  @override
  String get bass => '低音';

  @override
  String get balance => '平衡';

  @override
  String get audioProcessorMode => '音频处理器模式';

  @override
  String get monitorStatus => '显示器状态';

  @override
  String get packetCount => '数据包计数';

  @override
  String get monitorXOrigin => '显示器 X 原点';

  @override
  String get monitorYOrigin => '显示器 Y 原点';

  @override
  String get headerErrorCount => '头部错误计数';

  @override
  String get bodyCrcErrorCount => '主体 CRC 错误计数';

  @override
  String get clientId => '客户端 ID';

  @override
  String get linkControl => '链接控制';

  @override
  String get degauss => '消磁';

  @override
  String get newControlValue => '新控制值';

  @override
  String get softControls => '软控制';

  @override
  String get activeControl => '活动控制';

  @override
  String get performancePreservation => '性能保持';

  @override
  String get inputSource => '输入源';

  @override
  String get ambientLightSensor => '环境光传感器';

  @override
  String get remoteProcedureCall => '远程过程调用';

  @override
  String get displayIdentificationOperation => '显示器识别操作';

  @override
  String get tvChannelUpDown => '电视频道上/下';

  @override
  String get flatPanelSubPixelLayout => '平板子像素布局';

  @override
  String get sourceTimingMode => '源时序模式';

  @override
  String get displayTechnologyType => '显示技术类型';

  @override
  String get displayDescriptorLength => '显示描述符长度';

  @override
  String get displayDescriptorToTransmit => '要传输的显示描述符';

  @override
  String get enableDisplayOfDescriptor => '启用显示描述符的显示';

  @override
  String get applicationEnableKey => '应用程序启用键';

  @override
  String get statusIndicators => '状态指示器';

  @override
  String get auxiliaryDisplaySize => '辅助显示尺寸';

  @override
  String get auxiliaryDisplayData => '辅助显示数据';

  @override
  String get outputSelect => '输出选择';

  @override
  String get assetTag => '资产标签';

  @override
  String get auxiliaryPowerOutput => '辅助电源输出';

  @override
  String get imageMode => '图像模式';

  @override
  String get scratchPad => '暂存器';

  @override
  String get disabled => '已禁用';

  @override
  String get enabled => '已启用';

  @override
  String get mute => '静音';

  @override
  String get unmute => '取消静音';

  @override
  String get activate => '激活';

  @override
  String get reset => '重置';

  @override
  String get increment => '增加';

  @override
  String get decrement => '减少';

  @override
  String get readEdidBlock => '读取 EDID 块';

  @override
  String get displayNative => '显示器原生';

  @override
  String get offNoEnhancement => '关 - 无增强';

  @override
  String get enhancement1 => '增强 1 - 不包括肤色';

  @override
  String get enhancement2 => '增强 2 - 包括肤色';

  @override
  String get demoMode => '演示模式';

  @override
  String get userMode => '用户模式';

  @override
  String get noWhiteExpansion => '无白色区域扩展';

  @override
  String get firstLevelExpansion => '第一级扩展';

  @override
  String get secondLevelExpansion => '第二级扩展';

  @override
  String get thirdLevelExpansion => '第三级扩展';

  @override
  String get periodic => '周期性';

  @override
  String get noDataAvailable => '无可用数据';

  @override
  String get unavailable => '不可用';

  @override
  String get fullMode => '全屏模式';

  @override
  String get zoomMode => '缩放模式';

  @override
  String get variable => '可变';

  @override
  String get standardDefaultMode => '标准/默认模式';

  @override
  String get productivity => '生产力';

  @override
  String get mixed => '混合';

  @override
  String get movie => '电影';

  @override
  String get userDefined => '用户自定义';

  @override
  String get games => '游戏';

  @override
  String get sports => '体育';

  @override
  String get professionalMode => '专业（禁用所有信号处理）';

  @override
  String get standardIntermediatePower => '标准/默认模式（中等功耗）';

  @override
  String get standardLowPower => '标准/默认模式（低功耗）';

  @override
  String get demonstration => '演示';

  @override
  String get dynamicContrast => '动态对比度';

  @override
  String get notDefinedManufacturer => '未定义 - 制造商设计的控制器';

  @override
  String get unknown => '未知';

  @override
  String get whiteAbsolute => '白色绝对值';

  @override
  String get redAbsolute => '红色绝对值';

  @override
  String get greenAbsolute => '绿色绝对值';

  @override
  String get blueAbsolute => '蓝色绝对值';

  @override
  String get whiteRelative => '白色相对值';

  @override
  String get fullDisplayImageArea => '选择除活动窗口外的完整显示图像区域';

  @override
  String get window1Selected => '已选择窗口 1';

  @override
  String get window2Selected => '已选择窗口 2';

  @override
  String get window3Selected => '已选择窗口 3';

  @override
  String get window4Selected => '已选择窗口 4';

  @override
  String get window5Selected => '已选择窗口 5';

  @override
  String get window6Selected => '已选择窗口 6';

  @override
  String get window7Selected => '已选择窗口 7';

  @override
  String get degrees0 => '0 度';

  @override
  String get degrees90 => '90 度';

  @override
  String get degrees180 => '180 度';

  @override
  String get degrees270 => '270 度';

  @override
  String get cannotSupplyOrientation => '显示器无法提供方向信息';

  @override
  String get speakerOffAudioNotSupported => '扬声器关闭/不支持音频';

  @override
  String get stereoExpanded => '立体声扩展';

  @override
  String get disableAuxiliaryPower => '禁用辅助电源';

  @override
  String get enableAuxiliaryPowerContinuous => '启用辅助电源 - 持续';

  @override
  String get enableAuxiliaryPowerDisplayActive => '启用辅助电源 - 仅显示器活动时';

  @override
  String get writeOnlyTurnOffDisplay => '仅写入值以关闭显示器';

  @override
  String get subPixelNotDefined => '子像素布局未定义';

  @override
  String get rgbVerticalStripe => '红/绿/蓝垂直条纹';

  @override
  String get rgbHorizontalStripe => '红/绿/蓝水平条纹';

  @override
  String get bgrVerticalStripe => '蓝/绿/红垂直条纹';

  @override
  String get bgrHorizontalStripe => '蓝/绿/红水平条纹';

  @override
  String get quadPixelRedTopLeft => '四像素，红色在左上';

  @override
  String get quadPixelRedBottomLeft => '四像素，红色在左下';

  @override
  String get deltaTriad => '三角形（三元组）';

  @override
  String get mosaic => '马赛克';

  @override
  String get crtShadowMask => 'CRT（荫罩）';

  @override
  String get crtApertureGrill => 'CRT（光栅）';

  @override
  String get lcdActiveMatrix => 'LCD（有源矩阵）';

  @override
  String get lcos => 'LCos';

  @override
  String get plasma => '等离子';

  @override
  String get oled => 'OLED';

  @override
  String get el => 'EL';

  @override
  String get mem => 'MEM';

  @override
  String get mono => '单声道';

  @override
  String get stereo => '立体声';

  @override
  String get langChineseTraditional => '中文（繁体）';

  @override
  String get langEnglish => '英语';

  @override
  String get langFrench => '法语';

  @override
  String get langGerman => '德语';

  @override
  String get langItalian => '意大利语';

  @override
  String get langJapanese => '日语';

  @override
  String get langKorean => '韩语';

  @override
  String get langPortuguesePortugal => '葡萄牙语（葡萄牙）';

  @override
  String get langRussian => '俄语';

  @override
  String get langSpanish => '西班牙语';

  @override
  String get langSwedish => '瑞典语';

  @override
  String get langTurkish => '土耳其语';

  @override
  String get langChineseSimplified => '中文（简体）';

  @override
  String get langPortugueseBrazil => '葡萄牙语（巴西）';

  @override
  String get langArabic => '阿拉伯语';

  @override
  String get langBulgarian => '保加利亚语';

  @override
  String get langCroatian => '克罗地亚语';

  @override
  String get langCzech => '捷克语';

  @override
  String get langDanish => '丹麦语';

  @override
  String get langDutch => '荷兰语';

  @override
  String get langEstonian => '爱沙尼亚语';

  @override
  String get langFinnish => '芬兰语';

  @override
  String get langGreek => '希腊语';

  @override
  String get langHebrew => '希伯来语';

  @override
  String get langHindi => '印地语';

  @override
  String get langHungarian => '匈牙利语';

  @override
  String get langLatvian => '拉脱维亚语';

  @override
  String get langLithuanian => '立陶宛语';

  @override
  String get langNorwegian => '挪威语';

  @override
  String get langPolish => '波兰语';

  @override
  String get langRomanian => '罗马尼亚语';

  @override
  String get langSerbian => '塞尔维亚语';

  @override
  String get langSlovak => '斯洛伐克语';

  @override
  String get langSlovenian => '斯洛文尼亚语';

  @override
  String get langThai => '泰语';

  @override
  String get langUkrainian => '乌克兰语';

  @override
  String get langVietnamese => '越南语';

  @override
  String get write => '写入';
}
