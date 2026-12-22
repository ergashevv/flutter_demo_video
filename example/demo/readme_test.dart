import 'package:flutter/material.dart';
import 'package:flutter_demo_video/flutter_demo_video.dart';
import 'package:pocket/main.dart';

import 'tour_test.dart';

/// The same tour as a GIF, for the README of this package.
void main() {
  demoVideo(
    'README',
    app: () => const PocketApp(),
    script: tour,
    output: '../doc/tour.gif',
    style: const DemoStyle(size: Size(1920, 1080)),
  );
}
