import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

bool _loaded = false;

/// Loads the app's own fonts, and Roboto in place of the system fonts.
///
/// Tests draw every letter as a box unless the fonts are loaded first.
Future<void> loadFonts() async {
  if (_loaded) return;
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  final declared = <String>{};
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final family = entry['family'] as String;
    declared.add(family);
    final loader = FontLoader(family);
    for (final font in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(Uri.decodeFull(font['asset'] as String)));
    }
    await loader.load();
  }

  final folder = _materialFonts();
  if (folder == null) {
    stderr.writeln(
      'flutter_demo_video: Roboto was not found in the Flutter SDK. '
      'Text without a font of its own will appear as boxes.',
    );
  } else {
    final files = folder
        .listSync()
        .whereType<File>()
        .where((file) => RegExp(r'Roboto-\w+\.ttf$').hasMatch(file.path))
        .toList();
    const families = [
      'Roboto',
      '.SF UI Text',
      '.SF UI Display',
      'CupertinoSystemText',
      'CupertinoSystemDisplay',
      '.AppleSystemUIFont',
    ];
    for (final family in families.where((name) => !declared.contains(name))) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(file.readAsBytes().then(ByteData.sublistView));
      }
      await loader.load();
    }
  }
  _loaded = true;
}

/// Finds `material_fonts` by walking up from the engine that runs the test.
Directory? _materialFonts() {
  var folder = File(Platform.resolvedExecutable).parent;
  while (folder.path != folder.parent.path) {
    for (final path in ['material_fonts', 'bin/cache/artifacts/material_fonts']) {
      final candidate = Directory('${folder.path}/$path');
      if (candidate.existsSync()) return candidate;
    }
    folder = folder.parent;
  }
  return null;
}
