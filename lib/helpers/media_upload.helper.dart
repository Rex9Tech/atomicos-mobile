import 'dart:io';

import 'package:get/get.dart';
import 'package:atomicos_mobile/helpers/file_size.helper.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/setting/controllers/setting.controller.dart';

/// Single source of truth for allowed upload formats, backend-synced size
/// limits (`GET /v1/settings/public`), and pre-upload client validation.
class MediaUploadHelper {
  const MediaUploadHelper._();

  static const int defaultMaxImageSizeMb = 10;
  static const int defaultMaxOtherSizeMb = 30;
  static const int defaultMaxAudioSizeMb = 500;

  static const List<String> imageExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'heic',
    'heif',
    'bmp',
  ];

  static const List<String> documentExtensions = <String>[
    'pdf',
    'doc',
    'docx',
    'txt',
    'md',
    'csv',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'rtf',
    'json',
  ];

  static const List<String> audioExtensions = <String>[
    'm4a',
    'mp3',
    'wav',
    'aac',
    'ogg',
    'flac',
    'webm',
    'caf',
  ];

  static const List<String> videoExtensions = <String>[
    'mp4',
    'mov',
    'm4v',
    'avi',
    'mkv',
    'flv',
    'wmv',
  ];

  /// Allowed extensions when attaching supporting files to an atom or note.
  static const List<String> attachmentAllowedExtensions = <String>[
    ...documentExtensions,
    ...imageExtensions,
  ];

  /// Allowed extensions when importing a standalone file on the Create page.
  static const List<String> createAllowedExtensions = <String>[
    ...audioExtensions,
    ...documentExtensions,
    ...imageExtensions,
  ];

  /// Returns cached backend limits `(imageMb, docMb, audioMb)` with safe
  /// defaults matching Core's `SettingConstants`.
  static ({int imageMb, int docMb, int audioMb}) get limits {
    if (Get.isRegistered<SettingController>()) {
      final settings = Get.find<SettingController>();
      return (
        imageMb: settings.maxImageSizeMb.value,
        docMb: settings.maxOtherSizeMb.value,
        audioMb: settings.maxAudioSizeMb.value,
      );
    }
    return (
      imageMb: defaultMaxImageSizeMb,
      docMb: defaultMaxOtherSizeMb,
      audioMb: defaultMaxAudioSizeMb,
    );
  }

  static String attachmentLimitHintText() {
    final current = limits;
    return AppLocales.atom.attachmentLimitHint.trParams({
      'imageMb': '${current.imageMb}',
      'docMb': '${current.docMb}',
    });
  }

  static String createUploadLimitHintText() {
    final current = limits;
    return AppLocales.create.uploadLimitHint.trParams({
      'audioMb': '${current.audioMb}',
      'docMb': '${current.docMb}',
      'imageMb': '${current.imageMb}',
    });
  }

  static String _extensionOf(String pathOrName) {
    final dot = pathOrName.lastIndexOf('.');
    if (dot < 0 || dot == pathOrName.length - 1) return '';
    return pathOrName.substring(dot + 1).trim().toLowerCase();
  }

  /// Validates a picked file against allowed formats and cached max MB limits.
  /// Returns `null` when valid, or a localized error message when blocked.
  static String? validatePickedFile({
    required String path,
    required String name,
    required bool allowAudio,
  }) {
    final ext = _extensionOf(name.trim().isNotEmpty ? name : path);
    if (videoExtensions.contains(ext)) {
      return AppLocales.atom.videoNotSupported.tr;
    }

    final current = limits;
    int maxMb = current.docMb;
    if (imageExtensions.contains(ext)) {
      maxMb = current.imageMb;
    } else if (allowAudio && audioExtensions.contains(ext)) {
      maxMb = current.audioMb;
    }

    try {
      final file = File(path);
      if (file.existsSync()) {
        final sizeBytes = file.lengthSync();
        if (sizeBytes > maxMb * 1024 * 1024) {
          final sizeLabel = FileSizeHelper.formatBytes(sizeBytes);
          return AppLocales.atom.fileTooLarge.trParams({
            'name': name,
            'size': sizeLabel.isNotEmpty ? sizeLabel : '${maxMb}MB+',
            'maxMb': '$maxMb',
          });
        }
      }
    } catch (_) {
      // Leave unreadable-length OS handles to the upload layer.
    }

    return null;
  }
}
