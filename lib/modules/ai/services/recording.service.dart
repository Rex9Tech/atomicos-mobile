import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';

import '../models/models.dart';

class RecordingService extends GetxService {
  late final ApiService _api;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  /// POST /v1/recordings/:id/reprocess - re-runs the AI summary when it never
  /// landed. Success/failure messages come from the server and are
  /// user-facing ("Summary is being generated again" / "Nothing to
  /// reprocess for this recording").
  Future<ApiResponse<RecordingModel>> reprocess(String id) async {
    final response = await _api.post(
      ServerRoutes.recordingReprocess(id),
      null,
      showLoading: false,
    );
    return _api.parseResponse<RecordingModel>(
      response,
      (data) => RecordingModel.fromJson(
        Map<String, dynamic>.from((data as Map)['recording'] as Map),
      ),
    );
  }

  /// POST /v1/recordings/:id/upload-failed - reports a client upload failure
  /// so admins are alerted and terminal failures still summarize saved text.
  Future<ApiResponse<RecordingModel>> reportUploadFailed(
    String id, {
    required String reason,
    int? statusCode,
    int? fileSizeBytes,
    int? durationSecs,
    bool? terminal,
  }) async {
    final response = await _api.post(
      ServerRoutes.recordingUploadFailed(id),
      {
        RecordingKeys.reason: reason,
        RecordingKeys.statusCode: ?statusCode,
        RecordingKeys.fileSizeBytes: ?fileSizeBytes,
        RecordingKeys.durationSecs: ?durationSecs,
        RecordingKeys.terminal: ?terminal,
      },
      showLoading: false,
    );
    return _parse(response);
  }

  /// POST /v1/recordings - start a recording session.
  Future<ApiResponse<RecordingModel>> start(
    String title, {
    String? language,
    List<Map<String, dynamic>>? contacts,
  }) async {
    final response = await _api.post(
      ServerRoutes.recordings,
      {
        RecordingKeys.title: title,
        RecordingKeys.language: ?language,
        if (contacts != null && contacts.isNotEmpty)
          RecordingKeys.contacts: contacts,
      },
      showLoading: false,
    );
    return _parse(response);
  }

  /// GET /v1/recordings/:id - poll status.
  Future<ApiResponse<RecordingModel>> getRecording(String id) async {
    final response = await _api.get(ServerRoutes.recordingDetail(id));
    return _parse(response);
  }

  /// PUT /v1/recordings/:id - pause/resume/update.
  Future<ApiResponse<RecordingModel>> updateRecording(
    String id, {
    String? status,
    int? durationSecs,
  }) async {
    final response = await _api.put(
      ServerRoutes.recordingDetail(id),
      {
        RecordingKeys.recording: {
          RecordingKeys.status: ?status,
          RecordingKeys.durationSecs: ?durationSecs,
        },
      },
      showLoading: false,
    );
    return _parse(response);
  }

  /// POST /v1/recordings/:id/transcripts - incrementally persists transcript
  /// deltas during long live meetings so Postgres always holds a backup.
  Future<ApiResponse<Map<String, dynamic>>> appendTranscripts(
    String id, {
    required int sequenceIndex,
    String? text,
    int? startedAtSecs,
    int? endedAtSecs,
    List<Map<String, dynamic>>? segments,
  }) async {
    final response = await _api.post(
      ServerRoutes.recordingTranscripts(id),
      {
        RecordingKeys.sequenceIndex: sequenceIndex,
        RecordingKeys.text: ?text,
        RecordingKeys.startedAtSecs: ?startedAtSecs,
        RecordingKeys.endedAtSecs: ?endedAtSecs,
        if (segments != null && segments.isNotEmpty)
          RecordingKeys.segments: segments,
      },
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }

  /// POST /v1/recordings/:id/segments - registers an uploaded 5-minute audio
  /// segment so Core can merge multi-hour sessions without buffering locally.
  Future<ApiResponse<Map<String, dynamic>>> registerSegment(
    String id, {
    required String assetId,
    required int sequenceIndex,
    int? durationSecs,
    int? startedAtSecs,
    int? endedAtSecs,
    bool isFinal = false,
  }) async {
    final response = await _api.post(
      ServerRoutes.recordingSegments(id),
      {
        RecordingKeys.assetId: assetId,
        RecordingKeys.sequenceIndex: sequenceIndex,
        RecordingKeys.durationSecs: ?durationSecs,
        RecordingKeys.startedAtSecs: ?startedAtSecs,
        RecordingKeys.endedAtSecs: ?endedAtSecs,
        if (isFinal) RecordingKeys.isFinal: true,
      },
      showLoading: false,
    );
    return _api.parseResponse<Map<String, dynamic>>(
      response,
      (data) => data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }

  /// POST /v1/recordings/:id/finish - end and turn into an Atom. The live
  /// transcript captured on the device (and any note) ride along so the atom
  /// is created with real content.
  Future<ApiResponse<RecordingModel>> finish(
    String id, {
    int? durationSecs,
    bool? hasAudio,
    bool? segmentsComplete,
    String? language,
    String? transcript,
    String? note,
    List<Map<String, dynamic>>? segments,
    List<Map<String, dynamic>>? contacts,
  }) async {
    final response = await _api.post(
      ServerRoutes.recordingFinish(id),
      {
        RecordingKeys.durationSecs: ?durationSecs,
        RecordingKeys.hasAudio: ?hasAudio,
        RecordingKeys.segmentsComplete: ?segmentsComplete,
        RecordingKeys.language: ?language,
        RecordingKeys.transcript: ?transcript,
        RecordingKeys.note: ?note,
        RecordingKeys.segments: ?segments,
        if (contacts != null && contacts.isNotEmpty)
          RecordingKeys.contacts: contacts,
      },
      showLoading: false,
    );
    return _parse(response);
  }

  ApiResponse<RecordingModel> _parse(Response response) {
    return _api.parseResponse<RecordingModel>(response, (data) {
      final record = data is Map && data[RecordingKeys.recording] is Map
          ? data[RecordingKeys.recording]
          : data;
      return ApiHelper.parseRecord<RecordingModel>(
            record,
            RecordingModel.fromJson,
          ) ??
          RecordingModel.fromJson(const {});
    });
  }
}
