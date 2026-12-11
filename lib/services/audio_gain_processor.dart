// lib/services/audio_gain_processor.dart
import 'dart:math' as math;
import 'dart:typed_data';

/// Real-time 16 kHz mono PCM16 DSP processor tuned for far-field classroom
/// and meeting room capture.
///
/// Combines three lightweight stages:
/// 1. High-pass filter (~85 Hz) to strip HVAC rumble and table handling noise.
/// 2. Adaptive AGC with noise-floor gating (+24 dB max boost toward -15 dBFS).
/// 3. Rational soft-knee peak limiter above -2.2 dBFS to prevent clipping.
class AudioGainProcessor {
  AudioGainProcessor();

  // First-order HPF coefficient for fc ~= 85 Hz at 16 kHz sample rate:
  // RC = 1 / (2 * pi * 85), dt = 1 / 16000 -> RC / (RC + dt) ~= 0.967.
  static const double _hpfAlpha = 0.967;

  // Target RMS (~-15 dBFS on int16 scale), noise floor (~-58 dBFS), and gain bounds.
  static const double _targetRms = 5800.0;
  static const double _noiseFloorRms = 42.0;
  static const double _noiseFloorGain = 1.5;
  static const double _minGain = 1.0;
  static const double _maxGain = 16.0;

  // Smooth attack/release blend factors per incoming PCM chunk.
  static const double _attackRate = 0.35;
  static const double _releaseRate = 0.08;

  // Soft-knee peak limiter above 0.78 * 32767 (~ -2.2 dBFS).
  static const double _kneeThreshold = 0.78 * 32767.0;
  static const double _maxPeak = 32760.0;
  static const double _headroom = _maxPeak - _kneeThreshold;

  double _prevX = 0.0;
  double _prevY = 0.0;
  double _gain = 1.0;
  double _lastOutputRms = 0.0;
  Float64List _filtered = Float64List(0);

  /// Current smoothing gain factor for diagnostics and unit tests.
  double get currentGain => _gain;

  /// RMS of the most recently processed chunk after gain and limiting.
  double get lastOutputRms => _lastOutputRms;

  /// Clears filter memory and resets adaptive gain between recordings.
  void reset() {
    _prevX = 0.0;
    _prevY = 0.0;
    _gain = 1.0;
    _lastOutputRms = 0.0;
  }

  /// Processes little-endian signed 16-bit mono PCM bytes and returns an
  /// amplified, rumble-filtered, peak-limited copy.
  Uint8List process(Uint8List pcmBytes) {
    final sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0) {
      _lastOutputRms = 0.0;
      return Uint8List.fromList(pcmBytes);
    }

    if (_filtered.length < sampleCount) {
      _filtered = Float64List(sampleCount);
    }

    var sumSquares = 0.0;
    for (var i = 0; i < sampleCount; i++) {
      final byteOffset = i * 2;
      var raw = pcmBytes[byteOffset] | (pcmBytes[byteOffset + 1] << 8);
      if (raw >= 0x8000) raw -= 0x10000;

      final x = raw.toDouble();
      final y = _hpfAlpha * (_prevY + x - _prevX);
      _prevX = x;
      _prevY = y;

      _filtered[i] = y;
      sumSquares += y * y;
    }

    final inputRms = math.sqrt(sumSquares / sampleCount);
    final desiredGain = inputRms < _noiseFloorRms
        ? _noiseFloorGain
        : (_targetRms / inputRms).clamp(_minGain, _maxGain);
    final rate = desiredGain < _gain ? _attackRate : _releaseRate;
    _gain += (desiredGain - _gain) * rate;

    final out = Uint8List(pcmBytes.length);
    var outSumSquares = 0.0;
    for (var i = 0; i < sampleCount; i++) {
      var sample = _filtered[i] * _gain;
      final absSample = sample.abs();
      if (absSample > _kneeThreshold) {
        final excess = absSample - _kneeThreshold;
        final limited =
            _kneeThreshold + _headroom * (excess / (excess + _headroom));
        sample = sample.isNegative ? -limited : limited;
      }

      outSumSquares += sample * sample;
      final quantized = sample.round().clamp(-32768, 32767);
      final byteOffset = i * 2;
      out[byteOffset] = quantized & 0xFF;
      out[byteOffset + 1] = (quantized >> 8) & 0xFF;
    }

    // Preserve trailing odd byte if caller passed an unaligned buffer.
    if (pcmBytes.length.isOdd) {
      out[pcmBytes.length - 1] = pcmBytes[pcmBytes.length - 1];
    }

    _lastOutputRms = math.sqrt(outSumSquares / sampleCount);
    return out;
  }
}
