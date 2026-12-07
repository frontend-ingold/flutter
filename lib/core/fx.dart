import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';

enum Sfx { tap, roll, move, capture, home, win }

/// Sound and haptic feedback. Sounds are synthesized in code (no asset files).
class Fx {
  static final Map<Sfx, AudioPlayer> _players = {};
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    try {
      for (final s in Sfx.values) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setSource(BytesSource(_wavFor(s)));
        _players[s] = p;
      }
      _ready = true;
    } catch (_) {
      // No audio support (e.g. tests): the game stays silent.
    }
  }

  static void play(Sfx s) {
    if (!appState.sound) return;
    final p = _players[s];
    if (p == null) return;
    try {
      p.seek(Duration.zero).then((_) => p.resume()).catchError((_) {});
    } catch (_) {}
  }

  static void tick() {
    if (appState.vibration) HapticFeedback.selectionClick();
  }

  static void thud() {
    if (appState.vibration) HapticFeedback.heavyImpact();
  }

  static void bump() {
    if (appState.vibration) HapticFeedback.mediumImpact();
  }

  // --- tiny synthesizer ------------------------------------------------------

  static const _rate = 22050;

  static Uint8List _wavFor(Sfx s) {
    switch (s) {
      case Sfx.tap:
        return _wav(_tone(900, 900, 40, vol: .35, decay: 6));
      case Sfx.move:
        return _wav(_tone(700, 900, 55, vol: .4, decay: 5));
      case Sfx.roll:
        final rng = Random(7);
        final out = <double>[];
        for (var i = 0; i < 8; i++) {
          out.addAll(_noise(rng, 28, vol: .5));
          out.addAll(List.filled(_rate * 30 ~/ 1000, 0.0));
        }
        return _wav(out);
      case Sfx.capture:
        return _wav(_tone(650, 160, 280, vol: .55, decay: 3));
      case Sfx.home:
        return _wav([
          ..._tone(660, 660, 90, vol: .45, decay: 3),
          ..._tone(880, 880, 130, vol: .45, decay: 3),
        ]);
      case Sfx.win:
        return _wav([
          ..._tone(523, 523, 120, vol: .45, decay: 2),
          ..._tone(659, 659, 120, vol: .45, decay: 2),
          ..._tone(784, 784, 120, vol: .45, decay: 2),
          ..._tone(1047, 1047, 380, vol: .5, decay: 2.5),
        ]);
    }
  }

  static List<double> _tone(double f0, double f1, int ms,
      {double vol = .5, double decay = 3}) {
    final n = _rate * ms ~/ 1000;
    final out = List<double>.filled(n, 0);
    var phase = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / n;
      final f = f0 + (f1 - f0) * t;
      phase += 2 * pi * f / _rate;
      final attack = min(1.0, i / 80);
      out[i] = sin(phase) * vol * exp(-decay * t) * attack;
    }
    return out;
  }

  static List<double> _noise(Random rng, int ms, {double vol = .5}) {
    final n = _rate * ms ~/ 1000;
    return List.generate(
        n, (i) => (rng.nextDouble() * 2 - 1) * vol * exp(-6 * i / n));
  }

  static Uint8List _wav(List<double> samples) {
    final n = samples.length;
    final d = ByteData(44 + n * 2);
    void str(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        d.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    d.setUint32(4, 36 + n * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    d.setUint32(16, 16, Endian.little);
    d.setUint16(20, 1, Endian.little);
    d.setUint16(22, 1, Endian.little);
    d.setUint32(24, _rate, Endian.little);
    d.setUint32(28, _rate * 2, Endian.little);
    d.setUint16(32, 2, Endian.little);
    d.setUint16(34, 16, Endian.little);
    str(36, 'data');
    d.setUint32(40, n * 2, Endian.little);
    for (var i = 0; i < n; i++) {
      d.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).toInt(),
          Endian.little);
    }
    return d.buffer.asUint8List();
  }
}
