// lib/helpers/network.helper.dart
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/components/app_snackbar.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/services/network.service.dart';

/// Returns true if the device is online; otherwise shows a clear offline alert
/// snackbar and returns false so online-only actions fail calmly before making
/// network requests.
bool requireOnline({String? message}) {
  if (!Get.isRegistered<NetworkService>()) return true;
  final network = Get.find<NetworkService>();
  if (network.isOnline.value) return true;
  AppSnackbar.warning(message ?? AppLocales.common.offlineFeatureAlert.tr);
  return false;
}
