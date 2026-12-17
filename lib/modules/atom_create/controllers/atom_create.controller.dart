import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/app.routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../ai/services/ai.service.dart';
import '../../home/data/models/models.dart';
import '../data/requests/requests.dart';
import '../services/atom_create.service.dart';

class AtomCreateController extends GetxController {
  final AtomCreateService _service = Get.find<AtomCreateService>();
  final AiService _ai = Get.find<AiService>();
  final CategoryService _categories = Get.find<CategoryService>();

  final RxString selectedMode = 'import'.obs;
  final RxBool openedFromImport = false.obs;
  final RxString importStage = 'youtube'.obs;
  final RxString noteStage = 'draft'.obs;
  final RxString shareStage = 'preview'.obs;
  final RxString selectedCategoryId = ''.obs;
  final RxnString pickedUploadPath = RxnString();
  final RxnString pickedUploadName = RxnString();
  final RxBool isSubmitting = false.obs;
  final RxString urlText = ''.obs;
  final RxString noteText = ''.obs;
  final RxBool isGeneratingSummary = false.obs;
  final RxBool isExtractingTasks = false.obs;
  final RxBool hasExtractedTasks = false.obs;
  final RxnString noteSummary = RxnString();
  final RxList<String> noteTaskItems = <String>[].obs;
  final urlController = TextEditingController();
  final shareTextController = TextEditingController();
  final noteController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    urlController.addListener(() => urlText.value = urlController.text);
    noteController.addListener(() {
      noteText.value = noteController.text;
      hasExtractedTasks.value = false;
    });
    // Category picker data - silent best-effort refresh.
    _categories.refresh();
    final args = Get.arguments;
    if (args is Map) {
      if (args['mode'] != null) {
        selectedMode.value = args['mode'].toString();
      }
      // OS share-sheet handoff: shared text → share mode, prefilled.
      final shareText = args['share_text']?.toString();
      if (shareText != null && shareText.isNotEmpty) {
        shareTextController.text = shareText;
      }
      // OS share-sheet handoff: shared file → upload mode, prefilled.
      final shareFile = args['share_file']?.toString();
      if (shareFile != null && shareFile.isNotEmpty) {
        pickedUploadPath.value = shareFile;
        pickedUploadName.value = shareFile.split('/').last;
        importStage.value = 'upload';
      }
    }
  }

  @override
  void onClose() {
    urlController.dispose();
    shareTextController.dispose();
    noteController.dispose();
    super.onClose();
  }

  void selectMode(String value) {
    openedFromImport.value =
        selectedMode.value == 'import' &&
        const ['upload', 'note', 'share'].contains(value);
    selectedMode.value = value;
    if (value == 'import' && importStage.value.isEmpty) {
      importStage.value = 'youtube';
    }
  }

  void selectImportStage(String value) {
    importStage.value = value;
  }

  void selectNoteStage(String value) {
    noteStage.value = value;
    final hasDraft = noteController.text.trim().isNotEmpty;
    if (!hasDraft) return;

    if (value == 'summary' &&
        (noteSummary.value == null || noteSummary.value!.isEmpty) &&
        !isGeneratingSummary.value) {
      unawaited(generateNoteSummary());
    } else if (value == 'tasks' &&
        noteTaskItems.isEmpty &&
        !isExtractingTasks.value) {
      unawaited(extractNoteTasks());
    }
  }

  void removeNoteTask(int index) {
    if (index < 0 || index >= noteTaskItems.length) return;
    noteTaskItems.removeAt(index);
  }

  void selectShareStage(String value) {
    shareStage.value = value;
  }

  /// Tap-to-select; tapping the selected category again detaches it.
  void selectCategory(String id) {
    selectedCategoryId.value = selectedCategoryId.value == id ? '' : id;
  }

  /// Quick-add from the create picker: creates a personal neuron via
  /// `/v1/categories`, refreshes the shared list, and selects it for this atom.
  Future<bool> quickAddCategory(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return false;

    final result = await _categories.create(clean);
    if (!result.success) {
      AppSnackbar.error(result.error ?? result.message);
      return false;
    }

    final created = result.data;
    if (created != null && created.id.isNotEmpty) {
      selectedCategoryId.value = created.id;
    }
    AppSnackbar.success(AppLocales.category.created.tr);
    return true;
  }

  Future<void> pickUploadAsset() async {
    try {
      final file = await FilePickerPlatform.instance.pickFile(
        type: FileType.custom,
        allowedExtensions: MediaUploadHelper.createAllowedExtensions,
      );
      if (file == null) return;
      final path = file.path;
      if (path == null || path.isEmpty) {
        AppSnackbar.info(AppLocales.common.noFilePath.tr);
        return;
      }
      final validationError = MediaUploadHelper.validatePickedFile(
        path: path,
        name: file.name,
        allowAudio: true,
      );
      if (validationError != null) {
        AppSnackbar.error(validationError);
        return;
      }
      pickedUploadPath.value = path;
      pickedUploadName.value = file.name;
      AppSnackbar.info(
        AppLocales.ai.attachedFile.trParams({'name': file.name}),
      );
    } catch (e) {
      AppSnackbar.error(AppLocales.create.pickFailed.tr);
    }
  }

  String _deriveNoteTitle(String raw, {int maxLength = 60}) {
    final firstLine = raw
        .split(RegExp(r'\r?\n'))
        .map(
          (line) =>
              line.replaceFirst(RegExp(r'^\s*(?:#{1,6}\s+|[-*•]\s+)'), '').trim(),
        )
        .firstWhere((line) => line.isNotEmpty, orElse: () => '');
    final clean = firstLine.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= maxLength) return clean;
    final cut = clean.substring(0, maxLength);
    final lastSpace = cut.lastIndexOf(' ');
    if (lastSpace > (maxLength * 0.4).floor()) {
      return cut.substring(0, lastSpace).trim();
    }
    return cut.trim();
  }

  /// POST /v1/atoms/from-note - creates an Atom from the typed note and
  /// preserves any generated executive summary and extracted tasks.
  Future<void> createFromNote() async {
    final note = noteController.text.trim();
    if (note.isEmpty) {
      AppSnackbar.error(AppLocales.create.noteEmpty.tr);
      return;
    }
    await _submit(
      () => _service.createFromNote(
        AtomFromNoteRequest(
          title: _deriveNoteTitle(note),
          note: note,
          summary: noteSummary.value?.trim(),
          tasks: noteTaskItems.toList(growable: false),
          categoryId: selectedCategoryId.value,
        ),
      ),
    );
  }

  /// POST /v1/atoms/from-url - creates an Atom from a YouTube/link URL.
  Future<void> createFromUrl() async {
    final url = urlController.text.trim();
    if (url.isEmpty) {
      AppSnackbar.error(AppLocales.create.urlEmpty.tr);
      return;
    }
    await _submit(
      () => _service.createFromUrl(
        AtomFromUrlRequest(url: url, categoryId: selectedCategoryId.value),
      ),
    );
  }

  /// POST /v1/atoms/from-asset - creates an Atom around an uploaded asset.
  Future<void> createFromAsset(String assetId) async {
    if (assetId.isEmpty) {
      AppSnackbar.error(AppLocales.create.assetMissing.tr);
      return;
    }
    await _submit(
      () => _service.createFromAsset(
        AtomFromAssetRequest(
          assetId: assetId,
          categoryId: selectedCategoryId.value,
          language: Get.find<SpeechService>().sttLanguage,
        ),
      ),
    );
  }

  /// Extensions the backend transcribes - mirrors the core's
  /// GeminiSpeech::AUDIO_MIME_TYPES; the language sheet shows only for these.
  static const Set<String> _audioExtensions = {
    'wav', 'mp3', 'm4a', 'mp4', 'aac', 'ogg', 'oga', 'opus', 'flac',
    'webm', 'aiff', 'aif', '3gp', 'amr',
  };

  bool _isAudioFile(String? name) {
    final clean = (name ?? '').toLowerCase();
    final dot = clean.lastIndexOf('.');
    if (dot < 0 || dot == clean.length - 1) return false;
    return _audioExtensions.contains(clean.substring(dot + 1));
  }

  Future<void> createFromUpload() async {
    if (isSubmitting.value) return;
    final path = pickedUploadPath.value;
    if (path == null || path.isEmpty) {
      await pickUploadAsset();
      if ((pickedUploadPath.value ?? '').isEmpty) return;
    }

    // Audio files get transcribed after upload - ask which language first
    // (same sheet as the recorder; dismissing keeps the last choice). Other
    // files aren't transcribed, so they skip straight through.
    if (_isAudioFile(pickedUploadName.value)) {
      await showRecordingLanguageSheet(
        title: AppLocales.recording.languageUploadTitle.tr,
        subtitle: AppLocales.recording.languageUploadSub.tr,
      );
    }

    isSubmitting.value = true;
    try {
      // Background queue: the file uploads while the user keeps moving, the
      // atom is created when it lands, and a notification reports the result.
      // No screen waits on the network.
      final entry = await Get.find<MediaUploadService>().enqueueUpload(
        filePath: pickedUploadPath.value!,
        filename: pickedUploadName.value ?? 'file',
        folder: 'atoms',
        followUpType: MediaUploadConstants.followUpAtomFromAsset,
        categoryId: selectedCategoryId.value,
        language: Get.find<SpeechService>().activeRecordingLanguage,
      );

      if (entry.isFailed) {
        AppSnackbar.error(
          entry.errorMessage ?? AppLocales.create.uploadStartFailed.tr,
        );
        return;
      }

      AppSnackbar.success(
        AppLocales.create.uploadQueuedNamed.trParams({'name': entry.name}),
      );
      AppRoutes.toHome();
    } catch (e) {
      AppSnackbar.error(AppLocales.create.actionFailed.tr);
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> createFromShare() async {
    final text = shareTextController.text.trim();
    if (text.isEmpty) {
      AppSnackbar.error(AppLocales.create.sharedTextEmpty.tr);
      return;
    }

    await _submit(
      () => _service.createFromShare(
        AtomFromShareRequest(
          title: _deriveNoteTitle(text),
          text: text,
          categoryId: selectedCategoryId.value,
        ),
      ),
    );
  }

  /// POST /v1/ai/summarize - real AI summary of the drafted note.
  Future<void> generateNoteSummary() async {
    final note = noteController.text.trim();
    if (note.isEmpty) {
      AppSnackbar.error(AppLocales.create.noteEmpty.tr);
      return;
    }
    if (isGeneratingSummary.value) return;
    isGeneratingSummary.value = true;
    try {
      final result = await _ai.summarize(note);
      if (result.success) {
        final summary = (result.data?['summary'] ?? '').toString().trim();
        noteSummary.value = summary.isEmpty ? null : summary;
        if (summary.isEmpty) AppSnackbar.error(AppLocales.create.noSummary.tr);
      } else {
        AppSnackbar.error(result.error ?? result.message);
      }
    } catch (e) {
      AppSnackbar.error(AppLocales.create.actionFailed.tr);
    } finally {
      isGeneratingSummary.value = false;
    }
  }

  /// POST /v1/ai/tasks - real task extraction from the drafted note.
  Future<void> extractNoteTasks() async {
    final note = noteController.text.trim();
    if (note.isEmpty) {
      AppSnackbar.error(AppLocales.create.noteEmpty.tr);
      return;
    }
    if (isExtractingTasks.value) return;
    isExtractingTasks.value = true;
    try {
      final result = await _ai.generateTasks(note);
      if (result.success) {
        noteTaskItems.clear();
        hasExtractedTasks.value = true;
        final tasks = result.data?['tasks'];
        if (tasks is List) {
          for (final t in tasks) {
            final title = t is Map
                ? (t['title'] ?? '').toString().trim()
                : t.toString().trim();
            if (title.isNotEmpty) noteTaskItems.add(title);
          }
        }
      } else {
        AppSnackbar.error(result.error ?? result.message);
      }
    } catch (e) {
      AppSnackbar.error(AppLocales.create.actionFailed.tr);
    } finally {
      isExtractingTasks.value = false;
    }
  }

  Future<void> _submit(Future<ApiResponse<AtomModel>> Function() action) async {
    if (isSubmitting.value) return;
    isSubmitting.value = true;
    try {
      final result = await action();
      if (result.success) {
        AppSnackbar.success(result.message);
        // Land back on Home while the atom finishes processing in the queue -
        // a notification alerts the user once outputs are ready.
        AppRoutes.toHome();
      } else {
        AppSnackbar.error(result.error ?? result.message);
      }
    } catch (e) {
      AppSnackbar.error(AppLocales.create.actionFailed.tr);
    } finally {
      isSubmitting.value = false;
    }
  }
}
