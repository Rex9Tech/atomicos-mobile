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
import 'package:atomicos_mobile/services/offline_cache.service.dart';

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

  OfflineCacheService? get _cache =>
      Get.isRegistered<OfflineCacheService>()
          ? Get.find<OfflineCacheService>()
          : null;

  @override
  void onInit() {
    super.onInit();
    _api = Get.find<ApiService>();
    final cached = _cache?.getCachedCategories() ?? const [];
    if (cached.isNotEmpty) {
      categories.assignAll(cached);
      hasLoaded.value = true;
    }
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
        final next = result.data ?? const <CategoryModel>[];
        categories.assignAll(next);
        hasLoaded.value = true;
        _cache?.cacheCategories(next);
      } else if (categories.isEmpty) {
        final cached = _cache?.getCachedCategories() ?? const [];
        if (cached.isNotEmpty) {
          categories.assignAll(cached);
          hasLoaded.value = true;
        }
      }
    } catch (_) {
      // Best-effort.
    } finally {
      isLoading.value = false;
    }
  }

  /// The default General Space, if loaded.
  CategoryModel? get generalCategory {
    for (final category in categories) {
      if (category.isGeneral) return category;
    }
    return null;
  }

  /// User-created/specific Spaces excluding General.
  List<CategoryModel> get nonGeneralCategories =>
      categories.where((c) => !c.isGeneral).toList(growable: false);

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

  /// Adds [category] to the local list if not already present (Law M10).
  void addLocal(CategoryModel category) {
    if (category.id.isEmpty) return;
    if (categories.any((c) => c.id == category.id)) return;
    categories.add(category);
    hasLoaded.value = true;
    _cache?.cacheCategories(categories.toList(growable: false));
  }

  /// Removes the category with [id] from the local list (Law M10).
  void removeLocal(String id) {
    if (id.isEmpty) return;
    categories.removeWhere((c) => c.id == id);
    _cache?.cacheCategories(categories.toList(growable: false));
  }

  /// Adjusts [atomsCount] in-place for [categoryId] by [delta] (clamped >= 0).
  void adjustAtomCount(String? categoryId, int delta) {
    if (categoryId == null || categoryId.isEmpty || delta == 0) return;
    final index = categories.indexWhere((c) => c.id == categoryId);
    if (index == -1) return;
    final current = categories[index];
    final nextCount = (current.atomsCount + delta).clamp(0, 1 << 30);
    categories[index] = current.copyWith(atomsCount: nextCount);
    _cache?.cacheCategories(categories.toList(growable: false));
  }

  /// Adjusts [roomsCount] in-place for [categoryId] by [delta] (clamped >= 0).
  void adjustRoomCount(String? categoryId, int delta) {
    if (categoryId == null || categoryId.isEmpty || delta == 0) return;
    final index = categories.indexWhere((c) => c.id == categoryId);
    if (index == -1) return;
    final current = categories[index];
    final nextCount = (current.roomsCount + delta).clamp(0, 1 << 30);
    categories[index] = current.copyWith(roomsCount: nextCount);
    _cache?.cacheCategories(categories.toList(growable: false));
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
    final parsed = _api.parseResponse<CategoryModel>(response, (data) {
      final record = data is Map && data[CategoryKeys.category] is Map
          ? data[CategoryKeys.category]
          : data;
      return ApiHelper.parseRecord<CategoryModel>(
            record,
            CategoryModel.fromJson,
          ) ??
          const CategoryModel(id: '', name: '');
    });
    if (parsed.success && parsed.data != null && parsed.data!.id.isNotEmpty) {
      addLocal(parsed.data!);
    }
    return parsed;
  }

  /// PUT /v1/categories/:id - renames an existing Space in-place (Law M10).
  Future<ApiResponse<CategoryModel>> rename(String id, String name) async {
    final response = await _api.put(
      ServerRoutes.category(id),
      {
        CategoryKeys.category: {CategoryKeys.name: name},
      },
      showLoading: false,
    );
    final parsed = _api.parseResponse<CategoryModel>(response, (data) {
      final record = data is Map && data[CategoryKeys.category] is Map
          ? data[CategoryKeys.category]
          : data;
      return ApiHelper.parseRecord<CategoryModel>(
            record,
            CategoryModel.fromJson,
          ) ??
          CategoryModel(id: id, name: name);
    });
    if (parsed.success && parsed.data != null) {
      final index = categories.indexWhere((c) => c.id == id);
      if (index != -1) {
        final existing = categories[index];
        categories[index] = existing.copyWith(
          name: parsed.data!.name.isNotEmpty ? parsed.data!.name : name,
          slug: parsed.data!.slug.isNotEmpty ? parsed.data!.slug : existing.slug,
        );
        _cache?.cacheCategories(categories.toList(growable: false));
      }
    }
    return parsed;
  }

  /// DELETE /v1/categories/:id (soft discard server-side).
  Future<ApiResponse<CategoryModel>> delete(String id) async {
    final response = await _api.delete(
      ServerRoutes.category(id),
      showLoading: false,
    );
    final parsed = _api.parseResponse<CategoryModel>(
      response,
      (_) => CategoryModel(id: id, name: ''),
    );
    if (parsed.success) {
      removeLocal(id);
    }
    return parsed;
  }
}
