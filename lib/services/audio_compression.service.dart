// lib/services/audio_compression.service.dart
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Compresses large PCM WAV meeting recordings into compact AAC M4A files
/// on-device before background upload, avoiding Cloudflare/proxy payload caps
/// without holding raw uncompressed WAV bytes over slow mobile networks.
class AudioCompressionService {
  const AudioCompressionService._();

  static const MethodChannel _channel = MethodChannel('atomicos/audio_session');
  static const int defaultVoiceBitRate = 32000;

  @visibleForTesting
  static Future<String?> Function(String inputPath, String outputPath, int bitRate)?
      debugCompressOverride;

  /// Encodes [sourcePath] to a sibling `.m4a` file when [sourcePath] is a WAV.
  /// Returns the compressed M4A path on success, or the original [sourcePath]
  /// if native compression is unavailable or does not shrink the file.
  static Future<String> compressWavToM4aIfPossible(
    String sourcePath, {
    int bitRate = defaultVoiceBitRate,
  }) async {
    if (!sourcePath.toLowerCase().endsWith('.wav')) return sourcePath;

    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) return sourcePath;

    final sourceBytes = await sourceFile.length();
    if (sourceBytes <= 44) return sourcePath;

    final dot = sourcePath.lastIndexOf('.');
    final outputPath = '${sourcePath.substring(0, dot)}.m4a';

    try {
      String? producedPath;
      if (debugCompressOverride != null) {
        producedPath = await debugCompressOverride!(sourcePath, outputPath, bitRate);
      } else {
        producedPath = await _channel
            .invokeMethod<String>('compressWavToM4a', {
              'inputPath': sourcePath,
              'outputPath': outputPath,
              'bitRate': bitRate,
            })
            .timeout(const Duration(minutes: 2));
      }

      if (producedPath == null || producedPath.isEmpty) return sourcePath;

      final outFile = File(producedPath);
      if (!await outFile.exists()) return sourcePath;
      final outBytes = await outFile.length();
      if (outBytes <= 0 || outBytes >= sourceBytes) {
        await outFile.delete().catchError((_) => outFile);
        return sourcePath;
      }

      debugPrint(
        '🎙️ [AudioCompression] compressed WAV (${sourceBytes}B -> ${outBytes}B): $producedPath',
      );
      return producedPath;
    } catch (error) {
      debugPrint('⚠️ [AudioCompression] fallback to original WAV: $error');
      return sourcePath;
    }
  }
}
