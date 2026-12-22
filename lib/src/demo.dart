import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta/meta.dart';

import 'encoder.dart';
import 'fonts.dart';
import 'stage.dart';
import 'style.dart';

/// A step of the script that could not be performed.
class DemoError extends Error {
  DemoError(this.message);

  final String message;

  @override
  String toString() => 'DemoError: $message';
}

/// Runs [script] against [app] and writes a video.
///
/// Put the call in the `main` function of a file such as `demo/tour_test.dart`
/// and run `flutter test demo/tour_test.dart`. The video is written to
/// [output], which ends in `.mp4` or `.gif`. The default is
/// `build/demo/<name>.mp4`.
///
/// Use [setUp] to prepare fake data. It runs in real time, before the first frame.
@isTest
void demoVideo(
  String name, {
  required Widget Function() app,
  required Future<void> Function(Demo demo) script,
  String? output,
  DemoStyle style = const DemoStyle(),
  DemoDevice device = DemoDevice.phone,
  Future<void> Function()? setUp,
}) {
  testWidgets(name, timeout: Timeout.none, (tester) async {
    final slug = name.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '_');
    await recordDemo(
      tester,
      app: app,
      script: script,
      output: output ?? 'build/demo/$slug.mp4',
      style: style,
      device: device,
      setUp: setUp,
    );
  });
}

/// Does the work of [demoVideo] inside a test that you already have.
Future<File> recordDemo(
  WidgetTester tester, {
  required Widget Function() app,
  required Future<void> Function(Demo demo) script,
  required String output,
  DemoStyle style = const DemoStyle(),
  DemoDevice device = DemoDevice.phone,
  Future<void> Function()? setUp,
}) async {
  final size = style.size;
  if (size.width % 2 != 0 || size.height % 2 != 0) {
    throw ArgumentError.value(size, 'style.size', 'both numbers must be even');
  }

  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  if (style.locale case final locale?) {
    tester.platformDispatcher
      ..localeTestValue = locale
      ..localesTestValue = [locale];
  }
  tester.platformDispatcher.platformBrightnessTestValue = style.brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final shadows = debugDisableShadows;
  final banner = WidgetsApp.debugAllowBannerOverride;
  debugDisableShadows = false;
  debugDefaultTargetPlatformOverride = device.platform;
  WidgetsApp.debugAllowBannerOverride = false;

  VideoEncoder? encoder;
  try {
    await _real(tester, () async {
      await loadFonts();
      await setUp?.call();
    });
    final video = await _real<VideoEncoder>(
      tester,
      () => VideoEncoder.start(
        output: output,
        width: size.width.toInt(),
        height: size.height.toInt(),
        fps: style.fps,
      ),
    );
    encoder = video;
    final demo = Demo._(tester, style, device, video);
    await demo._open(app());
    await script(demo);
    await demo._close();
    final file = await _real(tester, video.finish);
    encoder = null;
    debugPrint('Video: ${file.path} (${(demo._frames / style.fps).toStringAsFixed(1)} s)');
    return file;
  } finally {
    if (encoder case final unfinished?) await tester.runAsync(unfinished.cancel);
    // Let the app cancel its timers, and let short ones run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
    debugDisableShadows = shadows;
    debugDefaultTargetPlatformOverride = null;
    WidgetsApp.debugAllowBannerOverride = banner;
  }
}

/// Runs real asynchronous work and passes on its error.
Future<T> _real<T>(WidgetTester tester, Future<T> Function() work) async {
  Object? error;
  StackTrace? trace;
  final result = await tester.runAsync<(T,)?>(() async {
    try {
      return (await work(),);
    } on Object catch (e, s) {
      error = e;
      trace = s;
      return null;
    }
  });
  if (error != null) Error.throwWithStackTrace(error!, trace!);
  return result!.$1;
}

/// The actions of a script. Each one takes time in the video.
class Demo {
  Demo._(this.tester, this._style, this._device, this._encoder);

  /// The tester behind the demo, for anything that this class does not offer.
  /// What you do with it directly is not filmed.
  final WidgetTester tester;

  final DemoStyle _style;
  final DemoDevice _device;
  final VideoEncoder _encoder;

  static const _fade = Duration(milliseconds: 260);

  final _stageKey = GlobalKey();
  final _appKey = GlobalKey();
  final _frame = ValueNotifier<StageFrame>(emptyFrame);

  int _frames = 0;
  int _drawn = 0;
  int _lastDrawn = -1;
  Uint8List? _pixels;

  String _title = '';
  String? _detail;
  double _caption = 0;
  double _captionTarget = 0;
  Offset? _finger;
  double _fingerOpacity = 0;
  double _fingerTarget = 0;
  bool _pressed = false;
  double _press = 0;
  double _keyboard = 0;
  String? _activeKey;

  Duration get _now => Duration(microseconds: _frames * Duration.microsecondsPerSecond ~/ _style.fps);

  /// Lets the video run, for example so that people can read the screen.
  Future<void> wait([Duration duration = const Duration(seconds: 1)]) async {
    final count = math.max(
      1,
      (duration.inMicroseconds * _style.fps / Duration.microsecondsPerSecond).round(),
    );
    for (var i = 0; i < count; i++) {
      await _next();
    }
  }

  /// Shows a caption until the next one. An empty [title] removes it.
  Future<void> caption(String title, {String? detail}) async {
    if (_caption > 0) {
      _captionTarget = 0;
      await wait(_fade);
    }
    _title = title;
    _detail = detail;
    _captionTarget = title.isEmpty ? 0 : 1;
    await wait(_fade);
  }

  /// Taps the widget that [finder] finds.
  Future<void> tap(Finder finder, {Duration after = const Duration(milliseconds: 700)}) =>
      _touch(finder, const Duration(milliseconds: 110), after);

  /// Presses the widget and holds it.
  Future<void> longPress(Finder finder, {Duration after = const Duration(milliseconds: 700)}) =>
      _touch(finder, const Duration(milliseconds: 750), after);

  /// Taps a text field and types [text] one letter at a time.
  ///
  /// The text replaces what the field contained before.
  Future<void> type(
    Finder finder,
    String text, {
    Duration perLetter = const Duration(milliseconds: 85),
    Duration after = const Duration(milliseconds: 500),
  }) async {
    await tap(finder, after: const Duration(milliseconds: 450));
    if (!tester.testTextInput.hasAnyClients) {
      throw DemoError('Nothing accepts text after a tap on ${finder.describeMatch(Plurality.one)}.');
    }
    var typed = '';
    for (final letter in text.characters) {
      typed += letter;
      _activeKey = letter.toLowerCase();
      tester.testTextInput.enterText(typed);
      await wait(perLetter * 0.6);
      _activeKey = null;
      await wait(perLetter * 0.4);
    }
    await wait(after);
  }

  /// Presses the action key of the keyboard, for example "done" or "search".
  Future<void> submit([TextInputAction action = TextInputAction.done]) async {
    await tester.testTextInput.receiveAction(action);
    await wait(const Duration(milliseconds: 700));
  }

  /// Drags the widget by [offset], in the app's own pixels.
  ///
  /// `Offset(0, -300)` moves the finger up, which scrolls a list down.
  Future<void> drag(
    Finder finder,
    Offset offset, {
    Duration duration = const Duration(milliseconds: 550),
    Duration after = const Duration(milliseconds: 700),
  }) async {
    final start = _target(finder);
    final scale = _appBox.localToGlobal(const Offset(1, 0)).dx - _appBox.localToGlobal(Offset.zero).dx;
    await _pointAt(start);
    final gesture = await tester.createGesture();
    await gesture.down(start, timeStamp: _now);
    _pressed = true;
    await wait(const Duration(milliseconds: 90));
    final steps = math.max(
      2,
      (duration.inMicroseconds * _style.fps / Duration.microsecondsPerSecond).round(),
    );
    for (var i = 1; i <= steps; i++) {
      final position = start + offset * scale * Curves.easeInOut.transform(i / steps);
      await gesture.moveTo(position, timeStamp: _now);
      _finger = position;
      await _next();
    }
    await gesture.up(timeStamp: _now);
    await _lift(after);
  }

  /// Scrolls until [finder] finds a widget that can be tapped.
  ///
  /// Give [within] when the screen has more than one scroll view.
  Future<void> scrollTo(Finder finder, {Finder? within, bool up = false}) async {
    final view = within ?? find.byType(Scrollable).first;
    for (var i = 0; i < 30; i++) {
      if (_inApp(finder).hitTestable().evaluate().isNotEmpty) return;
      final height = tester.getSize(_inApp(view)).height;
      await drag(view, Offset(0, height * (up ? 0.45 : -0.45)), after: const Duration(milliseconds: 350));
    }
    throw DemoError('Scrolled 30 times without reaching ${finder.describeMatch(Plurality.one)}.');
  }

  RenderBox get _appBox => _appKey.currentContext!.findRenderObject()! as RenderBox;

  /// Captions and the drawn keyboard contain text too, so search only in the app.
  Finder _inApp(Finder finder) => find.descendant(of: find.byKey(_appKey), matching: finder);

  Offset _target(Finder finder) {
    final found = _inApp(finder);
    final count = found.evaluate().length;
    final second = (_frames / _style.fps).toStringAsFixed(1);
    if (count != 1) {
      throw DemoError(
        'At $second s the script needs ${finder.describeMatch(Plurality.one)}, but the app shows $count. '
        '${count == 0 ? 'Wait longer or scroll to it first.' : 'Add .first or use a more exact finder.'}',
      );
    }
    if (found.hitTestable().evaluate().isEmpty) {
      throw DemoError(
        'At $second s ${finder.describeMatch(Plurality.one)} cannot be touched: '
        'it is off the screen, disabled or covered.',
      );
    }
    return tester.getCenter(found);
  }

  Future<void> _touch(Finder finder, Duration hold, Duration after) async {
    await _pointAt(_target(finder));
    // The widget may have moved while the finger was on its way.
    _finger = _target(finder);
    final gesture = await tester.createGesture();
    await gesture.down(_finger!, timeStamp: _now);
    _pressed = true;
    await wait(hold);
    await gesture.up(timeStamp: _now);
    await _lift(after);
  }

  Future<void> _pointAt(Offset position) async {
    final from = _finger;
    _fingerTarget = 1;
    if (from == null || _fingerOpacity == 0) {
      _finger = position;
      await wait(const Duration(milliseconds: 300));
      return;
    }
    final steps = (_style.fps * 0.35).round();
    for (var i = 1; i <= steps; i++) {
      _finger = Offset.lerp(from, position, Curves.easeInOut.transform(i / steps));
      await _next();
    }
  }

  Future<void> _lift(Duration after) async {
    _pressed = false;
    await wait(const Duration(milliseconds: 160));
    _fingerTarget = 0;
    await wait(after);
  }

  Future<void> _open(Widget app) async {
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _drawn++);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _stageKey,
        child: Stage(style: _style, device: _device, frame: _frame, appKey: _appKey, app: app),
      ),
    );
    // Images and other assets load in real time. Let them arrive before filming.
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 50));
      _checkApp();
    }
  }

  /// Stops at the first error, so that a broken screen never ends up in a video.
  void _checkApp() {
    final error = tester.takeException();
    if (error == null) return;
    final second = (_frames / _style.fps).toStringAsFixed(1);
    throw DemoError('At $second s the app reported an error: $error');
  }

  Future<void> _close() async {
    if (_frames == 0) throw DemoError('The script is empty.');
    _fingerTarget = 0;
    await wait(const Duration(milliseconds: 500));
  }

  double _approach(double value, double target, Duration duration) {
    final step = Duration.microsecondsPerSecond / _style.fps / duration.inMicroseconds;
    return target > value ? math.min(target, value + step) : math.max(target, value - step);
  }

  /// Moves everything forward by one frame and films it.
  Future<void> _next() async {
    _caption = _approach(_caption, _captionTarget, _fade);
    _fingerOpacity = _approach(_fingerOpacity, _fingerTarget, const Duration(milliseconds: 180));
    _press = _approach(_press, _pressed ? 1 : 0, const Duration(milliseconds: 100));
    _keyboard = _approach(
      _keyboard,
      tester.testTextInput.isVisible ? 1 : 0,
      const Duration(milliseconds: 280),
    );
    _frame.value = (
      title: _title,
      detail: _detail,
      captionOpacity: Curves.easeInOut.transform(_caption),
      finger: _finger,
      fingerOpacity: _fingerOpacity,
      press: _press,
      keyboard: Curves.easeOutCubic.transform(_keyboard),
      activeKey: _activeKey,
      lightStatusBar: _lightStatusBar(),
    );
    final previous = _now;
    _frames++;
    await tester.pump(_now - previous);
    _checkApp();
    await _real(tester, () async {
      if (_pixels == null || _drawn != _lastDrawn) {
        final boundary = _stageKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        _pixels = data!.buffer.asUint8List();
        _lastDrawn = _drawn;
      }
      await _encoder.add(_pixels!);
    });
  }

  /// Whether the app asks for white status bar icons, as an [AppBar] does.
  bool _lightStatusBar() {
    final fallback = _style.brightness == Brightness.dark;
    if (_frames == 0) return fallback;
    // ignore: invalid_use_of_protected_member
    final layer = (_appBox as RenderRepaintBoundary).debugLayer as OffsetLayer?;
    final overlay = layer?.find<SystemUiOverlayStyle>(layer.offset + Offset(_device.size.width / 2, 10));
    if (overlay?.statusBarIconBrightness case final icons?) return icons == Brightness.light;
    if (overlay?.statusBarBrightness case final bar?) return bar == Brightness.dark;
    return fallback;
  }
}
