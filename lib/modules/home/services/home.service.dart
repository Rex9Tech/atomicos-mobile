import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/recap/data/models/atom_recap.model.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';

import '../data/models/models.dart';

class HomeService extends GetxService {
  late final ApiService _api;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  /// GET /v1/atoms - recent list with optional search/filter/pagination.
  Future<PaginatedResponse<AtomModel>> getAtoms({
    int? page,
    int? limit,
    String? search,
    String? status,
    String? source,
    String? categoryId,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page.toString();
    if (limit != null) query[ApiKeys.limit] = limit.toString();
    if (search != null && search.isNotEmpty) query[AtomKeys.search] = search;
    if (status != null && status.isNotEmpty) query[AtomKeys.status] = status;
    if (source != null && source.isNotEmpty) query[AtomKeys.source] = source;
    if (categoryId != null && categoryId.isNotEmpty) {
      query[CategoryKeys.categoryId] = categoryId;
    }

    final response = await _api.get(
      ServerRoutes.atoms,
      query: query,
      // Silent: the home surface renders its own skeleton, and socket-driven
      // refreshes (atom_updated etc.) must never flash a blocking overlay.
      showLoading: false,
    );
    return _api.parsePaginatedResponse<AtomModel>(
      response,
      (data) => AtomModel.fromJson(Map<String, dynamic>.from(data as Map)),
    );
  }

  /// GET /v1/atoms/:id - single atom.
  Future<ApiResponse<AtomModel>> getAtom(String id) async {
    final response = await _api.get(
      ServerRoutes.atomDetail(id),
      // Silent: the details surface has its own states; reloading the atom
      // after an upload must not cover the page with the global scrim.
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// POST /v1/atoms/:id/assets - attach an already-uploaded asset to the atom.
  Future<ApiResponse<AtomAssetModel>> attachAsset({
    required String atomId,
    required String assetId,
  }) async {
    final response = await _api.post(
      ServerRoutes.atomAssets(atomId),
      {AtomKeys.assetId: assetId},
      showLoading: false,
    );
    return _api.parseResponse<AtomAssetModel>(response, (data) {
      final record = data is Map && data[AssetKeys.asset] is Map
          ? data[AssetKeys.asset]
          : data;
      return ApiHelper.parseRecord<AtomAssetModel>(
            record,
            AtomAssetModel.fromJson,
          ) ??
          AtomAssetModel.fromJson(const {});
    });
  }

  /// PUT /v1/atoms/:id - rename an atom.
  Future<ApiResponse<AtomModel>> renameAtom({
    required String atomId,
    required String title,
  }) async {
    final response = await _api.put(
      ServerRoutes.atomDetail(atomId),
      {
        AtomKeys.atom: {AtomKeys.title: title},
      },
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// PUT /v1/atoms/:id - saves the atom's note (empty input clears it).
  Future<ApiResponse<AtomModel>> saveNote({
    required String atomId,
    required String note,
  }) async {
    final response = await _api.put(
      ServerRoutes.atomDetail(atomId),
      {
        AtomKeys.atom: {AtomKeys.note: note},
      },
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// GET /v1/atoms/:id/speaker-suggestions - AI-extracted speaker names/roles
  /// from the atom's transcript (cached server-side).
  Future<List<String>> getSpeakerSuggestions(String atomId) async {
    try {
      final response = await _api.get(
        ServerRoutes.atomSpeakerSuggestions(atomId),
      );
      final parsed = _api.parseResponse<List<String>>(response, (data) {
        if (data is Map && data['suggestions'] is List) {
          return (data['suggestions'] as List)
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
        }
        return const <String>[];
      });
      return parsed.success ? (parsed.data ?? const <String>[]) : const <String>[];
    } catch (_) {
      return const <String>[];
    }
  }

  /// PUT /v1/atoms/:id - updates transcript segments (e.g., speaker renames).
  Future<ApiResponse<AtomModel>> updateTranscriptSegments({
    required String atomId,
    required List<Map<String, dynamic>> segments,
  }) async {
    final response = await _api.put(
      ServerRoutes.atomDetail(atomId),
      {
        AtomKeys.atom: {AtomKeys.transcriptSegments: segments},
      },
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// POST /v1/atoms/:id/speakers/assign - relabels speaker, binds owner or
  /// contact identity, and learns voice profile from the recording audio.
  Future<ApiResponse<AtomModel>> assignSpeaker({
    required String atomId,
    required String oldSpeaker,
    required String newSpeaker,
    bool isOwner = false,
    String? email,
    String? contactId,
    int? segmentIndex,
    bool applyToAll = true,
  }) async {
    final cleanEmail = email?.trim();
    final cleanContactId = contactId?.trim();
    final body = <String, dynamic>{
      AtomKeys.oldSpeaker: oldSpeaker,
      AtomKeys.newSpeaker: newSpeaker,
      AtomKeys.isOwner: isOwner,
      AtomKeys.applyToAll: applyToAll,
      if (cleanEmail != null && cleanEmail.isNotEmpty) AtomKeys.email: cleanEmail,
      if (cleanContactId != null && cleanContactId.isNotEmpty)
        AtomKeys.contactId: cleanContactId,
      AtomKeys.segmentIndex: ?segmentIndex,
    };
    final response = await _api.post(
      ServerRoutes.atomAssignSpeaker(atomId),
      body,
      showLoading: false,
    );
    return _parseAtomResponse(response);
  }

  /// PUT /v1/atoms/:id - sets (or clears, with a null [categoryId]) this
  /// atom's category. Explicit null is sent so the server sees the change.
  Future<ApiResponse<AtomModel>> setCategory({
    required String atomId,
    required String? categoryId,
  }) async {
    final response = await _api.put(
      ServerRoutes.atomDetail(atomId),
      {
        AtomKeys.atom: {CategoryKeys.categoryId: categoryId},
      },
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// PUT /v1/atoms/:id - sets (or clears, with a null [meetingStartedAt])
  /// this atom's meeting start date. Explicit null is sent so the server sees
  /// the clear; nothing touches the device calendar.
  Future<ApiResponse<AtomModel>> setMeetingDate({
    required String atomId,
    required String? meetingStartedAt,
  }) async {
    final response = await _api.put(
      ServerRoutes.atomDetail(atomId),
      {
        AtomKeys.atom: {AtomKeys.meetingStartedAt: meetingStartedAt},
      },
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// DELETE /v1/atoms/:id - soft-removes the atom from the user's library.
  Future<ApiResponse<dynamic>> deleteAtom(String atomId) async {
    final response = await _api.delete(
      ServerRoutes.atomDetail(atomId),
      showLoading: false,
    );
    return _api.parseResponse(response, (data) => data);
  }

  /// GET /v1/atoms/recap - activity summary metrics (week / month / year).
  Future<ApiResponse<AtomRecapModel>> getRecap({String period = 'week'}) async {
    final response = await _api.get(
      ServerRoutes.atomRecap,
      query: {AtomKeys.period: period},
      showLoading: false,
    );
    return _api.parseResponse<AtomRecapModel>(response, (data) {
      final record = data is Map && data[AtomKeys.recap] is Map
          ? data[AtomKeys.recap]
          : data;
      return ApiHelper.parseRecord<AtomRecapModel>(
            record,
            AtomRecapModel.fromJson,
          ) ??
          AtomRecapModel.fromJson(const {});
    });
  }

  /// POST /v1/atoms/prep-brief - 30-second pre-meeting prep brief.
  Future<ApiResponse<PrepBriefModel>> getPrepBrief({
    required String title,
    List<String> contacts = const [],
    String? startAt,
  }) async {
    final response = await _api.post(
      ServerRoutes.atomPrepBrief,
      {
        AtomKeys.title: title,
        if (contacts.isNotEmpty) AtomKeys.contacts: contacts,
        if (startAt != null && startAt.isNotEmpty) AtomKeys.startAt: startAt,
      },
      showLoading: false,
    );
    return _api.parseResponse<PrepBriefModel>(response, (data) {
      final record = data is Map && data[AtomKeys.prepBrief] is Map
          ? data[AtomKeys.prepBrief]
          : data;
      return ApiHelper.parseRecord<PrepBriefModel>(
            record,
            PrepBriefModel.fromJson,
          ) ??
          PrepBriefModel.fromJson(const {});
    });
  }

  /// GET /v1/atoms/reminders - lists reminders across all user atoms.
  Future<ApiResponse<List<Map<String, dynamic>>>> getReminders({
    String status = 'confirmed',
  }) async {
    final response = await _api.get(
      ServerRoutes.atomReminders,
      query: {'status': status},
      showLoading: false,
    );
    return _api.parseResponse<List<Map<String, dynamic>>>(response, (data) {
      final raw = data is Map ? data[AtomKeys.reminders] : data;
      if (raw is! List) return const <Map<String, dynamic>>[];
      return raw
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList(growable: false);
    });
  }

  /// PUT /v1/atoms/:id/reminders/:reminder_id - toggle checklist item.
  Future<ApiResponse<AtomModel>> toggleReminder({
    required String atomId,
    required String reminderId,
    required bool completed,
  }) => updateReminder(
    atomId: atomId,
    reminderId: reminderId,
    completed: completed,
  );

  /// PUT /v1/atoms/:id/reminders/:reminder_id - update reminder state, title, or UTC schedule.
  Future<ApiResponse<AtomModel>> updateReminder({
    required String atomId,
    required String reminderId,
    bool? completed,
    String? status,
    String? title,
    String? dueAtUtc,
  }) async {
    final body = <String, dynamic>{
      AtomKeys.completed: ?completed,
      AtomKeys.status: ?status,
      AtomKeys.title: ?title,
      AtomKeys.dueAt: ?dueAtUtc,
    };
    final response = await _api.put(
      ServerRoutes.atomReminder(atomId, reminderId),
      body,
      showLoading: false,
    );
    return _parseAtomResponse(response);
  }

  /// PUT /v1/atoms/:id/reminders/confirm - confirm or dismiss proposed reminders.
  Future<ApiResponse<AtomModel>> confirmReminders({
    required String atomId,
    List<String>? confirmIds,
    List<String>? dismissIds,
  }) async {
    final body = <String, dynamic>{
      AtomKeys.confirmIds: ?confirmIds,
      AtomKeys.dismissIds: ?dismissIds,
    };
    final response = await _api.put(
      ServerRoutes.atomRemindersConfirm(atomId),
      body,
      showLoading: false,
    );
    return _parseAtomResponse(response);
  }

  ApiResponse<AtomModel> _parseAtomResponse(Response<dynamic> response) {
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// POST /v1/atoms/:id/follow-up-draft - draft ready-to-send follow-up message.
  Future<ApiResponse<FollowUpDraftModel>> generateFollowUpDraft({
    required String atomId,
  }) async {
    final response = await _api.post(
      ServerRoutes.atomFollowUpDraft(atomId),
      const {},
      showLoading: false,
    );
    return _api.parseResponse<FollowUpDraftModel>(response, (data) {
      final record = data is Map && data[AtomKeys.draft] is Map
          ? data[AtomKeys.draft]
          : data;
      return ApiHelper.parseRecord<FollowUpDraftModel>(
            record,
            FollowUpDraftModel.fromJson,
          ) ??
          FollowUpDraftModel.fromJson(const {});
    });
  }

  /// POST /v1/atoms/:id/share - enable public read-only sharing on this atom.
  Future<ApiResponse<AtomModel>> enableShare({required String atomId}) async {
    final response = await _api.post(
      ServerRoutes.atomShare(atomId),
      const {},
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// DELETE /v1/atoms/:id/share - disable public sharing on this atom.
  Future<ApiResponse<AtomModel>> revokeShare({required String atomId}) async {
    final response = await _api.delete(
      ServerRoutes.atomShare(atomId),
      showLoading: false,
    );
    return _api.parseResponse<AtomModel>(response, (data) {
      final record = data is Map && data[AtomKeys.atom] is Map
          ? data[AtomKeys.atom]
          : data;
      return ApiHelper.parseRecord<AtomModel>(record, AtomModel.fromJson) ??
          AtomModel.fromJson(const {});
    });
  }

  /// GET /v1/contacts/:id - fetches contact details and linked kept atoms.
  Future<ApiResponse<ContactDetailModel>> getContactDetail(
    String contactId,
  ) async {
    final response = await _api.get(
      ServerRoutes.contactDetail(contactId),
      showLoading: false,
    );
    return _api.parseResponse<ContactDetailModel>(response, (data) {
      final record = data is Map && data['contact'] is Map
          ? data['contact']
          : data;
      return ApiHelper.parseRecord<ContactDetailModel>(
            record,
            ContactDetailModel.fromJson,
          ) ??
          ContactDetailModel.fromJson(const {});
    });
  }
}
