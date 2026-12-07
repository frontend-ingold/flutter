import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/services.dart';

import 'app_state.dart';

enum Sfx {
  tap,
  roll,
  move,
  capture,
  home,
  win,
  coin, // reward / purchase
  levelUp, // level-up, promotion, achievement
  snake, // bitten by a snake
  ladder, // climbed a ladder
  error, // not enough coins, can't do that
  warn, // last seconds of a turn
  turn, // it is your turn
  six, // rolled a six
}

/// Sound and haptic feedback. Sounds are synthesized in code (no asset files).
class Fx {
  static final Map<Sfx, AudioPlayer> _players = {};
  static bool _ready = false;

  static bool _initializing = false;

  static Future<void> init() async {
    if (_ready || _initializing) return;
    _initializing = true;
    try {
      await _load();
    } finally {
      _initializing = false;
    }
  }

  static Future<void> _load() async {
    // Short effects on top of the game: no audio focus (so the player's own
    // music is not paused) and "game" usage.
    final ctx = AudioContext(
      android: const AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
    );
    // Each sound is loaded on its own, so one failure cannot silence the rest.
    // (Android's low-latency mode cannot play in-memory sounds, so the normal
    // media player is used.)
    for (final s in Sfx.values) {
      if (_players.containsKey(s)) continue;
      try {
        final p = AudioPlayer();
        await p.setAudioContext(ctx);
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setSource(BytesSource(_wavFor(s), mimeType: 'audio/wav'));
        _players[s] = p;
      } catch (e) {
        debugPrint('Fx: could not load sound $s: $e');
      }
    }
    _ready = _players.length == Sfx.values.length;
  }

  static void play(Sfx s) {
    if (!appState.sound) return;
    final p = _players[s];
    if (p == null) {
      // Not loaded (yet): try again in the background for next time.
      if (!_ready) init();
      return;
    }
    try {
      p.seek(Duration.zero).then((_) => p.resume()).catchError((_) {});
    } catch (_) {}
  }

  /// Button / tab press: a soft click.
  static void tap() {
    play(Sfx.tap);
    if (appState.vibration) HapticFeedback.lightImpact();
  }

  /// Reward collected, purchase done: two quick pulses.
  static void success() {
    if (!appState.vibration) return;
    HapticFeedback.mediumImpact();
    Future<void>.delayed(const Duration(milliseconds: 110), () {
      if (appState.vibration) HapticFeedback.lightImpact();
    });
  }

  /// Refused action: a firm double buzz.
  static void error() {
    play(Sfx.error);
    if (!appState.vibration) return;
    HapticFeedback.heavyImpact();
    Future<void>.delayed(const Duration(milliseconds: 140), () {
      if (appState.vibration) HapticFeedback.heavyImpact();
    });
  }

  /// Coins / gems received.
  static void reward() {
    play(Sfx.coin);
    success();
  }

  /// Big moment: level-up, promotion, achievement.
  static void celebrate() {
    play(Sfx.levelUp);
    if (!appState.vibration) return;
    HapticFeedback.heavyImpact();
    Future<void>.delayed(const Duration(milliseconds: 160), () {
      if (appState.vibration) HapticFeedback.mediumImpact();
    });
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (appState.vibration) HapticFeedback.lightImpact();
    });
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

  @visibleForTesting
  static Uint8List wavFor(Sfx s) => _wavFor(s);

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
      case Sfx.coin:
        return _wav([
          ..._tone(1319, 1319, 55, vol: .4, decay: 1.5),
          ..._tone(1760, 1760, 190, vol: .4, decay: 4),
        ]);
      case Sfx.levelUp:
        return _wav([
          for (final f in const [523.0, 659.0, 784.0, 1047.0])
            ..._tone(f, f, 85, vol: .4, decay: 1.5),
          ..._tone(1319, 1319, 420, vol: .45, decay: 3),
        ]);
      case Sfx.snake:
        // Hiss, then a wobbling slide down.
        return _wav([
          ..._noise(Random(3), 110, vol: .22),
          ..._tone(640, 110, 520, vol: .5, decay: 2, vibrato: 30),
        ]);
      case Sfx.ladder:
        return _wav([
          for (final f in const [440.0, 554.0, 659.0, 880.0])
            ..._tone(f, f, 60, vol: .4, decay: 1.2),
          ..._tone(1175, 1175, 160, vol: .4, decay: 4),
        ]);
      case Sfx.error:
        return _wav([
          ..._tone(190, 150, 110, vol: .5, decay: 1.2),
          ...List.filled(_rate * 45 ~/ 1000, 0.0),
          ..._tone(190, 130, 150, vol: .5, decay: 1.8),
        ]);
      case Sfx.warn:
        return _wav(_tone(1000, 1000, 55, vol: .35, decay: 3));
      case Sfx.turn:
        return _wav([
          ..._tone(784, 784, 70, vol: .25, decay: 2),
          ..._tone(988, 988, 150, vol: .25, decay: 4),
        ]);
      case Sfx.six:
        return _wav([
          for (final f in const [880.0, 1175.0, 1568.0])
            ..._tone(f, f, 55, vol: .4, decay: 1.5),
          ..._tone(2093, 2093, 170, vol: .35, decay: 4),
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
      {double vol = .5, double decay = 3, double vibrato = 0}) {
    final n = _rate * ms ~/ 1000;
    final out = List<double>.filled(n, 0);
    var phase = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / n;
      final f = f0 + (f1 - f0) * t + vibrato * sin(2 * pi * 9 * t * ms / 1000);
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
