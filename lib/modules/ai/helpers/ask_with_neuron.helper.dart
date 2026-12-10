// lib/modules/ai/helpers/ask_with_neuron.helper.dart
//
// Every ask starts by naming its neuron: this shared entry checks whether the
// workspace (or selected neuron) actually has captured data before routing to
// Ask AtomicOS, preventing empty-room AI errors for first-time users.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Returns true once the workspace has at least one saved atom or recorded
/// meeting, without requiring a separate network round-trip.
bool hasWorkspaceAtoms() {
  if (Get.isRegistered<CategoryService>()) {
    final cats = Get.find<CategoryService>().categories;
    if (cats.any((c) => c.atomsCount > 0)) return true;
  }
  if (Get.isRegistered<HomeController>()) {
    final home = Get.find<HomeController>();
    if (home.recentAtoms.isNotEmpty || home.previousMeetings.isNotEmpty) {
      return true;
    }
  }
  return false;
}

/// Shows a warm unlock sheet when the user has not captured any atoms yet (or
/// tapped a neuron that still has zero atoms), avoiding an empty AI session.
Future<void> showAskUnlockSheet({String? neuronName}) async {
  final hasNeuron = neuronName != null && neuronName.trim().isNotEmpty;
  final title = hasNeuron
      ? AppLocales.ai.unlockNeuronTitle.trParams({'name': neuronName.trim()})
      : AppLocales.ai.unlockTitle.tr;
  final subtitle = hasNeuron
      ? AppLocales.ai.unlockNeuronSub.trParams({'name': neuronName.trim()})
      : AppLocales.ai.unlockSub.tr;

  await Get.bottomSheet<void>(
    AppBottomSheet(
      child: AppEmptyState(
        framed: false,
        icon: Design.icons.sparkles,
        badgeText: AppLocales.ai.unlockBadge.tr,
        badgeIcon: Design.icons.bolt,
        title: title,
        subtitle: subtitle,
        primaryLabel: AppLocales.home.startRecordingNow.tr,
        primaryIcon: Design.icons.mic,
        onPrimaryTap: () {
          Get.back();
          if (!requireOnline()) return;
          AppRoutes.toLiveActivity();
        },
        secondaryLabel: AppLocales.create.noteOrUpload.tr,
        onSecondaryTap: () {
          Get.back();
          if (!requireOnline()) return;
          AppRoutes.toAtomCreate(mode: 'import');
        },
      ),
    ),
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
  );
}

Future<void> askWithNeuronPicker({
  String? atomId,
  String? atomTitle,
  String? initialPrompt,
}) async {
  if (!requireOnline()) return;
  final trimmedPrompt = initialPrompt?.trim();
  final hasInlineContext =
      (atomId != null && atomId.isNotEmpty) ||
      (trimmedPrompt != null && trimmedPrompt.isNotEmpty);

  if (!hasInlineContext && !hasWorkspaceAtoms()) {
    await showAskUnlockSheet();
    return;
  }

  if (hasInlineContext &&
      Get.isRegistered<CategoryService>() &&
      Get.find<CategoryService>().categories.isEmpty) {
    AppRoutes.toAi(
      mode: 'ask',
      atomId: atomId,
      atomTitle: atomTitle,
      initialPrompt: trimmedPrompt,
    );
    return;
  }

  final molecule = await showMoleculePickerForAsk(
    title: AppLocales.category.selectTitle.tr,
    subtitle: AppLocales.ai.askNeuronSub.tr,
  );
  // No neuron chosen - no ask: the choice is the point of the popup.
  if (molecule == null) return;

  if (!hasInlineContext && molecule.atomsCount == 0) {
    await showAskUnlockSheet(neuronName: molecule.name);
    return;
  }

  AppRoutes.toAi(
    mode: 'ask',
    atomId: atomId,
    atomTitle: atomTitle,
    moleculeId: molecule.id,
    moleculeName: molecule.name,
    initialPrompt: trimmedPrompt,
  );
}
