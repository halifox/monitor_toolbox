import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:monitor_toolbox/l10n/app_localizations.dart';
import 'package:monitor_toolbox/src/providers.dart';
import 'package:monitor_toolbox/src/widgets/control_tiles.dart';

import '../api/vcp_feature.dart';
import '../providers/settings_provider.dart';
import 'workspace.dart';

enum Section {
  quick('常用调节', 'Quick adjustments', [0x10, 0x12, 0xDC, 0x14]),
  input('输入与声音', 'Input and sound', [0x60, 0x62, 0x8D]),
  picture('基本画质', 'Picture', [0xDC, 0xDB, 0x10, 0x12, 0x13, 0x87]),
  signal('信号校正', 'Signal correction', [
    0x0E,
    0x3E,
    0x1C,
    0x1E,
    0xA2,
    0x56,
    0x58,
    0x88,
    0xD4,
  ]),
  tv('电视画质', 'TV picture', [0x8C, 0x8E, 0x92]),
  preset('色彩模式', 'Color mode', [0x14, 0x72, 0x0C, 0x0B, 0x1F]),
  rgb('RGB 增益与黑电平', 'RGB gain and black level', [
    0x16,
    0x6C,
    0x18,
    0x6E,
    0x1A,
    0x70,
  ]),
  axes('六轴饱和度与色调', 'Six-axis saturation and hue', [
    0x59,
    0x9B,
    0x5A,
    0x9C,
    0x5B,
    0x9D,
    0x5C,
    0x9E,
    0x5D,
    0x9F,
    0x5E,
    0xA0,
  ]),
  light('背光通道', 'Backlight channels', [
    0x6B,
    0x6D,
    0x6F,
    0x71,
    0x7D,
    0x7E,
    0x7F,
    0x81,
  ]),
  enhance('色彩增强与补偿', 'Color enhancement', [0x11, 0x2E, 0x17, 0x8A, 0x90]),
  region('显示区域', 'Display area', [0x86, 0xDA, 0x82, 0x84, 0x7C]),
  size('位置与尺寸', 'Position and size', [0x20, 0x30, 0x22, 0x32]),
  shape('形状与边角', 'Shape and corners', [
    0x24,
    0x34,
    0x26,
    0x36,
    0x40,
    0x41,
    0x42,
    0x43,
    0x44,
    0x80,
    0x46,
    0x48,
    0x4A,
    0x4C,
    0x7A,
  ]),
  linear('会聚与线性', 'Convergence and linearity', [
    0x28,
    0x38,
    0x29,
    0x39,
    0x2A,
    0x3A,
    0x2C,
    0x3C,
  ]),
  window('局部窗口', 'Window', [0xA5, 0x99, 0x95, 0x96, 0x97, 0x98, 0x9A, 0xA4]),
  sound('扬声器', 'Speakers', [0x63, 0x62, 0x8D]),
  effects('音效与麦克风', 'Effects and microphone', [0x94, 0x8F, 0x91, 0x93, 0x64]),
  osd('屏幕菜单', 'OSD', [0xCA, 0xCC, 0xCD, 0xC4]),
  links('连接与传感器', 'Connections and sensor', [0x60, 0xD0, 0x66]),
  power('电源', 'Power', [0xD6, 0xD7]),
  store('存储当前设置', 'Save settings', [0xB0]),
  partial('恢复部分设置', 'Restore individual settings', [0x05, 0x08, 0x06, 0x0A]),
  reset('恢复全部设置', 'Factory reset', [0x04]),
  maintenance('维护', 'Maintenance', [0x01, 0x02, 0x03, 0x52]),
  other('其他参数', 'Other settings', [0x54, 0xDE, 0xB4, 0x8B]),
  status('设备状态', 'Monitor status', [0xC0, 0xC8, 0xC9, 0xDF, 0xAA, 0xB6, 0xB2]),
  more('更多设备信息', 'Additional information', [0xAC, 0xAE, 0xC2, 0xC6, 0xCE]),
  dpvl('DPVL 链路', 'DPVL link', [0xB7, 0xBE, 0xBD]),
  origin('显示器原点', 'Monitor origin', [0xB9, 0xBA]),
  packets('数据包与错误计数', 'Packets and errors', [0xB8, 0xBB, 0xBC]);

  const Section(this.zh, this.en, this.codes);
  final String zh, en;
  final List<int> codes;
}

Map<int, String> featureNames(AppLocalizations l10n) => {
  0x10: l10n.luminance,
  0x12: l10n.contrast,
  0x60: l10n.inputSource,
  0x62: l10n.speakerVolume,
  0x8D: l10n.audioMute,
  0xAC: l10n.horizontalFrequency,
  0xAE: l10n.verticalFrequency,
  0xC0: l10n.displayUsageTime,
  0xC8: l10n.displayControllerType,
  0xC9: l10n.displayFirmwareLevel,
  0xCA: l10n.osdButtonControl,
  0xCC: l10n.osdLanguage,
  0xD6: l10n.powerMode,
  0xDF: l10n.vcpVersion,
  0x04: l10n.restoreFactoryDefaults,
  0x05: l10n.restoreFactoryLuminanceContrast,
  0x06: l10n.restoreFactoryGeometry,
  0x08: l10n.restoreFactoryColor,
  0x0A: l10n.restoreFactoryTV,
  0xB0: l10n.settings,
  0x20: l10n.horizontalPosition,
  0x22: l10n.horizontalSize,
  0x24: l10n.horizontalPincushion,
  0x26: l10n.horizontalPincushionBalance,
  0x28: l10n.horizontalConvergenceRB,
  0x29: l10n.horizontalConvergenceMG,
  0x2A: l10n.horizontalLinearity,
  0x2C: l10n.horizontalLinearityBalance,
  0x30: l10n.verticalPosition,
  0x32: l10n.verticalSize,
  0x34: l10n.verticalPincushion,
  0x36: l10n.verticalPincushionBalance,
  0x38: l10n.verticalConvergenceRB,
  0x39: l10n.verticalConvergenceMG,
  0x3A: l10n.verticalLinearity,
  0x3C: l10n.verticalLinearityBalance,
  0x40: l10n.horizontalParallelogram,
  0x41: l10n.verticalParallelogram,
  0x42: l10n.horizontalKeystone,
  0x43: l10n.verticalKeystone,
  0x44: l10n.rotation,
  0x46: l10n.topCornerFlare,
  0x48: l10n.topCornerHook,
  0x4A: l10n.bottomCornerFlare,
  0x4C: l10n.bottomCornerHook,
  0x7A: l10n.adjustFocalPlane,
  0x7C: l10n.adjustZoom,
  0x80: l10n.keystone,
  0x82: l10n.horizontalMirror,
  0x84: l10n.verticalMirror,
  0x86: l10n.displayScaling,
  0x95: l10n.windowPositionTLX,
  0x96: l10n.windowPositionTLY,
  0x97: l10n.windowPositionBRX,
  0x98: l10n.windowPositionBRY,
  0x99: l10n.windowControlOnOff,
  0xA4: l10n.windowControlValue,
  0xDA: l10n.scanMode,
  0x0B: l10n.colorTemperatureIncrement,
  0x0C: l10n.colorTemperatureRequest,
  0x0E: l10n.clock,
  0x7E: 'VCP 0x7E',
  0x11: l10n.fleshToneEnhancement,
  0x13: l10n.backlightControl,
  0x14: l10n.selectColorPreset,
  0x16: l10n.redVideoGain,
  0x17: l10n.userColorCompensation,
  0x18: l10n.greenVideoGain,
  0x1A: l10n.blueVideoGain,
  0x1C: l10n.focus,
  0x1E: l10n.autoSetup,
  0x1F: l10n.autoColorSetup,
  0x2E: l10n.grayScaleExpansion,
  0x3E: l10n.clockPhase,
  0x56: l10n.horizontalMoire,
  0x58: l10n.verticalMoire,
  0x59: l10n.sixAxisSaturationRed,
  0x5A: l10n.sixAxisSaturationYellow,
  0x5B: l10n.sixAxisSaturationGreen,
  0x5C: l10n.sixAxisSaturationCyan,
  0x5D: l10n.sixAxisSaturationBlue,
  0x5E: l10n.sixAxisSaturationMagenta,
  0x6B: l10n.backlightLevelWhite,
  0x6C: l10n.videoBlackLevelRed,
  0x6D: l10n.backlightLevelRed,
  0x6E: l10n.videoBlackLevelGreen,
  0x6F: l10n.backlightLevelGreen,
  0x70: l10n.videoBlackLevelBlue,
  0x71: l10n.backlightLevelBlue,
  0x72: l10n.gamma,
  0x73: l10n.lutSize,
  0x74: l10n.singlePointLutOperation,
  0x75: l10n.blockLutOperation,
  0x7D: l10n.whiteLedBacklightControl,
  0x7F: l10n.greenLedBacklightControl,
  0x81: l10n.blueLedBacklightControl,
  0x87: l10n.sharpness,
  0x88: l10n.velocityScanModulation,
  0x8A: l10n.tvSaturation,
  0x8E: l10n.tvContrast,
  0x90: l10n.hue,
  0x92: l10n.tvBlackLevelLuminance,
  0x9A: l10n.windowBackground,
  0x9B: l10n.sixAxisHueRed,
  0x9C: l10n.sixAxisHueYellow,
  0x9D: l10n.sixAxisHueGreen,
  0x9E: l10n.sixAxisHueCyan,
  0x9F: l10n.sixAxisHueBlue,
  0xA0: l10n.sixAxisHueMagenta,
  0xA2: l10n.autoSetupOnOff,
  0xA5: l10n.changeSelectedWindow,
  0xAA: l10n.screenOrientation,
  0xD4: l10n.stereoVideoMode,
  0xDC: l10n.displayMode,
  0x63: l10n.speakerSelect,
  0x64: l10n.microphoneVolume,
  0x8C: l10n.tvSharpness,
  0x8F: l10n.treble,
  0x91: l10n.bass,
  0x93: l10n.balance,
  0x94: l10n.audioProcessorMode,
  0xB7: l10n.monitorStatus,
  0xB8: l10n.packetCount,
  0xB9: l10n.monitorXOrigin,
  0xBA: l10n.monitorYOrigin,
  0xBB: l10n.headerErrorCount,
  0xBC: l10n.bodyCrcErrorCount,
  0xBD: l10n.clientId,
  0xBE: l10n.linkControl,
  0x01: l10n.degauss,
  0x02: l10n.newControlValue,
  0x03: l10n.softControls,
  0x52: l10n.activeControl,
  0x54: l10n.performancePreservation,
  0x66: l10n.ambientLightSensor,
  0x76: l10n.remoteProcedureCall,
  0x8B: l10n.tvChannelUpDown,
  0xB2: l10n.flatPanelSubPixelLayout,
  0xB4: l10n.sourceTimingMode,
  0xB6: l10n.displayTechnologyType,
  0xC2: l10n.displayDescriptorLength,
  0xC3: l10n.displayDescriptorToTransmit,
  0xC4: l10n.enableDisplayOfDescriptor,
  0xC6: l10n.applicationEnableKey,
  0xCD: l10n.statusIndicators,
  0xCE: l10n.auxiliaryDisplaySize,
  0xCF: l10n.auxiliaryDisplayData,
  0xD0: l10n.outputSelect,
  0xD2: l10n.assetTag,
  0xD7: l10n.auxiliaryPowerOutput,
  0xDB: l10n.imageMode,
  0xDE: l10n.scratchPad,
};

Widget control(int handle, int code, AppLocalizations l10n) => switch (code) {
  0x10 => SiderListTile(handle, 0x10, l10n.luminance),
  0x12 => SiderListTile(handle, 0x12, l10n.contrast),
  0x60 => ComboBoxListTile(handle, 0x60, l10n.inputSource, {
    0x01: 'VGA-1',
    0x02: 'VGA-2',
    0x03: 'DVI-1',
    0x04: 'DVI-2',
    0x05: 'Composite video 1',
    0x06: 'Composite video 2',
    0x07: 'S-Video-1',
    0x08: 'S-Video-2',
    0x09: 'Tuner-1',
    0x0A: 'Tuner-2',
    0x0B: 'Tuner-3',
    0x0C: 'Component video (YPrPb/YCrCb) 1',
    0x0D: 'Component video (YPrPb/YCrCb) 2',
    0x0E: 'Component video (YPrPb/YCrCb) 3',
    0x0F: 'DisplayPort-1',
    0x10: 'DisplayPort-2',
    0x11: 'HDMI-1',
    0x12: 'HDMI-2',
  }),
  0x62 => SiderListTile(handle, 0x62, l10n.speakerVolume),
  0x8D => ActionListTile(handle, 0x8D, l10n.audioMute, {
    0x01: l10n.mute,
    0x02: l10n.unmute,
  }),
  0xAC => TextListTile(
    handle,
    0xAC,
    l10n.horizontalFrequency,
    (value) => "${value.currentValue} Hz",
  ),
  0xAE => TextListTile(
    handle,
    0xAE,
    l10n.verticalFrequency,
    (value) => "${(value.currentValue / 100.0).toStringAsFixed(2)} Hz",
  ),
  0xC0 => TextListTile(
    handle,
    0xC0,
    l10n.displayUsageTime,
    (value) => "${value.currentValue} ${l10n.hours}",
  ),
  0xC8 => TextListTile(handle, 0xC8, l10n.displayControllerType, (value) {
    final v = value.currentValue;
    return switch (v) {
      0x01 => "Conexant",
      0x02 => "Genesis",
      0x03 => "Macronix",
      0x04 => "IDT",
      0x05 => "Mstar",
      0x06 => "Myson",
      0x07 => "Phillips",
      0x08 => "PixelWorks",
      0x09 => "RealTek",
      0x0A => "Sage",
      0x0B => "Silicon Image",
      0x0C => "SmartASIC",
      0x0D => "STMicroelectronics",
      0x0E => "Topro",
      0x0F => "Trumpion",
      0x10 => "Welltrend",
      0x11 => "Samsung",
      0x12 => "Novatek",
      0x13 => "STK",
      0x14 => "Silicon Optics",
      0x15 => "Texas Instruments",
      0x16 => "Analogix",
      0x17 => "Quantum Data",
      0x18 => "NXP Semiconductors",
      0x19 => "Chrontel",
      0x1A => "Parade Technologies",
      0x1B => "THine Electronics",
      0x1C => "Trident",
      0x1D => "Micros",
      0xFF => l10n.notDefinedManufacturer,
      _ => "${l10n.unknown} (0x${v.toRadixString(16).toUpperCase()})",
    };
  }),
  0xC9 => TextListTile(handle, 0xC9, l10n.displayFirmwareLevel, (value) {
    int rawValue = value.currentValue;
    int major = (rawValue >> 8) & 0xFF;
    int minor = rawValue & 0xFF;
    return "$major.$minor";
  }),
  0xCA => ComboBoxListTile(handle, 0xCA, l10n.osdButtonControl, {
    0x01: l10n.osdDisabled,
    0x02: l10n.osdEnabled,
    0xFF: l10n.cannotSupplyInfo,
  }),
  0xCC => ComboBoxListTile(handle, 0xCC, l10n.osdLanguage, {
    0x01: l10n.langChineseTraditional,
    0x02: l10n.langEnglish,
    0x03: l10n.langFrench,
    0x04: l10n.langGerman,
    0x05: l10n.langItalian,
    0x06: l10n.langJapanese,
    0x07: l10n.langKorean,
    0x08: l10n.langPortuguesePortugal,
    0x09: l10n.langRussian,
    0x0A: l10n.langSpanish,
    0x0B: l10n.langSwedish,
    0x0C: l10n.langTurkish,
    0x0D: l10n.langChineseSimplified,
    0x0E: l10n.langPortugueseBrazil,
    0x0F: l10n.langArabic,
    0x10: l10n.langBulgarian,
    0x11: l10n.langCroatian,
    0x12: l10n.langCzech,
    0x13: l10n.langDanish,
    0x14: l10n.langDutch,
    0x15: l10n.langEstonian,
    0x16: l10n.langFinnish,
    0x17: l10n.langGreek,
    0x18: l10n.langHebrew,
    0x19: l10n.langHindi,
    0x1A: l10n.langHungarian,
    0x1B: l10n.langLatvian,
    0x1C: l10n.langLithuanian,
    0x1D: l10n.langNorwegian,
    0x1E: l10n.langPolish,
    0x1F: l10n.langRomanian,
    0x20: l10n.langSerbian,
    0x21: l10n.langSlovak,
    0x22: l10n.langSlovenian,
    0x23: l10n.langThai,
    0x24: l10n.langUkrainian,
    0x25: l10n.langVietnamese,
  }),
  0xD6 => ComboBoxListTile(handle, 0xD6, l10n.powerMode, {
    0x01: 'DPM: On, DPMS: Off',
    0x02: 'DPM: Off, DPMS: Standby',
    0x03: 'DPM: Off, DPMS: Suspend',
    0x04: 'DPM: Off, DPMS: Off',
    0x05: l10n.writeOnlyTurnOffDisplay,
  }),
  0xDF => TextListTile(handle, 0xDF, l10n.vcpVersion, (value) {
    int rawValue = value.currentValue;
    int major = (rawValue >> 8) & 0xFF;
    int minor = rawValue & 0xFF;
    return "$major.$minor";
  }),
  0x04 => ActionListTile(handle, 0x04, l10n.restoreFactoryDefaults, {
    0x01: l10n.restore,
  }),
  0x05 => ActionListTile(handle, 0x05, l10n.restoreFactoryLuminanceContrast, {
    0x01: l10n.restore,
  }),
  0x06 => ActionListTile(handle, 0x06, l10n.restoreFactoryGeometry, {
    0x01: l10n.restore,
  }),
  0x08 => ActionListTile(handle, 0x08, l10n.restoreFactoryColor, {
    0x01: l10n.restore,
  }),
  0x0A => ActionListTile(handle, 0x0A, l10n.restoreFactoryTV, {
    0x01: l10n.restore,
  }),
  0xB0 => ActionListTile(handle, 0xB0, l10n.settings, {
    0x01: l10n.storeCurrentSettings,
  }),
  0x20 => SiderListTile(handle, 0x20, l10n.horizontalPosition),
  0x22 => SiderListTile(handle, 0x22, l10n.horizontalSize),
  0x24 => SiderListTile(handle, 0x24, l10n.horizontalPincushion),
  0x26 => SiderListTile(handle, 0x26, l10n.horizontalPincushionBalance),
  0x28 => SiderListTile(handle, 0x28, l10n.horizontalConvergenceRB),
  0x29 => SiderListTile(handle, 0x29, l10n.horizontalConvergenceMG),
  0x2A => SiderListTile(handle, 0x2A, l10n.horizontalLinearity),
  0x2C => SiderListTile(handle, 0x2C, l10n.horizontalLinearityBalance),
  0x30 => SiderListTile(handle, 0x30, l10n.verticalPosition),
  0x32 => SiderListTile(handle, 0x32, l10n.verticalSize),
  0x34 => SiderListTile(handle, 0x34, l10n.verticalPincushion),
  0x36 => SiderListTile(handle, 0x36, l10n.verticalPincushionBalance),
  0x38 => SiderListTile(handle, 0x38, l10n.verticalConvergenceRB),
  0x39 => SiderListTile(handle, 0x39, l10n.verticalConvergenceMG),
  0x3A => SiderListTile(handle, 0x3A, l10n.verticalLinearity),
  0x3C => SiderListTile(handle, 0x3C, l10n.verticalLinearityBalance),
  0x40 => SiderListTile(handle, 0x40, l10n.horizontalParallelogram),
  0x41 => SiderListTile(handle, 0x41, l10n.verticalParallelogram),
  0x42 => SiderListTile(handle, 0x42, l10n.horizontalKeystone),
  0x43 => SiderListTile(handle, 0x43, l10n.verticalKeystone),
  0x44 => SiderListTile(handle, 0x44, l10n.rotation),
  0x46 => SiderListTile(handle, 0x46, l10n.topCornerFlare),
  0x48 => SiderListTile(handle, 0x48, l10n.topCornerHook),
  0x4A => SiderListTile(handle, 0x4A, l10n.bottomCornerFlare),
  0x4C => SiderListTile(handle, 0x4C, l10n.bottomCornerHook),
  0x7A => SiderListTile(handle, 0x7A, l10n.adjustFocalPlane),
  0x7C => SiderListTile(handle, 0x7C, l10n.adjustZoom),
  0x80 => SiderListTile(handle, 0x80, l10n.keystone),
  0x82 => ComboBoxListTile(handle, 0x82, l10n.horizontalMirror, {
    0x00: l10n.normalMode,
    0x01: l10n.mirroredHorizontally,
  }),
  0x84 => ComboBoxListTile(handle, 0x84, l10n.verticalMirror, {
    0x00: l10n.normalMode,
    0x01: l10n.mirroredVertically,
  }),
  0x86 => ComboBoxListTile(handle, 0x86, l10n.displayScaling, {
    0x01: l10n.noScaling,
    0x02: l10n.maxImageNoDistortion,
    0x03: l10n.maxVerticalNoDistortion,
    0x04: l10n.maxHorizontalNoDistortion,
    0x05: l10n.maxVerticalWithDistortion,
    0x06: l10n.maxHorizontalWithDistortion,
    0x07: l10n.linearExpansionH,
    0x08: l10n.linearExpansionHV,
    0x09: l10n.squeezeMode,
    0x0A: l10n.nonLinearExpansion,
  }),
  0x95 => SiderListTile(handle, 0x95, l10n.windowPositionTLX),
  0x96 => SiderListTile(handle, 0x96, l10n.windowPositionTLY),
  0x97 => SiderListTile(handle, 0x97, l10n.windowPositionBRX),
  0x98 => SiderListTile(handle, 0x98, l10n.windowPositionBRY),
  0x99 => ComboBoxListTile(handle, 0x99, l10n.windowControlOnOff, {
    0x00: l10n.noEffect,
    0x01: l10n.off,
    0x02: l10n.on,
  }),
  0xA4 => NumericListTile(handle, 0xA4, l10n.windowControlValue),
  0xDA => ComboBoxListTile(handle, 0xDA, l10n.scanMode, {
    0x00: l10n.normalOperation,
    0x01: l10n.underscan,
    0x02: l10n.overscan,
    0x03: l10n.widescreen,
  }),
  0x0B => TextListTile(
    handle,
    0x0B,
    l10n.colorTemperatureIncrement,
    (value) => "${value.currentValue} K",
  ),
  0x0C => NumericListTile(handle, 0x0C, l10n.colorTemperatureRequest),
  0x0E => NumericListTile(handle, 0x0E, l10n.clock),
  0x7E => NumericListTile(handle, 0x7E, 'VCP 0x7E'),
  0x11 => ComboBoxListTile(handle, 0x11, l10n.fleshToneEnhancement, {
    0x8000: l10n.offNoEnhancement,
    0x4000: l10n.enhancement1,
    0x2000: l10n.enhancement2,
    0x1000: l10n.demoMode,
    0x0800: l10n.userMode,
  }),
  0x13 => SiderListTile(handle, 0x13, l10n.backlightControl),
  0x14 => ComboBoxListTile(handle, 0x14, l10n.selectColorPreset, {
    0x01: 'sRGB',
    0x02: l10n.displayNative,
    0x03: '4000K',
    0x04: '5000K',
    0x05: '6500K',
    0x06: '7500K',
    0x07: '8200K',
    0x08: '9300K',
    0x09: '10000K',
    0x0A: '11500K',
    0x0B: 'User 1',
    0x0C: 'User 2',
    0x0D: 'User 3',
  }),
  0x16 => SiderListTile(handle, 0x16, l10n.redVideoGain),
  0x17 => SiderListTile(handle, 0x17, l10n.userColorCompensation),
  0x18 => SiderListTile(handle, 0x18, l10n.greenVideoGain),
  0x1A => SiderListTile(handle, 0x1A, l10n.blueVideoGain),
  0x1C => SiderListTile(handle, 0x1C, l10n.focus),
  0x1E => ActionListTile(handle, 0x1E, l10n.autoSetup, {
    0x00: l10n.disabled,
    0x01: l10n.enabled,
    0x02: l10n.periodic,
  }),
  0x1F => ActionListTile(handle, 0x1F, l10n.autoColorSetup, {
    0x00: l10n.disabled,
    0x01: l10n.enabled,
    0x02: l10n.periodic,
  }),
  0x2E => ComboBoxListTile(handle, 0x2E, l10n.grayScaleExpansion, {
    0x01: l10n.noWhiteExpansion,
    0x02: l10n.firstLevelExpansion,
    0x03: l10n.secondLevelExpansion,
    0x04: l10n.thirdLevelExpansion,
  }),
  0x3E => SiderListTile(handle, 0x3E, l10n.clockPhase),
  0x56 => SiderListTile(handle, 0x56, l10n.horizontalMoire),
  0x58 => SiderListTile(handle, 0x58, l10n.verticalMoire),
  0x59 => SiderListTile(handle, 0x59, l10n.sixAxisSaturationRed),
  0x5A => SiderListTile(handle, 0x5A, l10n.sixAxisSaturationYellow),
  0x5B => SiderListTile(handle, 0x5B, l10n.sixAxisSaturationGreen),
  0x5C => SiderListTile(handle, 0x5C, l10n.sixAxisSaturationCyan),
  0x5D => SiderListTile(handle, 0x5D, l10n.sixAxisSaturationBlue),
  0x5E => SiderListTile(handle, 0x5E, l10n.sixAxisSaturationMagenta),
  0x6B => SiderListTile(handle, 0x6B, l10n.backlightLevelWhite),
  0x6C => SiderListTile(handle, 0x6C, l10n.videoBlackLevelRed),
  0x6D => SiderListTile(handle, 0x6D, l10n.backlightLevelRed),
  0x6E => SiderListTile(handle, 0x6E, l10n.videoBlackLevelGreen),
  0x6F => SiderListTile(handle, 0x6F, l10n.backlightLevelGreen),
  0x70 => SiderListTile(handle, 0x70, l10n.videoBlackLevelBlue),
  0x71 => SiderListTile(handle, 0x71, l10n.backlightLevelBlue),
  0x72 => ComboBoxListTile(handle, 0x72, l10n.gamma, {
    0x01: l10n.whiteAbsolute,
    0x02: l10n.redAbsolute,
    0x03: l10n.greenAbsolute,
    0x04: l10n.blueAbsolute,
    0x05: l10n.whiteRelative,
    0x06: l10n.disabled,
  }),
  0x7D => SiderListTile(handle, 0x7D, l10n.whiteLedBacklightControl),
  0x7F => SiderListTile(handle, 0x7F, l10n.greenLedBacklightControl),
  0x81 => SiderListTile(handle, 0x81, l10n.blueLedBacklightControl),
  0x87 => SiderListTile(handle, 0x87, l10n.sharpness),
  0x88 => SiderListTile(handle, 0x88, l10n.velocityScanModulation),
  0x8A => SiderListTile(handle, 0x8A, l10n.tvSaturation),
  0x8E => SiderListTile(handle, 0x8E, l10n.tvContrast),
  0x90 => SiderListTile(handle, 0x90, l10n.hue),
  0x92 => SiderListTile(handle, 0x92, l10n.tvBlackLevelLuminance),
  0x9A => SiderListTile(handle, 0x9A, l10n.windowBackground),
  0x9B => SiderListTile(handle, 0x9B, l10n.sixAxisHueRed),
  0x9C => SiderListTile(handle, 0x9C, l10n.sixAxisHueYellow),
  0x9D => SiderListTile(handle, 0x9D, l10n.sixAxisHueGreen),
  0x9E => SiderListTile(handle, 0x9E, l10n.sixAxisHueCyan),
  0x9F => SiderListTile(handle, 0x9F, l10n.sixAxisHueBlue),
  0xA0 => SiderListTile(handle, 0xA0, l10n.sixAxisHueMagenta),
  0xA2 => ActionListTile(handle, 0xA2, l10n.autoSetupOnOff, {
    0x01: l10n.off,
    0x02: l10n.on,
  }),
  0xA5 => ComboBoxListTile(handle, 0xA5, l10n.changeSelectedWindow, {
    0x00: l10n.fullDisplayImageArea,
    0x01: l10n.window1Selected,
    0x02: l10n.window2Selected,
    0x03: l10n.window3Selected,
    0x04: l10n.window4Selected,
    0x05: l10n.window5Selected,
    0x06: l10n.window6Selected,
    0x07: l10n.window7Selected,
  }),
  0xAA => TextListTile(handle, 0xAA, l10n.screenOrientation, (value) {
    return switch (value.currentValue) {
      0x01 => l10n.degrees0,
      0x02 => l10n.degrees90,
      0x03 => l10n.degrees180,
      0x04 => l10n.degrees270,
      0xFF => l10n.cannotSupplyOrientation,
      _ =>
        "${l10n.unknown} (0x${value.currentValue.toRadixString(16).toUpperCase()})",
    };
  }),
  0xD4 => NumericListTile(handle, 0xD4, l10n.stereoVideoMode),
  0xDC => ComboBoxListTile(handle, 0xDC, l10n.displayMode, {
    0x00: l10n.standardDefaultMode,
    0x01: l10n.productivity,
    0x02: l10n.mixed,
    0x03: l10n.movie,
    0x04: l10n.userDefined,
    0x05: l10n.games,
    0x06: l10n.sports,
    0x07: l10n.professionalMode,
    0x08: l10n.standardIntermediatePower,
    0x09: l10n.standardLowPower,
    0x0A: l10n.demonstration,
    0xF0: l10n.dynamicContrast,
  }),
  0x63 => ComboBoxListTile(handle, 0x63, l10n.speakerSelect, {
    0x00: 'Front L/R',
    0x01: 'Side L/R',
    0x02: 'Rear L/R',
    0x03: 'Center/Subwoofer',
  }),
  0x64 => SiderListTile(handle, 0x64, l10n.microphoneVolume),
  0x8C => SiderListTile(handle, 0x8C, l10n.tvSharpness),
  0x8F => SiderListTile(handle, 0x8F, l10n.treble),
  0x91 => SiderListTile(handle, 0x91, l10n.bass),
  0x93 => SiderListTile(handle, 0x93, l10n.balance),
  0x94 => ComboBoxListTile(handle, 0x94, l10n.audioProcessorMode, {
    0x00: l10n.speakerOffAudioNotSupported,
    0x01: l10n.mono,
    0x02: l10n.stereo,
    0x03: l10n.stereoExpanded,
    0x11: 'SRS 2.0',
    0x12: 'SRS 2.1',
    0x13: 'SRS 3.1',
    0x14: 'SRS 4.1',
    0x15: 'SRS 5.1',
    0x16: 'SRS 6.1',
    0x17: 'SRS 7.1',
    0x21: 'Dolby 2.0',
    0x22: 'Dolby 2.1',
    0x23: 'Dolby 3.1',
    0x24: 'Dolby 4.1',
    0x25: 'Dolby 5.1',
    0x26: 'Dolby 6.1',
    0x27: 'Dolby 7.1',
    0x31: 'THX 2.0',
    0x32: 'THX 2.1',
    0x33: 'THX 3.1',
    0x34: 'THX 4.1',
    0x35: 'THX 5.1',
    0x36: 'THX 6.1',
    0x37: 'THX 7.1',
  }),
  0xB7 => TextListTile(
    handle,
    0xB7,
    l10n.monitorStatus,
    (value) => "${value.currentValue}",
  ),
  0xB8 => SiderListTile(handle, 0xB8, l10n.packetCount),
  0xB9 => SiderListTile(handle, 0xB9, l10n.monitorXOrigin),
  0xBA => SiderListTile(handle, 0xBA, l10n.monitorYOrigin),
  0xBB => SiderListTile(handle, 0xBB, l10n.headerErrorCount),
  0xBC => SiderListTile(handle, 0xBC, l10n.bodyCrcErrorCount),
  0xBD => SiderListTile(handle, 0xBD, l10n.clientId),
  0xBE => ComboBoxListTile(handle, 0xBE, l10n.linkControl, {
    0x01: l10n.disabled,
    0x02: l10n.enabled,
  }),
  0x01 => ActionListTile(handle, 0x01, l10n.degauss, {0x01: l10n.activate}),
  0x02 => ActionListTile(handle, 0x02, l10n.newControlValue, {
    0x01: l10n.reset,
  }),
  0x03 => ActionListTile(handle, 0x03, l10n.softControls, {0x01: l10n.reset}),
  0x52 => TextListTile(
    handle,
    0x52,
    l10n.activeControl,
    (value) =>
        "VCP code 0x${value.currentValue.toRadixString(16).toUpperCase()}",
  ),
  0x54 => NumericListTile(handle, 0x54, l10n.performancePreservation),
  0x66 => ComboBoxListTile(handle, 0x66, l10n.ambientLightSensor, {
    0x01: l10n.disabled,
    0x02: l10n.enabled,
  }),
  0x8B => ActionListTile(handle, 0x8B, l10n.tvChannelUpDown, {
    0x01: l10n.increment,
    0x02: l10n.decrement,
  }),
  0xB2 => TextListTile(handle, 0xB2, l10n.flatPanelSubPixelLayout, (value) {
    return switch (value.currentValue) {
      0x00 => l10n.subPixelNotDefined,
      0x01 => l10n.rgbVerticalStripe,
      0x02 => l10n.rgbHorizontalStripe,
      0x03 => l10n.bgrVerticalStripe,
      0x04 => l10n.bgrHorizontalStripe,
      0x05 => l10n.quadPixelRedTopLeft,
      0x06 => l10n.quadPixelRedBottomLeft,
      0x07 => l10n.deltaTriad,
      0x08 => l10n.mosaic,
      _ =>
        "${l10n.unknown} (0x${value.currentValue.toRadixString(16).toUpperCase()})",
    };
  }),
  0xB4 => SiderListTile(handle, 0xB4, l10n.sourceTimingMode),
  0xB6 => TextListTile(handle, 0xB6, l10n.displayTechnologyType, (value) {
    return switch (value.currentValue) {
      0x01 => l10n.crtShadowMask,
      0x02 => l10n.crtApertureGrill,
      0x03 => l10n.lcdActiveMatrix,
      0x04 => l10n.lcos,
      0x05 => l10n.plasma,
      0x06 => l10n.oled,
      0x07 => l10n.el,
      0x08 => l10n.mem,
      _ =>
        "${l10n.unknown} (0x${value.currentValue.toRadixString(16).toUpperCase()})",
    };
  }),
  0xC2 => TextListTile(
    handle,
    0xC2,
    l10n.displayDescriptorLength,
    (value) => "${value.currentValue}",
  ),
  0xC4 => ComboBoxListTile(handle, 0xC4, l10n.enableDisplayOfDescriptor, {
    0x01: l10n.disabled,
    0x02: l10n.enabled,
  }),
  0xC6 => TextListTile(
    handle,
    0xC6,
    l10n.applicationEnableKey,
    (value) => "0x${value.currentValue.toRadixString(16).toUpperCase()}",
  ),
  0xCD => NumericListTile(handle, 0xCD, l10n.statusIndicators),
  0xCE => TextListTile(
    handle,
    0xCE,
    l10n.auxiliaryDisplaySize,
    (value) => "${value.currentValue}",
  ),
  0xD0 => ComboBoxListTile(handle, 0xD0, l10n.outputSelect, {
    0x01: 'Analog video (R/G/B) 1',
    0x02: 'Analog video (R/G/B) 2',
    0x03: 'Digital video (TDMS) 1',
    0x04: 'Digital video (TDMS) 2',
    0x05: 'Composite video 1',
    0x06: 'Composite video 2',
    0x07: 'S-Video-1',
    0x08: 'S-Video-2',
    0x09: 'Tuner-1',
    0x0A: 'Tuner-2',
    0x0B: 'Tuner-3',
    0x0C: 'Component video (YPrPb/YCrCb) 1',
    0x0D: 'Component video (YPrPb/YCrCb) 2',
    0x0E: 'Component video (YPrPb/YCrCb) 3',
    0x0F: 'DisplayPort-1',
    0x10: 'DisplayPort-2',
    0x11: 'HDMI-1',
    0x12: 'HDMI-2',
  }),
  0xD7 => ComboBoxListTile(handle, 0xD7, l10n.auxiliaryPowerOutput, {
    0x01: l10n.disableAuxiliaryPower,
    0x02: l10n.enableAuxiliaryPowerContinuous,
    0x03: l10n.enableAuxiliaryPowerDisplayActive,
  }),
  0xDB => ComboBoxListTile(handle, 0xDB, l10n.imageMode, {
    0x00: l10n.noEffect,
    0x01: l10n.fullMode,
    0x02: l10n.zoomMode,
    0x03: l10n.squeezeMode,
    0x04: l10n.variable,
  }),
  0xDE => NumericListTile(handle, 0xDE, l10n.scratchPad),
  _ => const SizedBox.shrink(),
};

class MonitorControls extends HookConsumerWidget {
  const MonitorControls(this.handle, {required this.trailingGroups, super.key});
  final List<Widget> trailingGroups;
  final int handle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final capabilities = ref.watch(monitorCapabilitiesProvider(handle));
    final cap = capabilities.value;
    final loading = capabilities.isLoading;
    final initialLoad = loading && cap == null;
    final mode = ref.watch(controlModeProvider);
    final all = mode != VcpControlMode.standard;
    final names = featureNames(l);
    final used = <int>{};
    final cards = <({Widget child, bool right})>[];
    final cardKeys = useMemoized(
      () => {for (final group in Section.values) group: GlobalKey()},
      [handle],
    );
    final restoreKey = useMemoized(GlobalKey.new, [handle]);
    final storage = PageStorage.of(context);
    final expansions = useState(<Section, bool>{});
    bool accepts(int code, int value) {
      final values = cap?.vcpValues[code];
      return mode == VcpControlMode.force ||
          (cap?.vcpCodes.contains(code) == true &&
              (values == null || values.isEmpty || values.contains(value)));
    }

    final heading = FluentTheme.of(context).typography.bodyStrong;
    const defaultOpen = {
      Section.input,
      Section.picture,
      Section.preset,
      Section.rgb,
      Section.osd,
      Section.power,
    };
    for (final group in Section.values) {
      final right = switch (group) {
        Section.input ||
        Section.region ||
        Section.size ||
        Section.shape ||
        Section.linear ||
        Section.window ||
        Section.sound ||
        Section.effects ||
        Section.osd ||
        Section.links ||
        Section.power ||
        Section.store ||
        Section.partial ||
        Section.reset ||
        Section.maintenance ||
        Section.dpvl ||
        Section.origin ||
        Section.packets => true,
        _ => false,
      };
      final quick = group == Section.quick;
      if (initialLoad && !quick && !defaultOpen.contains(group)) continue;
      if (group == Section.reset) {
        final paths = {if (accepts(4, 1)) 4: 1, if (accepts(0xB0, 2)) 0xB0: 2};
        if (paths.isNotEmpty) {
          cards.add((
            child: _FactoryRestore(
              handle,
              paths,
              key: restoreKey,
              loading: loading,
            ),
            right: right,
          ));
          if (!all || paths.containsKey(4)) continue;
        } else if (!all) {
          continue;
        }
      }
      if (group == Section.store && !all && !accepts(0xB0, 1)) continue;
      final rows = <Widget>[];
      var hasAdvertised = false;
      final identifier = (handle, group);
      final preference =
          expansions.value[group] ??
          storage.readState(context, identifier: identifier) as bool?;
      for (final code in group.codes) {
        if (!used.add(code)) continue;
        final available = initialLoad || canProbeVcp(code, cap);
        if (!all && !available) continue;
        final access = vcpAccess(code, version: cap?.mccsVersion);
        if (access == VcpAccess.table || access == VcpAccess.unsupported) {
          if (all) {
            rows.add(
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: Text(names[code]!),
                subtitle: Text(
                  '0x${hex(code)} · ${context.permission(access)}',
                ),
              ),
            );
          }
          continue;
        }
        hasAdvertised |= available;
        rows.add(
          _FeatureRow(
            handle,
            code,
            control(handle, code, l),
            title: names[code]!,
            readOnOpen: available || preference == true,
            key: ValueKey((handle, code, mode)),
          ),
        );
      }
      if (rows.isEmpty) continue;
      final title = context.tr(group.zh, group.en);
      final expanded = hasAdvertised && defaultOpen.contains(group);
      final content = loading ? const [_GroupProgress()] : rows;
      final icon = switch (group) {
        Section.quick => WindowsIcons.equalizer,
        Section.input => WindowsIcons.devices,
        Section.picture => WindowsIcons.picture,
        Section.rgb || Section.preset || Section.axes => WindowsIcons.color,
        Section.osd => WindowsIcons.bulleted_list,
        Section.power => WindowsIcons.power_button,
        Section.sound || Section.effects => WindowsIcons.volume3,
        Section.partial => WindowsIcons.undo,
        Section.store => WindowsIcons.save,
        _ => WindowsIcons.settings_display_sound,
      };
      cards.add((
        right: right,
        child: quick && hasAdvertised
            ? Card(
                key: cardKeys[group],
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Icon(icon, size: 18),
                      title: Text(title, style: heading),
                    ),
                    ...content,
                  ],
                ),
              )
            : Expander(
                key: cardKeys[group],
                leading: Icon(icon, size: 18),
                header: Text(title, style: heading),
                initiallyExpanded: preference ?? expanded,
                onStateChanged: (open) {
                  storage.writeState(context, open, identifier: identifier);
                  expansions.value = {...expansions.value, group: open};
                },
                contentPadding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                // Fluent mounts collapsed content too. Only mount controls
                // when visible so their providers do not start DDC reads.
                content: (preference ?? expanded)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: content,
                      )
                    : const SizedBox.shrink(),
              ),
      ));
    }
    if (cards.isEmpty) {
      cards.add((
        child: Text(context.tr('未找到可调节的功能', 'No adjustable features found')),
        right: false,
      ));
    }
    for (final group in trailingGroups) {
      cards.add((child: group, right: true));
    }
    return MonitorColumns(cards: cards);
  }
}

class _GroupProgress extends StatelessWidget {
  const _GroupProgress();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('正在读取显示器功能', 'Reading display capabilities'),
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 18),
      child: ProgressBar(),
    ),
  );
}

class MonitorColumns extends StatelessWidget {
  const MonitorColumns({required this.cards, super.key});

  final List<({Widget child, bool right})> cards;
  static const gap = 10.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, box) {
        Widget column(List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: children,
        );
        if (box.maxWidth < 840) {
          return column([for (final card in cards) card.child]);
        }
        final columns = [
          [
            for (final card in cards)
              if (!card.right) card.child,
          ],
          [
            for (final card in cards)
              if (card.right) card.child,
          ],
        ];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            for (final children in columns) Expanded(child: column(children)),
          ],
        );
      },
    );
  }
}

class _FeatureRow extends ConsumerWidget {
  const _FeatureRow(
    this.handle,
    this.code,
    this.child, {
    required this.title,
    required this.readOnOpen,
    super.key,
  });
  final int handle, code;
  final Widget child;
  final String title;
  final bool readOnOpen;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(controlModeProvider);
    final feedback = ref.watch(feedbackProvider((handle, code)));
    final cap = ref.watch(monitorCapabilitiesProvider(handle)).value;
    final declared = cap?.vcpCodes.contains(code) ?? false;
    final access = vcpAccess(code, version: cap?.mccsVersion);
    final t = context.tr;
    final theme = FluentTheme.of(context);
    final key = featureValueProvider((handle: handle, code: code));
    final scalar = access != VcpAccess.writeOnly;
    final canRead = scalar && (readOnOpen || ref.watch(key.exists));
    final data = canRead ? ref.watch(key) : null;
    final failed = data?.hasError == true;
    final manualInput =
        mode == VcpControlMode.force &&
        access == VcpAccess.readWrite &&
        (failed || (child is SiderListTile && data?.value?.maximumValue == 0));
    final force =
        mode == VcpControlMode.force &&
        ((access == VcpAccess.readWrite && (!declared || manualInput)) ||
            (access == VcpAccess.writeOnly && !declared));
    final status = [
      '0x${hex(code)}',
      context.permission(access),
      if (declared) t('已声明', 'Advertised') else t('未声明', 'Not advertised'),
      if (!declared && data?.hasValue == true && !failed) t('探测成功', 'Probed'),
      if (data?.isLoading == true) t('读取中', 'Reading'),
      if (failed) t('读取失败', 'Read failed'),
      if (force) t('强制写入', 'Force write'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mode != VcpControlMode.standard)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              status.join(' · '),
              style: theme.typography.caption?.copyWith(
                color: failed
                    ? theme.resources.systemFillColorCritical
                    : force || (!declared && data?.hasValue == true)
                    ? theme.accentColor.defaultBrushFor(theme.brightness)
                    : theme.resources.textFillColorSecondary,
              ),
            ),
          ),
        if (scalar && !canRead)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(title),
            trailing: Button(
              onPressed: () => ref.read(key),
              child: Text(t('探测', 'Probe')),
            ),
          )
        else if (manualInput &&
            child is! ComboBoxListTile &&
            child is! ActionListTile)
          NumericListTile(handle, code, title)
        else
          child,
        if (failed && manualInput)
          Align(
            alignment: Alignment.centerRight,
            child: Button(
              onPressed: () => ref.invalidate(key),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const Icon(WindowsIcons.refresh, size: 16),
                  Text(t('重试', 'Retry')),
                ],
              ),
            ),
          ),
        if (feedback.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(
              feedback,
              style: FluentTheme.of(context).typography.caption,
            ),
          ),
      ],
    );
  }
}

class _FactoryRestore extends HookConsumerWidget {
  const _FactoryRestore(
    this.handle,
    this.paths, {
    required this.loading,
    super.key,
  });
  final bool loading;
  final int handle;
  final Map<int, int> paths;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final choice = useState(paths.keys.first);
    final code = paths.containsKey(choice.value)
        ? choice.value
        : paths.keys.first;
    final busy = paths.keys
        .map((c) => ref.watch(busyProvider((handle, c))))
        .toList()
        .contains(true);
    final storage = PageStorage.of(context);
    final identifier = (handle, 'factoryRestore');
    return Expander(
      key: const ValueKey('factory-restore'),
      leading: const Icon(WindowsIcons.undo, size: 18),
      initiallyExpanded:
          storage.readState(context, identifier: identifier) as bool? ?? false,
      onStateChanged: (open) =>
          storage.writeState(context, open, identifier: identifier),
      header: Text(
        l.restoreFactoryDefaults,
        style: FluentTheme.of(context).typography.bodyStrong,
      ),
      contentPadding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      content: loading
          ? const _GroupProgress()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  context.tr(
                    '自定义设置可能丢失。只会发送所选命令。',
                    'Custom settings may be lost. Only the selected command will be sent.',
                  ),
                ),
                ComboBox<int>(
                  value: code,
                  items: [
                    for (final e in paths.entries)
                      ComboBoxItem(
                        value: e.key,
                        child: Text('0x${hex(e.key)} / 0x${hex(e.value)}'),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (v) {
                          if (v != null) choice.value = v;
                        },
                ),
                ActionListTile(
                  handle,
                  code,
                  l.restoreFactoryDefaults,
                  {paths[code]!: '${l.restore}…'},
                  key: ValueKey(code),
                  showTitle: false,
                ),
              ],
            ),
    );
  }
}
