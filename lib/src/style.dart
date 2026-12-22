// Flutter 3.32 does not export Brightness from widgets.dart.
// ignore: unnecessary_import
import 'dart:ui' show Brightness;

import 'package:flutter/widgets.dart';

/// The phone or tablet that the app is shown on. Sizes are in logical pixels.
class DemoDevice {
  const DemoDevice({
    required this.size,
    this.safeArea = EdgeInsets.zero,
    this.cornerRadius = 0,
    this.bezel = 12,
    this.cameraSize = Size.zero,
    this.cameraTop = 0,
    this.keyboardHeight = 300,
    this.platform = TargetPlatform.iOS,
  });

  /// A modern phone with a pill-shaped camera area, running iOS.
  static const phone = DemoDevice(
    size: Size(393, 852),
    safeArea: EdgeInsets.only(top: 59, bottom: 34),
    cornerRadius: 55,
    cameraSize: Size(122, 35),
    cameraTop: 12,
  );

  /// A modern phone with a small round camera, running Android.
  static const androidPhone = DemoDevice(
    size: Size(412, 892),
    safeArea: EdgeInsets.only(top: 48, bottom: 24),
    cornerRadius: 40,
    cameraSize: Size(24, 24),
    cameraTop: 14,
    platform: TargetPlatform.android,
  );

  /// A tablet in portrait orientation, running iOS.
  static const tablet = DemoDevice(
    size: Size(834, 1194),
    safeArea: EdgeInsets.only(top: 32, bottom: 20),
    cornerRadius: 30,
    bezel: 22,
    keyboardHeight: 340,
  );

  final Size size;
  final EdgeInsets safeArea;
  final double cornerRadius;
  final double bezel;
  final Size cameraSize;
  final double cameraTop;
  final double keyboardHeight;
  final TargetPlatform platform;
}

/// How the video looks.
class DemoStyle {
  const DemoStyle({
    this.size = const Size(1920, 1080),
    this.fps = 30,
    this.background = const BoxDecoration(color: Color(0xFFF1F2F4)),
    this.titleColor = const Color(0xFF15171A),
    this.detailColor = const Color(0xFF5C636E),
    this.fontFamily = 'Roboto',
    this.touchColor = const Color(0xFF2F6BFF),
    this.brightness = Brightness.light,
    this.locale,
    this.clock = '9:41',
  });

  /// The size of the video in pixels. Both numbers must be even.
  ///
  /// In a wide video the caption stands beside the device. In a tall one it
  /// stands above it.
  final Size size;
  final int fps;
  final Decoration background;
  final Color titleColor;
  final Color detailColor;

  /// The caption font. Any font declared in your `pubspec.yaml` works.
  final String fontFamily;

  /// The colour of the dot that shows where the finger is.
  final Color touchColor;

  /// The light or dark mode that the app sees.
  final Brightness brightness;

  /// The language that the app sees. Leave it out for the test default, `en_US`.
  final Locale? locale;

  /// The time in the status bar.
  final String clock;
}
