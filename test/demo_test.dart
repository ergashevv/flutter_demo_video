import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_demo_video/flutter_demo_video.dart';
import 'package:flutter_test/flutter_test.dart';

const small = DemoStyle(size: Size(480, 270), fps: 20);

class TestApp extends StatefulWidget {
  const TestApp({super.key, this.image});

  final Uint8List? image;

  @override
  State<TestApp> createState() => _TestAppState();
}

class _TestAppState extends State<TestApp> {
  int taps = 0;
  int holds = 0;
  String submitted = '';

  @override
  Widget build(BuildContext context) => MaterialApp(
    supportedLocales: const [Locale('en', 'US'), Locale('en', 'GB')],
    home: Scaffold(
      appBar: AppBar(title: Text('taps $taps holds $holds'), systemOverlayStyle: SystemUiOverlayStyle.light),
      body: ListView(
        children: [
          TextButton(
            onPressed: () => setState(() => taps++),
            onLongPress: () => setState(() => holds++),
            child: const Text('Press'),
          ),
          TextField(onSubmitted: (value) => setState(() => submitted = value)),
          Text('sent $submitted'),
          Text('keyboard ${MediaQuery.viewInsetsOf(context).bottom.round()}'),
          Builder(
            builder: (context) =>
                Text('${MediaQuery.sizeOf(context).width} ${Theme.of(context).platform.name}'),
          ),
          Builder(
            builder: (context) =>
                Text('${MediaQuery.platformBrightnessOf(context).name} ${Localizations.localeOf(context)}'),
          ),
          if (widget.image case final image? when taps > 0)
            Image.memory(image, height: 300, fit: BoxFit.fill),
          for (var i = 0; i < 40; i++) ListTile(title: Text('Row $i'), onTap: () {}),
        ],
      ),
    ),
  );
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('demo_video_test'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<File> record(
    WidgetTester tester,
    Future<void> Function(Demo demo) script, {
    String name = 'video.mp4',
    DemoStyle style = small,
    DemoDevice device = DemoDevice.phone,
    Widget app = const TestApp(),
  }) => recordDemo(
    tester,
    app: () => app,
    script: script,
    output: '${folder.path}/$name',
    style: style,
    device: device,
  );

  Map<String, dynamic> probe(File file) {
    final result = Process.runSync('ffprobe', [
      ...['-v', 'error', '-count_frames', '-show_streams', '-of', 'json', file.path],
    ]);
    return json.decode(result.stdout as String) as Map<String, dynamic>;
  }

  List<int> pixel(File file, String at, int x, int y) =>
      Process.runSync('ffmpeg', [
            ...['-v', 'error', '-ss', at, '-i', file.path, '-frames:v', '1'],
            ...['-vf', 'crop=2:2:$x:$y,scale=1:1', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
          ], stdoutEncoding: null).stdout
          as List<int>;

  testWidgets('writes an mp4 with the right size, length and a sound track', (tester) async {
    final file = await record(tester, (demo) => demo.wait(const Duration(seconds: 2)));
    final streams = (probe(file)['streams'] as List).cast<Map<String, dynamic>>();
    expect(streams.map((s) => s['codec_name']), ['h264', 'aac']);
    expect([streams[0]['width'], streams[0]['height'], streams[0]['pix_fmt']], [480, 270, 'yuv420p']);
    expect(streams[0]['r_frame_rate'], '20/1');
    expect(streams[0]['nb_read_frames'], '50'); // 2 s and the 0.5 s ending
    expect(folder.listSync(), hasLength(1));
  });

  testWidgets('writes a gif', (tester) async {
    final file = await record(tester, (demo) => demo.wait(), name: 'video.gif');
    expect(((probe(file)['streams'] as List).first as Map)['codec_name'], 'gif');
  });

  testWidgets('taps, holds, types and submits like a person', (tester) async {
    await record(tester, (demo) async {
      await demo.tap(find.text('Press'));
      expect(find.text('taps 1 holds 0'), findsOneWidget);
      await demo.longPress(find.text('Press'));
      expect(find.text('taps 1 holds 1'), findsOneWidget);
      await demo.type(find.byType(TextField), 'Salom 👋🏽');
      expect(find.text('keyboard 300'), findsOneWidget);
      await demo.submit();
      expect(find.text('sent Salom 👋🏽'), findsOneWidget);
      expect(find.text('keyboard 0'), findsOneWidget);
    });
  });

  testWidgets('scrolls to a widget and back', (tester) async {
    await record(tester, (demo) async {
      await demo.scrollTo(find.text('Row 30'));
      await demo.tap(find.text('Row 30'));
      await demo.scrollTo(find.text('Press'), up: true);
      await demo.tap(find.text('Press'));
      expect(find.text('taps 1 holds 0'), findsOneWidget);
    });
  });

  testWidgets('drags by the distance in app pixels', (tester) async {
    await record(tester, (demo) async {
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      await demo.drag(find.text('Row 2'), const Offset(0, -200), duration: const Duration(seconds: 2));
      // As on a real phone, the first few pixels only start the drag.
      expect(list.position.pixels, inInclusiveRange(200 - kTouchSlop - 12, 200 - kTouchSlop));
    });
  });

  testWidgets('the app sees the chosen device, mode and language', (tester) async {
    await record(
      tester,
      (demo) async {
        await demo.wait();
        expect(find.text('412.0 android'), findsOneWidget);
        expect(find.text('dark en_GB'), findsOneWidget);
      },
      device: DemoDevice.androidPhone,
      style: const DemoStyle(
        size: Size(480, 270),
        fps: 20,
        brightness: Brightness.dark,
        locale: Locale('en', 'GB'),
      ),
    );
  });

  testWidgets('captions are not mistaken for widgets of the app', (tester) async {
    await record(tester, (demo) async {
      await demo.caption('Press');
      await demo.tap(find.text('Press'));
      expect(find.text('taps 1 holds 0'), findsOneWidget);
    });
  });

  testWidgets('images that appear later are filmed', (tester) async {
    final png = Process.runSync('ffmpeg', [
      ...['-v', 'error', '-f', 'lavfi', '-i', 'color=red:s=8x8', '-frames:v', '1'],
      ...['-f', 'image2pipe', '-c:v', 'png', '-'],
    ], stdoutEncoding: null).stdout;
    const style = DemoStyle(size: Size(400, 800), fps: 20);
    final file = await record(
      tester,
      (demo) async {
        await demo.tap(find.text('Press'));
        await demo.wait();
      },
      style: style,
      app: TestApp(image: Uint8List.fromList(png as List<int>)),
    );
    final [red, green, blue] = pixel(file, '1.9', 200, 480);
    expect(red, greaterThan(200));
    expect(green + blue, lessThan(100));
  });

  testWidgets('the same script gives the same video', (tester) async {
    Future<void> script(Demo demo) async {
      await demo.caption('Hello', detail: 'Again');
      await demo.tap(find.text('Press'));
      await demo.type(find.byType(TextField), 'abc');
    }

    String hash(File file) =>
        Process.runSync('ffmpeg', ['-v', 'error', '-i', file.path, '-map', '0:v', '-f', 'md5', '-']).stdout
            as String;

    final first = await record(tester, script, name: 'a.mp4');
    final second = await record(tester, script, name: 'b.mp4');
    expect(hash(first), startsWith('MD5='));
    expect(hash(second), hash(first));
  });

  group('explains what is wrong:', () {
    Future<void> fails(WidgetTester tester, Future<void> Function(Demo demo) script, String message) async {
      Object? error;
      try {
        await record(tester, script);
      } on Object catch (e) {
        error = e;
      }
      expect(error.toString(), contains(message));
      expect(folder.listSync(), isEmpty, reason: 'no half-finished file may stay');
    }

    testWidgets('missing widget', (t) => fails(t, (d) => d.tap(find.text('Nope')), 'the app shows 0'));
    testWidgets('several widgets', (t) => fails(t, (d) => d.tap(find.byType(ListTile)), 'Add .first'));
    testWidgets(
      'no text field',
      (t) => fails(t, (d) => d.type(find.text('Press'), 'a'), 'Nothing accepts text'),
    );
    testWidgets('empty script', (t) => fails(t, (d) async {}, 'The script is empty'));
    testWidgets('error in the script', (t) => fails(t, (d) => throw StateError('mine'), 'mine'));

    testWidgets('error in the app', (tester) async {
      final app = MaterialApp(home: Builder(builder: (_) => throw StateError('broken screen')));
      await expectLater(
        record(tester, (demo) => demo.wait(), app: app),
        throwsA(isA<DemoError>().having((e) => e.message, 'message', contains('broken screen'))),
      );
      expect(folder.listSync(), isEmpty);
    });

    testWidgets('wrong file type', (tester) async {
      await expectLater(record(tester, (d) => d.wait(), name: 'video.avi'), throwsArgumentError);
    });
    testWidgets('odd size', (tester) async {
      await expectLater(
        record(tester, (d) => d.wait(), style: const DemoStyle(size: Size(481, 270))),
        throwsArgumentError,
      );
    });
  });
}
