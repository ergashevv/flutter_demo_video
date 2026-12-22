# Flutter Demo Video

Turn a short script into a polished demo video of your Flutter app. You need no simulator, screen recording or video editor.

![A phone shows a spending app. A finger adds an expense, and the budget and chart update.](doc/tour.gif)

This whole video comes from one script and one command:

```dart
demoVideo(
  'Pocket tour',
  app: () => const PocketApp(),
  script: (demo) async {
    await demo.caption('Know what you can spend today');
    await demo.wait(const Duration(seconds: 2));

    await demo.caption('Add an expense in seconds');
    await demo.tap(find.text('Add expense'));
    await demo.type(find.widgetWithText(TextField, 'What was it?'), 'Concert ticket');
    await demo.type(find.widgetWithText(TextField, 'Amount'), '18.50');
    await demo.tap(find.widgetWithText(ChoiceChip, 'Fun'));
    await demo.tap(find.text('Save'));
  },
);
```

When your app changes, run the command again and you have a new video.

## Get started

1. Install [ffmpeg](https://ffmpeg.org/download.html), for example with `brew install ffmpeg` or `sudo apt install ffmpeg`.

2. Add the package to the `dev_dependencies` in your `pubspec.yaml`:

   ```yaml
   dev_dependencies:
     flutter_test:
       sdk: flutter
     flutter_demo_video:
       git: https://github.com/ergashevv/flutter_demo_video.git
   ```

3. Create `demo/tour_test.dart`:

   ```dart
   import 'package:flutter_demo_video/flutter_demo_video.dart';
   import 'package:flutter_test/flutter_test.dart';
   import 'package:my_app/main.dart';

   void main() {
     demoVideo(
       'My app',
       app: () => const MyApp(),
       script: (demo) async {
         await demo.caption('Say what people see here');
         await demo.wait(const Duration(seconds: 2));
         await demo.tap(find.text('Start'));
       },
     );
   }
   ```

4. Run it:

   ```bash
   flutter test demo/tour_test.dart
   ```

The video is saved as `build/demo/my_app.mp4`. The [example](example) folder has a complete app and script.

## What a script can do

| Action | What people see |
| --- | --- |
| `caption('Title', detail: 'More')` | A new caption. An empty title removes it. |
| `wait(Duration(seconds: 2))` | The app keeps running. |
| `tap(finder)` | A finger moves to the widget and taps it. |
| `longPress(finder)` | A finger presses and holds. |
| `type(finder, 'text')` | A keyboard opens and the text appears letter by letter. |
| `submit()` | The action key of the keyboard is pressed. |
| `drag(finder, Offset(0, -300))` | A finger drags or swipes. |
| `scrollTo(finder)` | A finger scrolls until the widget can be tapped. |

Finders are the ones you know from widget tests, such as `find.text`, `find.byKey` and `find.byIcon`.

If a step cannot be done, no video is written. The error tells you the second and the reason, for example `At 4.2 s the script needs exactly one widget with text "Save", but the app shows 0.`

## Choose the look

```dart
demoVideo(
  'Vertical dark',
  app: () => const MyApp(),
  script: script,
  output: 'marketing/vertical.mp4',
  device: DemoDevice.androidPhone,
  style: const DemoStyle(
    size: Size(1080, 1920),
    brightness: Brightness.dark,
    background: BoxDecoration(color: Color(0xFF16181D)),
    titleColor: Color(0xFFFFFFFF),
  ),
);
```

- **Format:** the end of `output` decides. Use `.mp4` for video and `.gif` for a README.
- **Size:** a wide video puts the caption beside the device, and a tall one puts it above.
- **Device:** `phone`, `androidPhone`, `tablet`, or your own `DemoDevice`.
- **Language:** set `locale` and run the same script once for each language.
- **Caption font:** set `fontFamily` to any font in your `pubspec.yaml`.

## Good to know

The app runs in Flutter's test engine, where time is simulated. A slow computer therefore gives the same smooth video. It also brings some limits:

- **No native parts.** Maps, web views, camera previews, share sheets and permission dialogs cannot appear. Plugins need fakes, as in any widget test.
- **No network.** Requests fail with code 400. Give the app fake data, and use `setUp` to prepare it.
- **System fonts become Roboto.** Apple's fonts are not part of Flutter. Fonts that your app includes look right.
- **The keyboard is a drawing** with Latin letters. The typed text itself can be in any script that your fonts support.
- **Status bar icons are black** unless the app is dark or sets a `SystemUiOverlayStyle`, as `AppBar` does.
- **For App Store previews, check Apple's rules first.** Apple asks for footage of the app itself in exact sizes. The framed videos from this package are meant for websites, social media, READMEs and clients.

Already have a widget test? Call `recordDemo(tester, ...)` inside it.

## Contributing

Run `flutter test`, `dart analyze` and `dart format .` before you open a pull request. The tests need ffmpeg.

## License

[MIT](LICENSE)
