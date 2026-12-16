// lib/modules/ai/services/ai.service.dart
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/helpers/api.helper.dart';
import 'package:atomicos_mobile/services/api.service.dart';

import '../requests/requests.dart';
import '../models/models.dart';

class VoiceCommandResult {
  const VoiceCommandResult({
    required this.action,
    required this.prompt,
    this.profileKey,
    this.route,
    this.label,
    this.targetId,
  });

  final String action;
  final String prompt;
  final String? profileKey;
  final String? route;
  final String? label;
  final String? targetId;

  bool get isNavigation => route != null && route!.isNotEmpty;

  factory VoiceCommandResult.fromJson(
    Map<String, dynamic> json, {
    required String fallbackPrompt,
  }) {
    final prompt = json[AiKeys.prompt]?.toString().trim() ?? '';
    return VoiceCommandResult(
      action: json[AiKeys.action]?.toString().trim() ?? AiVoiceCommandAction.ask,
      prompt: prompt.isNotEmpty ? prompt : fallbackPrompt,
      profileKey: json[AiKeys.profileKey]?.toString().trim(),
      route: json[AiKeys.route]?.toString().trim(),
      label: json[AiKeys.label]?.toString().trim(),
      targetId: json[AiKeys.targetId]?.toString().trim(),
    );
  }
}

class AiService extends GetxService {
  late final ApiService _api;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  // ============================================================
  // CHAT
  // ============================================================
  Future<ApiResponse<AiMessageModel>> chat(AiChatRequest request) async {
    final response = await _api.post(
      ServerRoutes.aiChat,
      request.toJson(),
      showLoading: false,
    );
    return _api.parseRecord<AiMessageModel>(
      response,
      AiMessageModel.fromJson,
    );
  }

  /// GET /v1/ai/presets - returns enabled CEO slash-command presets.
  Future<List<AiPresetModel>> getPresets() async {
    try {
      final response = await _api.get(
        ServerRoutes.aiPresets,
        showLoading: false,
      );
      final parsed = _api.parseResponse<List<AiPresetModel>>(response, (data) {
        final raw = data is Map ? data[AiKeys.presets] : data;
        if (raw is! List) return const <AiPresetModel>[];
        return raw
            .whereType<Map>()
            .map((e) => AiPresetModel.fromJson(Map<String, dynamic>.from(e)))
            .where((preset) => preset.command.isNotEmpty)
            .toList(growable: false);
      });
      if (parsed.success && (parsed.data?.isNotEmpty ?? false)) {
        return parsed.data!;
      }
    } catch (_) {}
    return AiPresetModel.fallbackDefaults;
  }

  // ============================================================
  // HISTORY
  // ============================================================
  Future<PaginatedResponse<AiMessageModel>> getHistory({
    String? roomId,
  }) async {
    final query = <String, dynamic>{};
    if (roomId != null && roomId.isNotEmpty) query[AiKeys.roomId] = roomId;
    final response = await _api.get(
      ServerRoutes.aiHistory,
      query: query,
      // Silent: the chat owns its inline states (thinking bubble / message
      // list). A global blocking scrim on every reload "craps" the chat UI
      // right as the AI response lands.
      showLoading: false,
    );
    return _api.parsePaginatedResponse(
      response,
      AiMessageModel.fromJson,
    );
  }

  Future<ApiResponse<void>> clearHistory({String? roomId}) async {
    final query = <String, dynamic>{};
    if (roomId != null && roomId.isNotEmpty) query[AiKeys.roomId] = roomId;
    final response = await _api.delete(
      ServerRoutes.aiClear,
      query: query,
      showLoading: false,
    );
    return _api.parseResponse(response, (data) => data);
  }

  // ============================================================
  // ROOMS
  // ============================================================
  Future<PaginatedResponse<AiRoomModel>> getRooms({
    int? page,
    int? limit = 25,
    String? categoryId,
    String? scope,
    String? search,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    if (categoryId != null && categoryId.isNotEmpty) {
      query[CategoryKeys.categoryId] = categoryId;
    }
    if (scope != null && scope.isNotEmpty) {
      query[AiKeys.scope] = scope;
    }
    if (search != null && search.trim().isNotEmpty) {
      query[AiKeys.search] = search.trim();
    }
    final response = await _api.get(
      ServerRoutes.aiRooms,
      query: query,
      showLoading: false,
    );
    return _api.parsePaginatedResponse<AiRoomModel>(
      response,
      AiRoomModel.fromJson,
    );
  }

  Future<ApiResponse<AiRoomModel>> createRoom(CreateRoomRequest request) async {
    final response = await _api.post(
      ServerRoutes.aiRooms,
      request.toJson(),
      showLoading: false,
    );
    return _api.parseResponse<AiRoomModel>(response, (data) {
      final record = data is Map && data[AiKeys.room] is Map
          ? data[AiKeys.room]
          : data;
      return ApiHelper.parseRecord<AiRoomModel>(record, AiRoomModel.fromJson) ??
          AiRoomModel.fromJson(const {});
    });
  }

  Future<ApiResponse<AiRoomModel>> renameRoom(
    String roomId,
    String title,
  ) async {
    final response = await _api.put(
      ServerRoutes.aiRename,
      {'room_id': roomId, 'title': title},
      showLoading: false,
    );
    return _api.parseResponse<AiRoomModel>(response, (data) {
      final record = data is Map && data[AiKeys.room] is Map
          ? data[AiKeys.room]
          : data;
      return ApiHelper.parseRecord<AiRoomModel>(record, AiRoomModel.fromJson) ??
          AiRoomModel.fromJson(const {});
    });
  }

  Future<ApiResponse<AiRoomModel>> moveRoomSpace(
    String roomId,
    String? categoryId,
  ) async {
    final response = await _api.put(
      ServerRoutes.chatRoom(roomId),
      {CategoryKeys.categoryId: categoryId},
      showLoading: false,
    );
    return _api.parseResponse<AiRoomModel>(response, (data) {
      final record = data is Map && data[AiKeys.room] is Map
          ? data[AiKeys.room]
          : data;
      return ApiHelper.parseRecord<AiRoomModel>(record, AiRoomModel.fromJson) ??
          AiRoomModel.fromJson(const {});
    });
  }

  Future<ApiResponse<dynamic>> deleteRoom(String roomId) async {
    final response = await _api.delete(
      ServerRoutes.aiDeleteRoom(roomId),
      showLoading: false,
    );
    return _api.parseResponse(response, (data) => data);
  }

  // ============================================================
  // AI ACTIONS (summarize / translate / analyze)
  // ============================================================
  Future<ApiResponse<Map<String, dynamic>>> summarize(
    String text, {
    String? atomId,
    String? categoryId,
    String? roomId,
    String? actionLabel,
  }) async {
    final response = await _api.post(
      ServerRoutes.aiSummarize,
      {
        if (text.isNotEmpty) 'text': text,
        if (atomId != null && atomId.isNotEmpty) 'atom_id': atomId,
        if (categoryId != null && categoryId.isNotEmpty)
          'category_id': categoryId,
        if (roomId != null && roomId.isNotEmpty) 'room_id': roomId,
        if (actionLabel != null && actionLabel.isNotEmpty)
          'action_label': actionLabel,
      },
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => data is Map ? Map<String, dynamic>.from(data) : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> translate(
    String text, {
    String language = 'en',
  }) async {
    final response = await _api.post(
      ServerRoutes.aiTranslate,
      {'text': text, 'language': language},
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => data is Map ? Map<String, dynamic>.from(data) : {},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> analyze(
    String text, {
    String? type,
  }) async {
    final response = await _api.post(
      ServerRoutes.aiAnalyze,
      {'text': text, if (type != null && type.isNotEmpty) 'type': type},
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => data is Map ? Map<String, dynamic>.from(data) : {},
    );
  }

  // ============================================================
  // STRUCTURED AI ACTIONS (decisions / tasks / report)
  // ============================================================
  Future<ApiResponse<Map<String, dynamic>>> extractDecisions(
    String text, {
    String? atomId,
    String? categoryId,
    String? roomId,
    String? actionLabel,
  }) => _structured(
    ServerRoutes.aiDecisions,
    text,
    atomId: atomId,
    categoryId: categoryId,
    roomId: roomId,
    actionLabel: actionLabel,
  );

  Future<ApiResponse<Map<String, dynamic>>> generateTasks(
    String text, {
    String? atomId,
    String? categoryId,
    String? roomId,
    String? actionLabel,
  }) => _structured(
    ServerRoutes.aiTasks,
    text,
    atomId: atomId,
    categoryId: categoryId,
    roomId: roomId,
    actionLabel: actionLabel,
  );

  Future<ApiResponse<Map<String, dynamic>>> generateReport(
    String text, {
    String? atomId,
    String? categoryId,
    String? roomId,
    String? actionLabel,
  }) => _structured(
    ServerRoutes.aiReport,
    text,
    atomId: atomId,
    categoryId: categoryId,
    roomId: roomId,
    actionLabel: actionLabel,
  );

  Future<ApiResponse<Map<String, dynamic>>> _structured(
    String url,
    String text, {
    String? atomId,
    String? categoryId,
    String? roomId,
    String? actionLabel,
  }) async {
    final response = await _api.post(
      url,
      {
        if (text.isNotEmpty) 'text': text,
        if (atomId != null && atomId.isNotEmpty) 'atom_id': atomId,
        if (categoryId != null && categoryId.isNotEmpty)
          'category_id': categoryId,
        if (roomId != null && roomId.isNotEmpty) 'room_id': roomId,
        if (actionLabel != null && actionLabel.isNotEmpty)
          'action_label': actionLabel,
      },
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => data is Map ? Map<String, dynamic>.from(data) : {},
    );
  }

  /// POST /v1/ai/voice-command - routes natural speech into an in-app route
  /// or an Ask AtomicOS query with the best-matching CEO AI profile.
  Future<VoiceCommandResult> routeVoiceCommand(String transcript) async {
    final clean = transcript.trim();
    if (clean.isEmpty) {
      return const VoiceCommandResult(action: AiVoiceCommandAction.ask, prompt: '');
    }
    try {
      final response = await _api.post(
        ServerRoutes.aiVoiceCommand,
        {AiKeys.transcript: clean},
        showLoading: false,
      );
      final parsed = _api.parseResponse<VoiceCommandResult>(response, (data) {
        final raw = data is Map && data[AiKeys.command] is Map
            ? Map<String, dynamic>.from(data[AiKeys.command] as Map)
            : (data is Map
                  ? Map<String, dynamic>.from(data)
                  : const <String, dynamic>{});
        return VoiceCommandResult.fromJson(raw, fallbackPrompt: clean);
      });
      if (parsed.success && parsed.data != null) {
        return parsed.data!;
      }
    } catch (_) {}
    return VoiceCommandResult(action: AiVoiceCommandAction.ask, prompt: clean);
  }
}
