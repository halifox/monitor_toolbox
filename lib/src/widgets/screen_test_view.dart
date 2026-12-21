import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../domain/screen_test.dart';

class ScreenTestView extends StatefulWidget {
  const ScreenTestView({super.key, this.initial = ScreenTestPattern.black});

  final ScreenTestPattern initial;

  @override
  State<ScreenTestView> createState() => _ScreenTestViewState();
}

class _ScreenTestViewState extends State<ScreenTestView> {
  late ScreenTestPattern pattern = widget.initial;
  bool fullscreen = false;

  @override
  Widget build(BuildContext context) {
    final color = switch (pattern) {
      ScreenTestPattern.black => Colors.black,
      ScreenTestPattern.white => Colors.white,
      ScreenTestPattern.red => Colors.red,
      ScreenTestPattern.green => Colors.green,
      ScreenTestPattern.blue => Colors.blue,
      _ => null,
    };
    return Scaffold(
      appBar: fullscreen
          ? null
          : AppBar(
              title: const Text('Screen test'),
              actions: [
                IconButton(
                  tooltip: 'Toggle full screen',
                  onPressed: () => setState(() => fullscreen = !fullscreen),
                  icon: const Icon(Icons.fullscreen),
                ),
              ],
            ),
      body: Focus(
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;
          final index = screenTests.indexWhere(
            (item) => item.pattern == pattern,
          );
          if (event.logicalKey == LogicalKeyboardKey.escape && fullscreen) {
            setState(() => fullscreen = false);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            setState(
              () => pattern =
                  screenTests[(index + 1) % screenTests.length].pattern,
            );
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            setState(
              () => pattern =
                  screenTests[(index - 1 + screenTests.length) %
                          screenTests.length]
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
            else
              CustomPaint(painter: _PatternPainter(pattern)),
            if (!fullscreen)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Card(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (final item in screenTests)
                          TextButton(
                            onPressed: () =>
                                setState(() => pattern = item.pattern),
                            child: Text(item.label),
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
  const _PatternPainter(this.pattern);
  final ScreenTestPattern pattern;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    if (pattern == ScreenTestPattern.grayscale) {
      for (var index = 0; index < 16; index++) {
        paint.color = Color.fromRGBO(index * 17, index * 17, index * 17, 1);
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * index / 16,
            0,
            size.width / 16 + 1,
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
    const cell = 32.0;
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
      oldDelegate.pattern != pattern;
}
