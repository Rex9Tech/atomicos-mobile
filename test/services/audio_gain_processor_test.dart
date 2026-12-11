// test/services/audio_gain_processor_test.dart
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:atomicos_mobile/services/audio_gain_processor.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _sinePcm({
  required double amplitude,
  required double frequencyHz,
  int sampleRate = 16000,
  int durationMs = 100,
}) {
  final sampleCount = (sampleRate * durationMs) ~/ 1000;
  final out = Uint8List(sampleCount * 2);
  for (var i = 0; i < sampleCount; i++) {
    final theta = 2.0 * math.pi * frequencyHz * i / sampleRate;
    final sample = (amplitude * math.sin(theta)).round().clamp(-32768, 32767);
    out[i * 2] = sample & 0xFF;
    out[i * 2 + 1] = (sample >> 8) & 0xFF;
  }
  return out;
}

double _rms(Uint8List pcmBytes) {
  final sampleCount = pcmBytes.length ~/ 2;
  if (sampleCount == 0) return 0.0;
  var sumSquares = 0.0;
  for (var i = 0; i < sampleCount; i++) {
    var sample = pcmBytes[i * 2] | (pcmBytes[i * 2 + 1] << 8);
    if (sample >= 0x8000) sample -= 0x10000;
    sumSquares += sample * sample;
  }
  return math.sqrt(sumSquares / sampleCount);
}

void main() {
  group('AudioGainProcessor', () {
    test('strongly boosts distant quiet speech across chunks', () {
      final processor = AudioGainProcessor();
      // -40 dBFS ~= 327 peak -> ~231 RMS
      final quiet = _sinePcm(amplitude: 327, frequencyHz: 440, durationMs: 100);
      final inputRms = _rms(quiet);

      Uint8List output = quiet;
      for (var i = 0; i < 20; i++) {
        output = processor.process(quiet);
      }

      final outputRms = _rms(output);
      expect(outputRms, greaterThan(inputRms * 6.0));
      expect(processor.currentGain, greaterThan(6.0));
    });

    test('soft-limits loud close-up speech without harsh wrap-around clipping', () {
      final processor = AudioGainProcessor();
      // Warm up AGC at high gain with quiet audio first, then hit with loud -6 dBFS (~16400 peak).
      final quiet = _sinePcm(amplitude: 350, frequencyHz: 440, durationMs: 100);
      for (var i = 0; i < 25; i++) {
        processor.process(quiet);
      }

      final loud = _sinePcm(amplitude: 16400, frequencyHz: 440, durationMs: 100);
      final processed = processor.process(loud);

      final sampleCount = processed.length ~/ 2;
      for (var i = 0; i < sampleCount; i++) {
        var s = processed[i * 2] | (processed[i * 2 + 1] << 8);
        if (s >= 0x8000) s -= 0x10000;
        expect(s.abs(), lessThanOrEqualTo(32760));
      }

      // Sign of non-zero loud peaks must preserve original polarity (no integer overflow wrap).
      for (var i = 0; i < sampleCount; i++) {
        var inS = loud[i * 2] | (loud[i * 2 + 1] << 8);
        if (inS >= 0x8000) inS -= 0x10000;
        var outS = processed[i * 2] | (processed[i * 2 + 1] << 8);
        if (outS >= 0x8000) outS -= 0x10000;
        if (inS > 5000) expect(outS, greaterThan(0));
        if (inS < -5000) expect(outS, lessThan(0));
      }
    });

    test('gates near-silence so room floor is not amplified to max gain', () {
      final processor = AudioGainProcessor();
      // -70 dBFS ~= 10 peak -> below _noiseFloorRms
      final silence = _sinePcm(amplitude: 10, frequencyHz: 440, durationMs: 100);

      for (var i = 0; i < 25; i++) {
        processor.process(silence);
      }

      expect(processor.currentGain, lessThanOrEqualTo(1.6));
    });

    test('attenuates low-frequency 20 Hz rumble relative to 500 Hz speech', () {
      final rumbleProcessor = AudioGainProcessor();
      final voiceProcessor = AudioGainProcessor();

      final rumble = _sinePcm(amplitude: 4000, frequencyHz: 20, durationMs: 200);
      final voice = _sinePcm(amplitude: 4000, frequencyHz: 500, durationMs: 200);

      // Process twice so HPF reaches steady state.
      rumbleProcessor.process(rumble);
      final rumbleOut = rumbleProcessor.process(rumble);

      voiceProcessor.process(voice);
      final voiceOut = voiceProcessor.process(voice);

      expect(_rms(rumbleOut), lessThan(_rms(voiceOut) * 0.5));
    });

    test('reset restores initial gain and filter state', () {
      final processor = AudioGainProcessor();
      final quiet = _sinePcm(amplitude: 300, frequencyHz: 440, durationMs: 100);
      for (var i = 0; i < 15; i++) {
        processor.process(quiet);
      }
      expect(processor.currentGain, greaterThan(4.0));

      processor.reset();
      expect(processor.currentGain, equals(1.0));
      expect(processor.lastOutputRms, equals(0.0));
    });
  });
}
