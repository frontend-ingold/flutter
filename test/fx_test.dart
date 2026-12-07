import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_snake/core/fx.dart';

void main() {
  test('every sound effect is a valid, short WAV', () {
    for (final s in Sfx.values) {
      final b = Fx.wavFor(s);
      expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF', reason: '$s');
      expect(String.fromCharCodes(b.sublist(8, 12)), 'WAVE', reason: '$s');
      final data = ByteData.sublistView(b);
      final samples = (b.length - 44) ~/ 2;
      expect(samples, greaterThan(500), reason: '$s is empty');
      expect(samples / 22050, lessThan(1.5), reason: '$s is too long');
      var peak = 0;
      for (var i = 0; i < samples; i++) {
        peak = peak < data.getInt16(44 + i * 2, Endian.little).abs()
            ? data.getInt16(44 + i * 2, Endian.little).abs()
            : peak;
      }
      expect(peak, greaterThan(2000), reason: '$s is silent');
      expect(peak, lessThan(32768), reason: '$s clips');
    }
  });
}
