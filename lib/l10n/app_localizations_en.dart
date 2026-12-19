// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'monitor_toolbox';

  @override
  String get vcpCommandSent => 'Display command sent.';

  @override
  String get vcpWriteFailed => 'Could not apply the display setting.';

  @override
  String get monitorControlsTab => 'Controls';

  @override
  String get monitorInformationTab => 'Device information';

  @override
  String get monitorDiagnosticsTab => 'Diagnostics';

  @override
  String get copyProtocolData => 'Copy';

  @override
  String get protocolDataCopied => 'Copied';

  @override
  String get monitorListTitle => 'Displays';

  @override
  String get noMonitorsFound => 'No compatible monitors found.';

  @override
  String get unknownMonitor => 'Unknown Monitor';

  @override
  String get displayIdentification => 'Display Identification';

  @override
  String get manufacturerName => 'Manufacturer name';

  @override
  String get productCode => 'Product code';

  @override
  String get serialNumber => 'Serial number';

  @override
  String get manufactured => 'Manufactured';

  @override
  String get edidVersion => 'EDID version';

  @override
  String get inputType => 'Input type';

  @override
  String get preferredTiming => 'Preferred timing';

  @override
  String get extensionBlocks => 'Extension blocks';

  @override
  String get rawData => 'Raw data';

  @override
  String get ddcciSupported => 'Supported';

  @override
  String get commandInterface => 'Command Interface';

  @override
  String get capabilitiesString => 'Capabilities string';

  @override
  String get controlCodesSupported => 'Control codes supported';

  @override
  String monitorTimingSummary(int horizontal, int vertical, String status) {
    return 'Horizontal $horizontal Hz · Vertical $vertical Hz · Status $status';
  }

  @override
  String get currentTiming => 'Current timing';

  @override
  String get mccsCompliance => 'MCCS compliance';

  @override
  String get advancedVcp => 'Advanced VCP diagnostics';

  @override
  String get advancedVcpDescription =>
      'Send a scalar VCP request to this display, including codes absent from its capabilities list.';

  @override
  String get advancedVcpCode => 'VCP code (hex)';

  @override
  String get advancedVcpValue => 'Write value';

  @override
  String get advancedVcpRead => 'Read';

  @override
  String get advancedVcpInvalidCode =>
      'Enter a hexadecimal code from 00 to FF.';

  @override
  String get advancedVcpInvalidValue =>
      'Enter a value from 0 to 65535, in decimal or with a 0x prefix.';

  @override
  String advancedVcpRequestFailed(String details) {
    return 'VCP request failed. $details';
  }

  @override
  String advancedVcpReadResult(
    String code,
    String current,
    String maximum,
    int type,
  ) {
    return 'VCP $code · Current $current · Reported maximum $maximum · Type $type';
  }

  @override
  String advancedVcpWriteResult(String code, String value) {
    return 'VCP $code · Sent value $value';
  }

  @override
  String get displayControl => 'Display control';

  @override
  String get horizontalFrequency => 'Horizontal frequency';

  @override
  String get verticalFrequency => 'Vertical frequency';

  @override
  String get displayUsageTime => 'Display usage time';

  @override
  String get displayControllerType => 'Display controller type';

  @override
  String get displayFirmwareLevel => 'Display firmware level';

  @override
  String get osdButtonControl => 'OSD/Button control';

  @override
  String get osdLanguage => 'OSD language';

  @override
  String get powerMode => 'Power mode';

  @override
  String get vcpVersion => 'VCP version';

  @override
  String get presetOperations => 'Preset operations';

  @override
  String get restoreFactoryDefaults => 'Restore factory defaults';

  @override
  String get restoreFactoryLuminanceContrast =>
      'Restore factory luminance/contrast defaults';

  @override
  String get restoreFactoryGeometry => 'Restore factory geometry defaults';

  @override
  String get restoreFactoryColor => 'Restore factory color defaults';

  @override
  String get restoreFactoryTV => 'Restore factory TV defaults';

  @override
  String get settings => 'Settings';

  @override
  String get geometry => 'Geometry';

  @override
  String get imageAdjustment => 'Image adjustment';

  @override
  String get audioFunctions => 'Audio functions';

  @override
  String get dpvlFunctions => 'DPVL functions';

  @override
  String get miscellaneousFunctions => 'Miscellaneous functions';

  @override
  String get restore => 'Restore';

  @override
  String get hours => 'hours';

  @override
  String get osdDisabled => 'OSD Disabled';

  @override
  String get osdEnabled => 'OSD Enabled';

  @override
  String get cannotSupplyInfo => 'Display cannot supply this information';

  @override
  String get storeCurrentSettings => 'Store current settings';

  @override
  String get horizontalPosition => 'Horizontal position (phase)';

  @override
  String get horizontalSize => 'Horizontal size';

  @override
  String get horizontalPincushion => 'Horizontal pincushion';

  @override
  String get horizontalPincushionBalance => 'Horizontal pincushion balance';

  @override
  String get horizontalConvergenceRB => 'Horizontal convergence R/B';

  @override
  String get horizontalConvergenceMG => 'Horizontal convergence M/G';

  @override
  String get horizontalLinearity => 'Horizontal linearity';

  @override
  String get horizontalLinearityBalance => 'Horizontal linearity balance';

  @override
  String get verticalPosition => 'Vertical position (phase)';

  @override
  String get verticalSize => 'Vertical size';

  @override
  String get verticalPincushion => 'Vertical pincushion';

  @override
  String get verticalPincushionBalance => 'Vertical pincushion balance';

  @override
  String get verticalConvergenceRB => 'Vertical convergence R/B';

  @override
  String get verticalConvergenceMG => 'Vertical convergence M/G';

  @override
  String get verticalLinearity => 'Vertical linearity';

  @override
  String get verticalLinearityBalance => 'Vertical linearity balance';

  @override
  String get horizontalParallelogram => 'Horizontal parallelogram';

  @override
  String get verticalParallelogram => 'Vertical parallelogram';

  @override
  String get horizontalKeystone => 'Horizontal keystone';

  @override
  String get verticalKeystone => 'Vertical keystone';

  @override
  String get rotation => 'Rotation';

  @override
  String get topCornerFlare => 'Top corner flare';

  @override
  String get topCornerHook => 'Top corner hook';

  @override
  String get bottomCornerFlare => 'Bottom corner flare';

  @override
  String get bottomCornerHook => 'Bottom corner hook';

  @override
  String get adjustFocalPlane => 'Adjust focal plane';

  @override
  String get adjustZoom => 'Adjust zoom';

  @override
  String get trapezoid => 'Trapezoid';

  @override
  String get keystone => 'Keystone';

  @override
  String get horizontalMirror => 'Horizontal mirror (flip)';

  @override
  String get verticalMirror => 'Vertical mirror (flip)';

  @override
  String get displayScaling => 'Display scaling';

  @override
  String get windowPositionTLX => 'Window position (TL_X)';

  @override
  String get windowPositionTLY => 'Window position (TL_Y)';

  @override
  String get windowPositionBRX => 'Window position (BR_X)';

  @override
  String get windowPositionBRY => 'Window position (BR_Y)';

  @override
  String get windowControlOnOff => 'Window control on/off';

  @override
  String get windowControlValue => 'Window control value';

  @override
  String get scanMode => 'Scan mode (TV)';

  @override
  String get normalMode => 'Normal mode';

  @override
  String get mirroredHorizontally => 'Mirrored horizontally mode';

  @override
  String get mirroredVertically => 'Mirrored vertically mode';

  @override
  String get noScaling => 'No scaling';

  @override
  String get maxImageNoDistortion => 'Max image, no aspect ratio distortion';

  @override
  String get maxVerticalNoDistortion =>
      'Max vertical image, no aspect ratio distortion';

  @override
  String get maxHorizontalNoDistortion =>
      'Max horizontal image, no aspect ratio distortion';

  @override
  String get maxVerticalWithDistortion =>
      'Max vertical image with aspect ratio distortion';

  @override
  String get maxHorizontalWithDistortion =>
      'Max horizontal image with aspect ratio distortion';

  @override
  String get linearExpansionH =>
      'Linear expansion (compression) on horizontal axis';

  @override
  String get linearExpansionHV =>
      'Linear expansion (compression) on h and v axes';

  @override
  String get squeezeMode => 'Squeeze mode';

  @override
  String get nonLinearExpansion => 'Non-linear expansion';

  @override
  String get noEffect => 'No effect';

  @override
  String get off => 'Off';

  @override
  String get on => 'On';

  @override
  String get normalOperation => 'Normal operation';

  @override
  String get underscan => 'Underscan';

  @override
  String get overscan => 'Overscan';

  @override
  String get widescreen => 'Widescreen';

  @override
  String get colorTemperatureIncrement => 'Color temperature increment';

  @override
  String get colorTemperatureRequest => 'Color temperature request';

  @override
  String get clock => 'Clock';

  @override
  String get luminance => 'Brightness';

  @override
  String get fleshToneEnhancement => 'Flesh tone enhancement';

  @override
  String get contrast => 'Contrast';

  @override
  String get backlightControl => 'Backlight control';

  @override
  String get selectColorPreset => 'Select color preset';

  @override
  String get redVideoGain => 'Red video gain';

  @override
  String get userColorCompensation => 'User color compensation';

  @override
  String get greenVideoGain => 'Green video gain';

  @override
  String get blueVideoGain => 'Blue video gain';

  @override
  String get focus => 'Focus';

  @override
  String get autoSetup => 'Auto setup';

  @override
  String get autoColorSetup => 'Auto color setup';

  @override
  String get grayScaleExpansion => 'Gray scale expansion';

  @override
  String get clockPhase => 'Clock phase';

  @override
  String get horizontalMoire => 'Horizontal moire';

  @override
  String get verticalMoire => 'Vertical moire';

  @override
  String get sixAxisSaturationRed => '6 axis saturation: Red';

  @override
  String get sixAxisSaturationYellow => '6 axis saturation: Yellow';

  @override
  String get sixAxisSaturationGreen => '6 axis saturation: Green';

  @override
  String get sixAxisSaturationCyan => '6 axis saturation: Cyan';

  @override
  String get sixAxisSaturationBlue => '6 axis saturation: Blue';

  @override
  String get sixAxisSaturationMagenta => '6 axis saturation: Magenta';

  @override
  String get backlightLevelWhite => 'Backlight level: White';

  @override
  String get videoBlackLevelRed => 'Video black level: Red';

  @override
  String get backlightLevelRed => 'Backlight level: Red';

  @override
  String get videoBlackLevelGreen => 'Video black level: Green';

  @override
  String get backlightLevelGreen => 'Backlight level: Green';

  @override
  String get videoBlackLevelBlue => 'Video black level: Blue';

  @override
  String get backlightLevelBlue => 'Backlight level: Blue';

  @override
  String get gamma => 'Gamma';

  @override
  String get lutSize => 'LUT size';

  @override
  String get singlePointLutOperation => 'Single point LUT operation';

  @override
  String get blockLutOperation => 'Block LUT operation';

  @override
  String get whiteLedBacklightControl => 'White LED backlight control';

  @override
  String get redLedBacklightControl => 'Red LED backlight control';

  @override
  String get greenLedBacklightControl => 'Green LED backlight control';

  @override
  String get blueLedBacklightControl => 'Blue LED backlight control';

  @override
  String get sharpness => 'Sharpness';

  @override
  String get velocityScanModulation => 'Velocity scan modulation';

  @override
  String get tvSaturation => 'TV saturation';

  @override
  String get tvContrast => 'TV contrast';

  @override
  String get hue => 'Hue';

  @override
  String get tvBlackLevelLuminance => 'TV black level luminance';

  @override
  String get windowBackground => 'Window background';

  @override
  String get sixAxisHueRed => '6 axis hue control: Red';

  @override
  String get sixAxisHueYellow => '6 axis hue control: Yellow';

  @override
  String get sixAxisHueGreen => '6 axis hue control: Green';

  @override
  String get sixAxisHueCyan => '6 axis hue control: Cyan';

  @override
  String get sixAxisHueBlue => '6 axis hue control: Blue';

  @override
  String get sixAxisHueMagenta => '6 axis hue control: Magenta';

  @override
  String get autoSetupOnOff => 'Auto setup on/off';

  @override
  String get changeSelectedWindow => 'Change the selected window';

  @override
  String get screenOrientation => 'Screen orientation';

  @override
  String get stereoVideoMode => 'Stereo video mode';

  @override
  String get displayMode => 'Display mode';

  @override
  String get speakerVolume => 'Speaker volume';

  @override
  String get speakerSelect => 'Speaker select';

  @override
  String get microphoneVolume => 'Microphone volume';

  @override
  String get tvSharpness => 'TV sharpness';

  @override
  String get audioMute => 'Audio mute';

  @override
  String get treble => 'Treble';

  @override
  String get bass => 'Bass';

  @override
  String get balance => 'Balance';

  @override
  String get audioProcessorMode => 'Audio processor mode';

  @override
  String get monitorStatus => 'Monitor status';

  @override
  String get packetCount => 'Packet count';

  @override
  String get monitorXOrigin => 'Monitor x origin';

  @override
  String get monitorYOrigin => 'Monitor y origin';

  @override
  String get headerErrorCount => 'Header error count';

  @override
  String get bodyCrcErrorCount => 'Body CRC error count';

  @override
  String get clientId => 'Client ID';

  @override
  String get linkControl => 'Link control';

  @override
  String get degauss => 'Degauss';

  @override
  String get newControlValue => 'New control value';

  @override
  String get softControls => 'Soft controls';

  @override
  String get activeControl => 'Active control';

  @override
  String get performancePreservation => 'Performance preservation';

  @override
  String get inputSource => 'Input source';

  @override
  String get ambientLightSensor => 'Ambient light sensor';

  @override
  String get remoteProcedureCall => 'Remote procedure call';

  @override
  String get displayIdentificationOperation =>
      'Display identification operation';

  @override
  String get tvChannelUpDown => 'TV channel up/down';

  @override
  String get flatPanelSubPixelLayout => 'Flat panel sub-pixel layout';

  @override
  String get sourceTimingMode => 'Source timing mode';

  @override
  String get displayTechnologyType => 'Display technology type';

  @override
  String get displayDescriptorLength => 'Display descriptor length';

  @override
  String get displayDescriptorToTransmit => 'Display descriptor to transmit';

  @override
  String get enableDisplayOfDescriptor =>
      'Enable display of display descriptor';

  @override
  String get applicationEnableKey => 'Application enable key';

  @override
  String get statusIndicators => 'Status indicators';

  @override
  String get auxiliaryDisplaySize => 'Auxiliary display size';

  @override
  String get auxiliaryDisplayData => 'Auxiliary display data';

  @override
  String get outputSelect => 'Output select';

  @override
  String get assetTag => 'Asset tag';

  @override
  String get auxiliaryPowerOutput => 'Auxiliary power output';

  @override
  String get imageMode => 'Image mode';

  @override
  String get scratchPad => 'Scratch pad';

  @override
  String get disabled => 'Disabled';

  @override
  String get enabled => 'Enabled';

  @override
  String get mute => 'Mute';

  @override
  String get unmute => 'Unmute';

  @override
  String get activate => 'Activate';

  @override
  String get reset => 'Reset';

  @override
  String get increment => 'Increment';

  @override
  String get decrement => 'Decrement';

  @override
  String get readEdidBlock => 'Read EDID block';

  @override
  String get displayNative => 'Display native';

  @override
  String get offNoEnhancement => 'Off - no enhancement';

  @override
  String get enhancement1 => 'Enhancement 1 - not including skin tone';

  @override
  String get enhancement2 => 'Enhancement 2 - including skin tone';

  @override
  String get demoMode => 'Demo mode';

  @override
  String get userMode => 'User mode';

  @override
  String get noWhiteExpansion => 'No white region expansion';

  @override
  String get firstLevelExpansion => 'First level of expansion';

  @override
  String get secondLevelExpansion => 'Second level of expansion';

  @override
  String get thirdLevelExpansion => 'Third level of expansion';

  @override
  String get periodic => 'Periodic';

  @override
  String get noDataAvailable => 'No data available';

  @override
  String get unavailable => 'Unavailable';

  @override
  String get fullMode => 'Full mode';

  @override
  String get zoomMode => 'Zoom mode';

  @override
  String get variable => 'Variable';

  @override
  String get standardDefaultMode => 'Standard/Default mode';

  @override
  String get productivity => 'Productivity';

  @override
  String get mixed => 'Mixed';

  @override
  String get movie => 'Movie';

  @override
  String get userDefined => 'User defined';

  @override
  String get games => 'Games';

  @override
  String get sports => 'Sports';

  @override
  String get professionalMode =>
      'Professional (all signal processing disabled)';

  @override
  String get standardIntermediatePower =>
      'Standard/Default mode with intermediate power consumption';

  @override
  String get standardLowPower =>
      'Standard/Default mode with low power consumption';

  @override
  String get demonstration => 'Demonstration';

  @override
  String get dynamicContrast => 'Dynamic contrast';

  @override
  String get notDefinedManufacturer =>
      'Not defined - manufacturer designed controller';

  @override
  String get unknown => 'Unknown';

  @override
  String get whiteAbsolute => 'White absolute';

  @override
  String get redAbsolute => 'Red absolute';

  @override
  String get greenAbsolute => 'Green absolute';

  @override
  String get blueAbsolute => 'Blue absolute';

  @override
  String get whiteRelative => 'White relative';

  @override
  String get fullDisplayImageArea =>
      'Full display image area selected except active windows';

  @override
  String get window1Selected => 'Window 1 selected';

  @override
  String get window2Selected => 'Window 2 selected';

  @override
  String get window3Selected => 'Window 3 selected';

  @override
  String get window4Selected => 'Window 4 selected';

  @override
  String get window5Selected => 'Window 5 selected';

  @override
  String get window6Selected => 'Window 6 selected';

  @override
  String get window7Selected => 'Window 7 selected';

  @override
  String get degrees0 => '0 degrees';

  @override
  String get degrees90 => '90 degrees';

  @override
  String get degrees180 => '180 degrees';

  @override
  String get degrees270 => '270 degrees';

  @override
  String get cannotSupplyOrientation => 'Display cannot supply orientation';

  @override
  String get speakerOffAudioNotSupported => 'Speaker off/Audio not supported';

  @override
  String get stereoExpanded => 'Stereo expanded';

  @override
  String get disableAuxiliaryPower => 'Disable auxiliary power';

  @override
  String get enableAuxiliaryPowerContinuous =>
      'Enable auxiliary power - continuous';

  @override
  String get enableAuxiliaryPowerDisplayActive =>
      'Enable auxiliary power - display active only';

  @override
  String get writeOnlyTurnOffDisplay => 'Write only value to turn off display';

  @override
  String get subPixelNotDefined => 'Sub-pixel layout not defined';

  @override
  String get rgbVerticalStripe => 'Red/Green/Blue vertical stripe';

  @override
  String get rgbHorizontalStripe => 'Red/Green/Blue horizontal stripe';

  @override
  String get bgrVerticalStripe => 'Blue/Green/Red vertical stripe';

  @override
  String get bgrHorizontalStripe => 'Blue/Green/Red horizontal stripe';

  @override
  String get quadPixelRedTopLeft => 'Quad pixel, red at top left';

  @override
  String get quadPixelRedBottomLeft => 'Quad pixel, red at bottom left';

  @override
  String get deltaTriad => 'Delta (triad)';

  @override
  String get mosaic => 'Mosaic';

  @override
  String get crtShadowMask => 'CRT (shadow mask)';

  @override
  String get crtApertureGrill => 'CRT (aperture grill)';

  @override
  String get lcdActiveMatrix => 'LCD (active matrix)';

  @override
  String get lcos => 'LCos';

  @override
  String get plasma => 'Plasma';

  @override
  String get oled => 'OLED';

  @override
  String get el => 'EL';

  @override
  String get mem => 'MEM';

  @override
  String get mono => 'Mono';

  @override
  String get stereo => 'Stereo';

  @override
  String get langChineseTraditional => 'Chinese (Traditional/Hantai)';

  @override
  String get langEnglish => 'English';

  @override
  String get langFrench => 'French';

  @override
  String get langGerman => 'German';

  @override
  String get langItalian => 'Italian';

  @override
  String get langJapanese => 'Japanese';

  @override
  String get langKorean => 'Korean';

  @override
  String get langPortuguesePortugal => 'Portuguese (Portugal)';

  @override
  String get langRussian => 'Russian';

  @override
  String get langSpanish => 'Spanish';

  @override
  String get langSwedish => 'Swedish';

  @override
  String get langTurkish => 'Turkish';

  @override
  String get langChineseSimplified => 'Chinese (Simplified/Kantai)';

  @override
  String get langPortugueseBrazil => 'Portuguese (Brazil)';

  @override
  String get langArabic => 'Arabic';

  @override
  String get langBulgarian => 'Bulgarian';

  @override
  String get langCroatian => 'Croatian';

  @override
  String get langCzech => 'Czech';

  @override
  String get langDanish => 'Danish';

  @override
  String get langDutch => 'Dutch';

  @override
  String get langEstonian => 'Estonian';

  @override
  String get langFinnish => 'Finnish';

  @override
  String get langGreek => 'Greek';

  @override
  String get langHebrew => 'Hebrew';

  @override
  String get langHindi => 'Hindi';

  @override
  String get langHungarian => 'Hungarian';

  @override
  String get langLatvian => 'Latvian';

  @override
  String get langLithuanian => 'Lithuanian';

  @override
  String get langNorwegian => 'Norwegian';

  @override
  String get langPolish => 'Polish';

  @override
  String get langRomanian => 'Romanian';

  @override
  String get langSerbian => 'Serbian';

  @override
  String get langSlovak => 'Slovak';

  @override
  String get langSlovenian => 'Slovenian';

  @override
  String get langThai => 'Thai';

  @override
  String get langUkrainian => 'Ukrainian';

  @override
  String get langVietnamese => 'Vietnamese';

  @override
  String get write => 'Write';
}
