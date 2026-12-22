import 'package:flutter/material.dart';
import 'package:flutter_demo_video/flutter_demo_video.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket/main.dart';

void main() => demoVideo('Pocket tour', app: () => const PocketApp(), script: tour);

Future<void> tour(Demo demo) async {
  await demo.caption('Know what you can spend today');
  await demo.wait(const Duration(seconds: 2));

  await demo.caption('Add an expense in seconds');
  await demo.tap(find.text('Add expense'));
  await demo.type(find.widgetWithText(TextField, 'What was it?'), 'Concert ticket');
  await demo.type(find.widgetWithText(TextField, 'Amount'), '18.50');
  await demo.tap(find.widgetWithText(ChoiceChip, 'Fun'));
  await demo.tap(find.text('Save'));

  await demo.caption('Your budget updates at once', detail: 'The chart and the list change with it.');
  await demo.wait(const Duration(seconds: 2));

  await demo.caption('Look back at your week');
  await demo.scrollTo(find.text('Board game'));
  await demo.wait(const Duration(seconds: 1));
}
