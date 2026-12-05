// lib/modules/feedback/services/feedback.service.dart
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import '../models/feedback.model.dart';

class FeedbackService extends GetxService {
  late final ApiService _api;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  /// Fetch the configured one-time feedback reward in customer credits (0 when disabled).
  Future<int> fetchFeedbackRewardCredits() async {
    try {
      final response = await _api.get(
        ServerRoutes.publicSettings,
        showLoading: false,
      );
      final parsed = _api.parseResponse<int>(response, (data) {
        if (data is Map) {
          final enabled = data['feedback_reward_enabled'] == true;
          if (!enabled) return 0;
          final raw = data['feedback_reward_credits'];
          if (raw is num) return raw.toInt();
          return int.tryParse(raw?.toString() ?? '') ?? 0;
        }
        return 0;
      });
      return parsed.success ? (parsed.data ?? 0) : 0;
    } catch (_) {
      return 0;
    }
  }

  /// Submit feedback (guest or authenticated)
  Future<ApiResponse<FeedbackModel>> submitFeedback(
      Map<String, dynamic> data) async {
    final response = await _api.post(
      ServerRoutes.feedbacks,
      {FeedbackKeys.feedback: data},
      showLoading: false,
    );

    return _api.parseRecord<FeedbackModel>(
      response,
      FeedbackModel.fromJson,
    );
  }

  /// Fetch authenticated user's submitted feedbacks
  Future<PaginatedResponse<FeedbackModel>> getFeedbacks({
    int? page,
    int? limit,
  }) async {
    final query = <String, dynamic>{};
    if (page != null) query[ApiKeys.page] = page;
    if (limit != null) query[ApiKeys.limit] = limit;

    final response = await _api.get(ServerRoutes.feedbacks, query: query);

    return _api.parsePagyList<FeedbackModel>(
      response,
      FeedbackModel.fromJson,
    );
  }
}
