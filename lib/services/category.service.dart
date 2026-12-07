// lib/services/category.service.dart
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/home/data/models/category.model.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';

/// Shared atom-category taxonomy.
///
/// Everyone reads it (home chips, create-flow picker); only admins create or
/// delete (via the settings → Categories screen). All calls are silent -
/// surfaces render whatever is already loaded and refresh in place.
class CategoryService extends GetxService {
  late final ApiService _api;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxBool isAdmin = false.obs;
  final RxBool isLoading = false.obs;
  final RxBool hasLoaded = false.obs;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
  }

  /// True while the framework is building/laying out the current frame - Rx
  /// writes are not allowed then.
  bool get _inBuildPhase {
    final phase = WidgetsBinding.instance.schedulerPhase;
    return phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks;
  }

  /// GET /v1/categories
  Future<ApiResponse<List<CategoryModel>>> list() async {
    final response = await _api.get(
      ServerRoutes.categories,
      showLoading: false,
    );
    return _api.parseResponse<List<CategoryModel>>(
      response,
      (data) => ApiHelper.parseList<CategoryModel>(
        data,
        CategoryModel.fromJson,
      ),
    );
  }

  /// Silent refresh into [categories] - chips keep their last state on failure.
  ///
  /// Callers include route `onInit`s (they run while the page is still
  /// building), and the first Rx write here would throw "markNeedsBuild
  /// during build" - defer to after the frame in that case.
  Future<void> refresh() async {
    if (isLoading.value) return;
    if (_inBuildPhase) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        refresh();
      });
      return;
    }
    isLoading.value = true;
    try {
      final result = await list();
      if (result.success) {
        categories.assignAll(result.data ?? const []);
        hasLoaded.value = true;
      }
    } catch (_) {
      // Best-effort.
    } finally {
      isLoading.value = false;
    }
  }

  /// The category with [id] from the current list, or null when it is not
  /// loaded/known (foreign ids and the uncategorized case both return null).
  CategoryModel? byId(String? id) {
    // `.toList()` registers with Obx; assigning the RxList alone does not.
    final list = categories.toList();
    if (id == null || id.isEmpty) return null;
    for (final category in list) {
      if (category.id == id) return category;
    }
    return null;
  }

  /// GET /v1/users/current/iam - gates the admin-only management screen.
  /// Cached: subsequent calls are no-ops unless [force] is set.
  bool _iamLoaded = false;
  Future<void> loadIam({bool force = false}) async {
    if (_iamLoaded && !force) return;
    try {
      final response = await _api.get(
        ServerRoutes.currentUserIam,
        showLoading: false,
      );
      final data = response.body is Map
          ? Map<String, dynamic>.from(response.body as Map)[ApiKeys.data]
          : null;
      final payload = data is Map ? Map<String, dynamic>.from(data) : null;
      isAdmin.value = payload?[CategoryKeys.isAdmin] == true;
      _iamLoaded = true;
    } catch (_) {
      isAdmin.value = false;
    }
  }

  /// POST /v1/categories - the CURRENT USER's own list (every user manages
  /// their own; no admin gate).
  Future<ApiResponse<CategoryModel>> create(String name) async {
    final response = await _api.post(
      ServerRoutes.categories,
      {
        CategoryKeys.category: {CategoryKeys.name: name},
      },
      showLoading: false,
    );
    return _api.parseResponse<CategoryModel>(response, (data) {
      final record = data is Map && data[CategoryKeys.category] is Map
          ? data[CategoryKeys.category]
          : data;
      return ApiHelper.parseRecord<CategoryModel>(
            record,
            CategoryModel.fromJson,
          ) ??
          const CategoryModel(id: '', name: '');
    });
  }

  /// DELETE /v1/categories/:id (soft discard server-side).
  Future<ApiResponse<CategoryModel>> delete(String id) async {
    final response = await _api.delete(
      ServerRoutes.category(id),
      showLoading: false,
    );
    return _api.parseResponse<CategoryModel>(
      response,
      (_) => CategoryModel(id: id, name: ''),
    );
  }
}
