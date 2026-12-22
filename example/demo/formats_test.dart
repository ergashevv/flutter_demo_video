import 'package:flutter/material.dart';
import 'package:flutter_demo_video/flutter_demo_video.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket/main.dart';

Future<void> script(Demo demo) async {
  await demo.caption('Add an expense in seconds');
  await demo.tap(find.text('Add expense'));
  await demo.type(find.widgetWithText(TextField, 'What was it?'), 'Taxi');
  await demo.type(find.widgetWithText(TextField, 'Amount'), '7');
  await demo.tap(find.text('Save'));
  await demo.wait();
}

void main() {
  demoVideo(
    'Vertical dark',
    app: () => const PocketApp(),
    script: script,
    device: DemoDevice.androidPhone,
    style: const DemoStyle(
      size: Size(1080, 1920),
      brightness: Brightness.dark,
      background: BoxDecoration(color: Color(0xFF16181D)),
      titleColor: Color(0xFFFFFFFF),
      detailColor: Color(0xFFA9B0BC),
    ),
  );

  demoVideo('Tablet', app: () => const PocketApp(), script: script, device: DemoDevice.tablet);
}
