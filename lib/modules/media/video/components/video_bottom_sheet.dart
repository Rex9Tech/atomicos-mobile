import 'package:flutter/material.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Shared dark bottom sheet shell for video player settings.
class VideoBottomSheet {
  const VideoBottomSheet._();

  static Future<void> show(
    BuildContext context, {
    required Widget child,
  }) {
    return AppBottomSheet.show<void>(
      maxHeightFraction: MediaLayoutConstants.videoSheetMaxHeightFraction,
      padding: EdgeInsets.zero,
      child: child,
    );
  }
}
