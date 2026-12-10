// lib/modules/recap/controllers/recap.controller.dart
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../data/models/atom_recap.model.dart';

/// Shared primary headline metric across the recap poster and share text.
String formatRecapPrimaryMetric(AtomRecapModel model) {
  if (model.meetingsCount > 0) {
    return (model.meetingsCount == 1
            ? AppLocales.recap.meetingsLabelOne
            : AppLocales.recap.meetingsLabel)
        .trParams({'count': '${model.meetingsCount}'});
  }
  if (model.notesCount > 0) {
    return (model.notesCount == 1
            ? AppLocales.recap.notesLabelOne
            : AppLocales.recap.notesLabel)
        .trParams({'count': '${model.notesCount}'});
  }
  return (model.atomsCount == 1
          ? AppLocales.recap.atomsLabelOne
          : AppLocales.recap.atomsLabel)
      .trParams({'count': '${model.atomsCount}'});
}

class RecapController extends GetxController {
  final HomeService _home = Get.find<HomeService>();
  OfflineCacheService? get _cache =>
      Get.isRegistered<OfflineCacheService>()
          ? Get.find<OfflineCacheService>()
          : null;
  bool get _isOffline =>
      Get.isRegistered<NetworkService>() &&
      !Get.find<NetworkService>().isOnline.value;

  final RxString period = 'week'.obs;
  final RxBool isLoading = true.obs;
  final RxBool hasError = false.obs;
  final Rxn<AtomRecapModel> recap = Rxn<AtomRecapModel>();
  final RxInt activeSlide = 0.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> setPeriod(String next) async {
    if (period.value == next && recap.value != null) return;
    period.value = next;
    await load();
  }

  Future<void> load() async {
    final cached = _cache?.getCachedRecap(period.value);
    if (cached != null) {
      recap.value = cached;
      isLoading.value = false;
    } else {
      isLoading.value = true;
    }
    hasError.value = false;

    if (_isOffline) {
      if (recap.value == null) {
        hasError.value = true;
      }
      isLoading.value = false;
      return;
    }

    try {
      final result = await _home.getRecap(period: period.value);
      if (result.success && result.data != null) {
        recap.value = result.data;
        _cache?.cacheRecap(period.value, result.data!);
      } else if (recap.value == null) {
        hasError.value = true;
      }
    } catch (_) {
      if (recap.value == null) {
        hasError.value = true;
      }
    } finally {
      isLoading.value = false;
    }
  }

  String personaLabel(String key) {
    switch (key) {
      case 'connector':
        return AppLocales.recap.personaConnector.tr;
      case 'deep_focus':
        return AppLocales.recap.personaDeepFocus.tr;
      case 'spark_writer':
        return AppLocales.recap.personaSparkWriter.tr;
      case 'steady_builder':
        return AppLocales.recap.personaSteadyBuilder.tr;
      default:
        return AppLocales.recap.personaFreshStart.tr;
    }
  }

  Future<void> copyRecapSummary() async {
    final model = recap.value;
    if (model == null) return;

    final lines = <String>[
      '${AppLocales.recap.title.tr} (${model.periodLabel})',
      formatRecapPrimaryMetric(model),
      if (model.totalMinutes > 0)
        (model.totalMinutes == 1
                ? AppLocales.recap.minutesLabelOne
                : AppLocales.recap.minutesLabel)
            .trParams({'count': '${model.totalMinutes}'}),
      if (model.busiestWeekday != null && model.atomsCount >= 2)
        AppLocales.recap.busiestDayLabel.trParams({
          'day': model.busiestWeekday!,
        }),
      if (model.uniquePeopleCount > 0)
        AppLocales.recap.peopleMetLabel.trParams({
          'count': '${model.uniquePeopleCount}',
        }),
      if (model.topNeuron != null)
        AppLocales.recap.topNeuronLabel.trParams({
          'name': model.topNeuron!.name,
          'count': '${model.topNeuron!.atomsCount}',
        }),
      if (AppConfig.websiteUrl.isNotEmpty) ...[
        '',
        '${AppLocales.recap.promoCta.trParams({'app': AppConfig.appName})} -> ${AppConfig.websiteUrl}',
      ],
    ];

    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    AppSnackbar.success(AppLocales.recap.copiedSummary.tr);
  }
}
