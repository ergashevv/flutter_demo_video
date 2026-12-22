import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Sends raw frames to ffmpeg. The output appears only when it is complete.
class VideoEncoder {
  VideoEncoder._(this._process, this._errors, this._output, this._partial);

  final Process _process;
  final Future<String> _errors;
  final File _output;
  final File _partial;

  static Future<VideoEncoder> start({
    required String output,
    required int width,
    required int height,
    required int fps,
  }) async {
    final file = File(output).absolute;
    final dot = file.path.lastIndexOf('.');
    final extension = dot < 0 ? '' : file.path.substring(dot).toLowerCase();
    if (extension != '.mp4' && extension != '.gif') {
      throw ArgumentError.value(output, 'output', 'must end in .mp4 or .gif');
    }
    await file.parent.create(recursive: true);
    final partial = File('${file.path.substring(0, dot)}.partial$extension');
    final arguments = [
      ...['-hide_banner', '-loglevel', 'error', '-y'],
      ...['-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${width}x$height', '-r', '$fps', '-i', 'pipe:0'],
      if (extension == '.gif') ...[
        '-filter_complex',
        "[0:v]fps=20,scale='min(960,iw)':-2:flags=lanczos,split[a][b];"
            '[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4',
      ] else ...[
        // Some apps turn a video without a sound track into a GIF.
        ...['-f', 'lavfi', '-i', 'anullsrc=channel_layout=stereo:sample_rate=48000', '-shortest'],
        ...['-vf', 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p'],
        ...['-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-c:a', 'aac'],
        ...['-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709'],
        ...['-movflags', '+faststart'],
      ],
      partial.path,
    ];
    final Process process;
    try {
      process = await Process.start('ffmpeg', arguments);
    } on ProcessException {
      throw StateError('ffmpeg was not found. Install it (for example "brew install ffmpeg") and try again.');
    }
    process.stdin.done.ignore();
    process.stdout.drain<void>().ignore();
    return VideoEncoder._(process, process.stderr.transform(utf8.decoder).join(), file, partial);
  }

  Future<void> add(Uint8List frame) async {
    try {
      _process.stdin.add(frame);
      await _process.stdin.flush();
    } on Object {
      throw StateError('ffmpeg stopped: ${(await _errors).trim()}');
    }
  }

  Future<File> finish() async {
    await _process.stdin.close();
    final code = await _process.exitCode;
    if (code != 0) throw StateError('ffmpeg failed with code $code: ${(await _errors).trim()}');
    return _partial.rename(_output.path);
  }

  Future<void> cancel() async {
    // ffmpeg ignores a polite request while it waits for the next frame.
    _process.kill(ProcessSignal.sigkill);
    await _process.exitCode;
    if (_partial.existsSync()) await _partial.delete();
  }
}
