import 'dart:math' as math;
// Flutter 3.32 does not export Brightness from widgets.dart.
// ignore: unnecessary_import
import 'dart:ui' show Brightness;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'style.dart';

/// Everything around the app at one moment. Equal frames are drawn only once.
typedef StageFrame = ({
  String title,
  String? detail,
  double captionOpacity,
  Offset? finger,
  double fingerOpacity,
  double press,
  double keyboard,
  String? activeKey,
  bool lightStatusBar,
});

const StageFrame emptyFrame = (
  title: '',
  detail: null,
  captionOpacity: 0,
  finger: null,
  fingerOpacity: 0,
  press: 0,
  keyboard: 0,
  activeKey: null,
  lightStatusBar: false,
);

/// The background, the device, the caption and the finger.
class Stage extends StatelessWidget {
  const Stage({
    super.key,
    required this.style,
    required this.device,
    required this.frame,
    required this.appKey,
    required this.app,
  });

  final DemoStyle style;
  final DemoDevice device;
  final ValueNotifier<StageFrame> frame;
  final GlobalKey appKey;
  final Widget app;

  @override
  Widget build(BuildContext context) {
    final size = style.size;
    final wide = size.width > size.height;
    final body = Size(device.size.width + device.bezel * 2, device.size.height + device.bezel * 2);
    final Rect deviceArea;
    final Rect captionArea;
    if (wide) {
      final margin = size.height * 0.06;
      final height = size.height - margin * 2;
      final width = height * body.width / body.height;
      final gap = size.width * 0.06;
      final captionWidth = (size.width - width - gap) * 0.56;
      final left = (size.width - captionWidth - gap - width) / 2;
      captionArea = Rect.fromLTWH(left, 0, captionWidth, size.height);
      deviceArea = Rect.fromLTWH(left + captionWidth + gap, margin, width, height);
    } else {
      final margin = size.width * 0.08;
      final captionHeight = size.height * 0.2;
      captionArea = Rect.fromLTWH(margin, 0, size.width - margin * 2, captionHeight);
      deviceArea = Rect.fromLTRB(
        margin,
        captionHeight,
        size.width - margin,
        size.height - size.height * 0.04,
      );
    }
    final scale = math.min(deviceArea.width / body.width, deviceArea.height / body.height);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: style.background,
        child: Stack(
          children: [
            Positioned.fromRect(
              rect: captionArea,
              child: IgnorePointer(
                child: _Caption(style: style, frame: frame, wide: wide),
              ),
            ),
            Positioned.fromRect(
              rect: deviceArea,
              child: FittedBox(
                child: _Device(
                  style: style,
                  device: device,
                  scale: scale,
                  frame: frame,
                  appKey: appKey,
                  app: app,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: ValueListenableBuilder(
                  valueListenable: frame,
                  builder: (context, value, _) => CustomPaint(
                    painter: _FingerPainter(value, style.touchColor, deviceArea.shortestSide * 0.055),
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

class _Caption extends StatelessWidget {
  const _Caption({required this.style, required this.frame, required this.wide});

  final DemoStyle style;
  final ValueNotifier<StageFrame> frame;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final unit = style.size.shortestSide / 1080;
    return ValueListenableBuilder(
      valueListenable: frame,
      builder: (context, value, _) {
        final align = wide ? TextAlign.start : TextAlign.center;
        return Opacity(
          opacity: value.captionOpacity,
          child: Transform.translate(
            offset: Offset(0, 14 * unit * (1 - value.captionOpacity)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: wide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
              children: [
                _BalancedText(
                  value.title,
                  textAlign: align,
                  style: TextStyle(
                    fontFamily: style.fontFamily,
                    fontSize: 68 * unit,
                    height: 1.14,
                    letterSpacing: -1.2 * unit,
                    fontWeight: FontWeight.w700,
                    color: style.titleColor,
                  ),
                ),
                if (value.detail case final detail?)
                  Padding(
                    padding: EdgeInsets.only(top: 22 * unit),
                    child: _BalancedText(
                      detail,
                      textAlign: align,
                      style: TextStyle(
                        fontFamily: style.fontFamily,
                        fontSize: 34 * unit,
                        height: 1.4,
                        color: style.detailColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Text with lines of similar length, so that no word is left alone at the end.
class _BalancedText extends StatelessWidget {
  const _BalancedText(this.text, {required this.style, required this.textAlign});

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      );
      int lines(double width) => (painter..layout(maxWidth: width)).computeLineMetrics().length;
      final fewest = lines(constraints.maxWidth);
      var low = constraints.maxWidth / 2;
      var high = constraints.maxWidth;
      while (fewest > 1 && high - low > 4) {
        final middle = (low + high) / 2;
        lines(middle) > fewest ? low = middle : high = middle;
      }
      painter.dispose();
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: high),
        child: Text(text, style: style, textAlign: textAlign),
      );
    },
  );
}

class _Device extends StatelessWidget {
  const _Device({
    required this.style,
    required this.device,
    required this.scale,
    required this.frame,
    required this.appKey,
    required this.app,
  });

  final DemoStyle style;
  final DemoDevice device;
  final double scale;
  final ValueNotifier<StageFrame> frame;
  final GlobalKey appKey;
  final Widget app;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(device.cornerRadius);
    return Container(
      padding: EdgeInsets.all(device.bezel),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B0D),
        borderRadius: BorderRadius.circular(device.cornerRadius + device.bezel),
        border: Border.all(
          color: const Color(0xFF3A3C42),
          width: 2,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x33101828), blurRadius: 60, offset: Offset(0, 30)),
          BoxShadow(color: Color(0x1F101828), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: SizedBox.fromSize(
          size: device.size,
          child: Stack(
            children: [
              ValueListenableBuilder(
                valueListenable: frame,
                child: RepaintBoundary(key: appKey, child: app),
                builder: (context, value, child) {
                  final inset = device.keyboardHeight * value.keyboard;
                  final padding = device.safeArea.copyWith(
                    bottom: (device.safeArea.bottom - inset).clamp(0, double.infinity).toDouble(),
                  );
                  return MediaQuery(
                    data: MediaQueryData(
                      size: device.size,
                      devicePixelRatio: 3,
                      padding: padding,
                      viewPadding: device.safeArea,
                      viewInsets: EdgeInsets.only(bottom: inset),
                      platformBrightness: style.brightness,
                      // Flutter measures the start of a drag on the video, not on the device.
                      gestureSettings: DeviceGestureSettings(touchSlop: kTouchSlop * scale),
                    ),
                    child: child!,
                  );
                },
              ),
              IgnorePointer(
                child: ValueListenableBuilder(
                  valueListenable: frame,
                  builder: (context, value, _) => Stack(
                    children: [
                      if (value.keyboard > 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          height: device.keyboardHeight,
                          bottom: -device.keyboardHeight * (1 - value.keyboard),
                          child: _Keyboard(
                            activeKey: value.activeKey,
                            dark: style.brightness == Brightness.dark,
                            bottom: device.safeArea.bottom,
                          ),
                        ),
                      _SystemBars(style: style, device: device, frame: value),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.style, required this.device, required this.frame});

  final DemoStyle style;
  final DemoDevice device;
  final StageFrame frame;

  @override
  Widget build(BuildContext context) {
    final color = frame.lightStatusBar ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final barHeight = device.safeArea.top;
    final onKeyboard = frame.keyboard > 0.5;
    final homeColor = onKeyboard && style.brightness == Brightness.dark ? const Color(0xFFFFFFFF) : color;
    return SizedBox.fromSize(
      size: device.size,
      child: Stack(
        children: [
          if (barHeight > 0)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: barHeight,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24 + device.cornerRadius * 0.4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      style.clock,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: color,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    CustomPaint(size: const Size(52, 13), painter: _StatusIconsPainter(color)),
                  ],
                ),
              ),
            ),
          if (!device.cameraSize.isEmpty)
            Positioned(
              top: device.cameraTop,
              left: (device.size.width - device.cameraSize.width) / 2,
              child: Container(
                width: device.cameraSize.width,
                height: device.cameraSize.height,
                decoration: BoxDecoration(
                  color: const Color(0xFF000000),
                  borderRadius: BorderRadius.circular(device.cameraSize.height / 2),
                ),
              ),
            ),
          if (device.safeArea.bottom > 0)
            Positioned(
              bottom: 8,
              left: device.size.width * 0.33,
              right: device.size.width * 0.33,
              height: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: homeColor.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Keyboard extends StatelessWidget {
  const _Keyboard({required this.activeKey, required this.dark, required this.bottom});

  final String? activeKey;
  final bool dark;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final key = dark ? const Color(0xFF6B6B70) : const Color(0xFFFFFFFF);
    final pressed = dark ? const Color(0xFF9A9AA0) : const Color(0xFFB4BAC4);
    final text = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    Widget cap(String label, {bool wide = false}) {
      final active = activeKey == label || (label == 'space' && activeKey == ' ');
      return Expanded(
        flex: wide ? 6 : 1,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 5.5),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: active ? pressed : key, borderRadius: BorderRadius.circular(5.5)),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: wide ? 15 : 21,
              color: text,
              decoration: TextDecoration.none,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      );
    }

    Widget row(String letters, double side) => Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: Row(children: [for (final letter in letters.split('')) cap(letter)]),
      ),
    );

    return ColoredBox(
      color: dark ? const Color(0xFF2B2B2D) : const Color(0xFFD1D4DA),
      child: Padding(
        padding: EdgeInsets.fromLTRB(3, 8, 3, bottom + 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row('1234567890', 0),
            row('qwertyuiop', 0),
            row('asdfghjkl', 20),
            row('zxcvbnm', 58),
            Expanded(child: Row(children: [cap(','), cap('space', wide: true), cap('.')])),
          ],
        ),
      ),
    );
  }
}

class _StatusIconsPainter extends CustomPainter {
  const _StatusIconsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    for (var i = 0; i < 4; i++) {
      final height = 4.5 + i * 2.6;
      canvas.drawRRect(
        RRect.fromLTRBR(i * 4.6, size.height - height, i * 4.6 + 3, size.height, const Radius.circular(1)),
        fill,
      );
    }
    const left = 25.0;
    final outline = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromLTRBR(left, 0.5, left + 23, size.height - 0.5, const Radius.circular(3.8)),
      outline,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(left + 2, 2.5, left + 21, size.height - 2.5, const Radius.circular(2.2)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(left + 24.5, 4.5, left + 26, size.height - 4.5, const Radius.circular(1)),
      Paint()..color = color.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_StatusIconsPainter old) => old.color != color;
}

class _FingerPainter extends CustomPainter {
  const _FingerPainter(this.frame, this.color, this.radius);

  final StageFrame frame;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final finger = frame.finger;
    if (finger == null || frame.fingerOpacity == 0) return;
    final opacity = frame.fingerOpacity;
    final r = radius * (1 - 0.22 * frame.press);
    canvas.drawCircle(
      finger,
      r,
      Paint()..color = color.withValues(alpha: (0.26 + 0.3 * frame.press) * opacity),
    );
    canvas.drawCircle(
      finger,
      r,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.95 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.12,
    );
  }

  @override
  bool shouldRepaint(_FingerPainter old) => old.frame != frame;
}
