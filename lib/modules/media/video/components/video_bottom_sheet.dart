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
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AppBottomSheet(
        maxHeightFraction: MediaLayoutConstants.videoSheetMaxHeightFraction,
        padding: EdgeInsets.zero,
        child: child,
      ),
    );
  }
}
