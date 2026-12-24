import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../domain/screen_test.dart';
import 'workspace.dart';

class ScreenTestView extends StatefulWidget {
  const ScreenTestView({
    super.key,
    this.initial = ScreenTestPattern.black,
    this.logicalHandle,
  });

  final ScreenTestPattern initial;
  final int? logicalHandle;

  @override
  State<ScreenTestView> createState() => _ScreenTestViewState();
}

class _ScreenTestViewState extends State<ScreenTestView>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('monitor_toolbox/screen_test');
  late ScreenTestPattern pattern = widget.initial;
  bool fullscreen = false;
  bool changing = false;
  String? error;
  final _testFocus = FocusNode();
  late final Ticker _ticker;
  Duration _elapsed = Duration.zero;
  Duration _frameInterval = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.logicalHandle != null) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'ended' && mounted) {
          setState(() => fullscreen = false);
        }
      });
    }
    _ticker = createTicker((elapsed) {
      setState(() {
        _frameInterval = elapsed - _elapsed;
        _elapsed = elapsed;
      });
    });
    if (pattern == ScreenTestPattern.motion) _ticker.start();
  }

  void _select(ScreenTestPattern next) {
    if (pattern == next) return;
    if (next == ScreenTestPattern.motion) {
      _elapsed = _frameInterval = Duration.zero;
      _ticker.start();
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
    setState(() => pattern = next);
  }

  Future<void> _setFullscreen(bool enter) async {
    if (changing) return;
    setState(() {
      changing = true;
      error = null;
    });
    try {
      if (widget.logicalHandle != null) {
        await _channel.invokeMethod<void>(
          enter ? 'start' : 'end',
          enter ? widget.logicalHandle : null,
        );
      }
      if (!mounted) {
        if (enter && widget.logicalHandle != null) {
          await _channel.invokeMethod<void>('end');
        }
        return;
      }
      setState(() => fullscreen = enter);
      _testFocus.requestFocus();
    } on PlatformException catch (failure) {
      if (mounted) setState(() => error = failure.message ?? failure.code);
    } on MissingPluginException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  @override
  void dispose() {
    if (widget.logicalHandle != null) _channel.setMethodCallHandler(null);
    _ticker.dispose();
    _testFocus.dispose();
    if (fullscreen && !changing && widget.logicalHandle != null) {
      unawaited(_channel.invokeMethod<void>('end'));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    String patternName(ScreenTestDefinition item) => t(switch (item.pattern) {
      ScreenTestPattern.black => '黑色',
      ScreenTestPattern.white => '白色',
      ScreenTestPattern.red => '红色',
      ScreenTestPattern.green => '绿色',
      ScreenTestPattern.blue => '蓝色',
      ScreenTestPattern.grayscale => '灰阶',
      ScreenTestPattern.gradient => '渐变',
      ScreenTestPattern.checkerboard => '棋盘格',
      ScreenTestPattern.pixelGrid => '像素网格',
      ScreenTestPattern.nearBlack => '近黑阶梯',
      ScreenTestPattern.nearWhite => '近白阶梯',
      ScreenTestPattern.text => '文字清晰度',
      ScreenTestPattern.motion => '运动拖影',
    }, item.label);
    final color = switch (pattern) {
      ScreenTestPattern.black => Colors.black,
      ScreenTestPattern.white => Colors.white,
      ScreenTestPattern.red => const Color(0xFFFF0000),
      ScreenTestPattern.green => const Color(0xFF00FF00),
      ScreenTestPattern.blue => const Color(0xFF0000FF),
      _ => null,
    };
    return ScaffoldPage(
      padding: EdgeInsets.zero,
      header: fullscreen
          ? null
          : PageHeader(
              leading: Tooltip(
                message: t('返回', 'Back'),
                child: IconButton(
                  icon: const WindowsIcon(WindowsIcons.back),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              title: Text(t('屏幕测试', 'Screen test')),
              commandBar: Tooltip(
                message: t('全屏显示，按 Esc 退出', 'Full screen · Esc to exit'),
                child: IconButton(
                  onPressed: changing ? null : () => _setFullscreen(true),
                  icon: const Icon(FluentIcons.full_screen),
                ),
              ),
            ),
      content: Focus(
        focusNode: _testFocus,
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          final index = screenTests.indexWhere(
            (item) => item.pattern == pattern,
          );
          if (event.logicalKey == LogicalKeyboardKey.escape && fullscreen) {
            unawaited(_setFullscreen(false));
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _select(screenTests[(index + 1) % screenTests.length].pattern);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _select(
              screenTests[(index - 1 + screenTests.length) % screenTests.length]
                  .pattern,
            );
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (color != null)
              ColoredBox(color: color)
            else if (pattern == ScreenTestPattern.text)
              ColoredBox(
                color: Colors.white,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final size in [10.0, 12.0, 16.0, 22.0])
                        Text(
                          'RGB 1234567890 · AaBbCc · 文字清晰度',
                          style: TextStyle(color: Colors.black, fontSize: size),
                        ),
                    ],
                  ),
                ),
              )
            else
              CustomPaint(
                painter: _PatternPainter(
                  pattern,
                  MediaQuery.devicePixelRatioOf(context),
                  _elapsed,
                ),
              ),
            if (pattern == ScreenTestPattern.motion)
              Align(
                alignment: Alignment.topCenter,
                child: Card(
                  child: Text(
                    '${t('应用帧间隔', 'App frame interval')} ${(_frameInterval.inMicroseconds / 1000).toStringAsFixed(1)} ms',
                  ),
                ),
              ),
            if (error != null)
              Align(
                alignment: Alignment.topCenter,
                child: InfoBar(
                  title: Text(error!),
                  severity: InfoBarSeverity.error,
                ),
              ),
            if (!fullscreen)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Card(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (final item in screenTests)
                          Button(
                            onPressed: () => _select(item.pattern),
                            child: Text(patternName(item)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter(this.pattern, this.pixelRatio, this.elapsed);
  final ScreenTestPattern pattern;
  final double pixelRatio;
  final Duration elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    if (pattern == ScreenTestPattern.motion) {
      canvas.drawColor(const Color(0xFF808080), BlendMode.src);
      const width = 40.0;
      final x =
          (elapsed.inMicroseconds / 1000000 * 480) % (size.width + width) -
          width;
      for (var index = 0; index < 3; index++) {
        paint.color = [
          Colors.black,
          const Color(0xFF404040),
          Colors.white,
        ][index];
        canvas.drawRect(
          Rect.fromLTWH(
            x,
            size.height * (index + 1) / 5,
            width,
            size.height / 8,
          ),
          paint,
        );
      }
      return;
    }
    if (pattern == ScreenTestPattern.gradient) {
      final bounds = Offset.zero & size;
      paint.shader = const LinearGradient(colors: [Colors.black, Colors.white])
          .createShader(bounds);
      canvas.drawRect(bounds, paint);
      return;
    }
    if (pattern == ScreenTestPattern.grayscale ||
        pattern == ScreenTestPattern.nearBlack ||
        pattern == ScreenTestPattern.nearWhite) {
      for (var index = 0; index < 16; index++) {
        final sample = switch (pattern) {
          ScreenTestPattern.nearBlack => index,
          ScreenTestPattern.nearWhite => 240 + index,
          _ => index * 17,
        };
        paint.color = Color.fromRGBO(sample, sample, sample, 1);
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * index / 16,
            0,
            size.width / 16,
            size.height,
          ),
          paint,
        );
      }
      return;
    }
    paint.color = Colors.white;
    canvas.drawPaint(paint);
    paint.color = Colors.black;
    final cell = 32 / pixelRatio;
    if (pattern == ScreenTestPattern.pixelGrid) {
      final pixel = 1 / pixelRatio;
      for (var index = 0; index * cell < size.width; index++) {
        canvas.drawRect(
          Rect.fromLTWH(index * cell, 0, pixel, size.height),
          paint,
        );
      }
      for (var index = 0; index * cell < size.height; index++) {
        canvas.drawRect(
          Rect.fromLTWH(0, index * cell, size.width, pixel),
          paint,
        );
      }
      return;
    }
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        if (((x / cell).floor() + (y / cell).floor()).isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) =>
      oldDelegate.pattern != pattern ||
      oldDelegate.pixelRatio != pixelRatio ||
      oldDelegate.elapsed != elapsed;
}
