// lib/modules/molecule/controllers/molecule.controller.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/modules/home/home.dart';
import 'package:atomicos_mobile/services/services.dart';

/// Drives a single molecule's screen: the atoms organised into it, with
/// infinite scroll. Page-owned (created by the MoleculePage State) so a quick
/// exit → re-enter can never reuse a dying instance; [active] is the handle
/// other modules refresh (socket events, atom changes).
class MoleculeController extends GetxController {
  MoleculeController({required this.moleculeId, required this.moleculeName});

  static MoleculeController? active;
  MoleculeController? _previousActive;

  final String moleculeId;
  final String moleculeName;
  late final RxString name = moleculeName.obs;

  final HomeService _home = Get.find<HomeService>();
  OfflineCacheService? get _cache =>
      Get.isRegistered<OfflineCacheService>()
          ? Get.find<OfflineCacheService>()
          : null;
  bool get _isOffline =>
      Get.isRegistered<NetworkService>() &&
      !Get.find<NetworkService>().isOnline.value;

  final RxList<AtomModel> atoms = <AtomModel>[].obs;
  final RxInt totalCount = 0.obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = true.obs;
  final RxBool hasError = false.obs;

  int _currentPage = 1;
  static const int _pageSize = 20;
  static const int _loadAttempts = 3;
  static const Duration _retryBackoff = Duration(milliseconds: 800);

  @override
  void onInit() {
    super.onInit();
    _previousActive = active;
    active = this;
    if (Get.isRegistered<CategoryService>()) {
      final cached = Get.find<CategoryService>().categories
          .firstWhereOrNull((c) => c.id == moleculeId);
      if (cached != null) {
        totalCount.value = cached.atomsCount;
      }
    }
    if (Get.testMode) return;
    // Deferred one frame: the controller is created while the route's first
    // build is still running; Rx writes inside a build phase trip flutter's
    // markNeedsBuild guard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isClosed) return;
      reload();
    });
  }

  @override
  void onClose() {
    if (active == this) {
      active = (_previousActive != null && !_previousActive!.isClosed)
          ? _previousActive
          : null;
    }
    super.onClose();
  }

  /// Loads the molecule's first page of atoms, retrying transient cold-start
  /// failures quietly - the same tolerance the old home list had.
  /// When [silent] is true and items are already displayed, skips flashing
  /// the skeleton loader.
  Future<void> reload({bool silent = false}) async {
    if (moleculeId.isEmpty) {
      isLoading.value = false;
      hasError.value = true;
      return;
    }

    if (!silent || atoms.isEmpty) {
      final cached = _cache?.getCachedAtoms(categoryId: moleculeId) ?? const [];
      if (cached.isNotEmpty) {
        atoms.assignAll(cached);
        if (totalCount.value < cached.length) {
          totalCount.value = cached.length;
        }
        isLoading.value = false;
      } else {
        isLoading.value = true;
      }
    }
    hasError.value = false;

    if (_isOffline) {
      hasMore.value = false;
      isLoading.value = false;
      return;
    }

    for (var attempt = 1; attempt <= _loadAttempts; attempt++) {
      try {
        final result = await _home.getAtoms(
          page: 1,
          limit: _pageSize,
          categoryId: moleculeId,
        );
        atoms.assignAll(result.records);
        _cache?.cacheAtoms(result.records);
        totalCount.value = result.pagination?.totalCount ?? result.records.length;
        _currentPage = 1;
        hasMore.value =
            result.pagination?.hasNextPage ??
            (result.records.length >= _pageSize);
        hasError.value = false;
        isLoading.value = false;
        return;
      } catch (error) {
        debugPrint(
          '💠 [MoleculeController] reload attempt $attempt/$_loadAttempts: $error',
        );
        if (attempt < _loadAttempts && !_isOffline) {
          await Future<void>.delayed(_retryBackoff * attempt);
          continue;
        }
        if (atoms.isNotEmpty) {
          hasMore.value = false;
          hasError.value = false;
        } else {
          hasError.value = true;
        }
      }
    }

    isLoading.value = false;
  }

  /// Removes a deleted atom in-place without flashing skeletons or calling the
  /// list endpoint again (Law M10).
  void removeAtomLocal(String atomId) {
    _cache?.removeAtom(atomId);
    final before = atoms.length;
    atoms.removeWhere((a) => a.id == atomId);
    if (atoms.length < before && totalCount.value > 0) {
      totalCount.value = totalCount.value - 1;
    }
  }

  /// Updates an edited/renamed/moved atom in-place (or removes it when moved
  /// to another molecule) without reloading the list (Law M10).
  void updateAtomLocal(AtomModel updated) {
    _cache?.upsertAtom(updated);
    final index = atoms.indexWhere((a) => a.id == updated.id);
    if (updated.categoryId == moleculeId) {
      if (index != -1) {
        atoms[index] = updated;
      } else {
        atoms.insert(0, updated);
        totalCount.value = totalCount.value + 1;
      }
    } else if (index != -1) {
      atoms.removeAt(index);
      if (totalCount.value > 0) {
        totalCount.value = totalCount.value - 1;
      }
    }
  }

  /// Appends the next page - driven by infinite scroll. A failed page leaves
  /// the list untouched so the next scroll retries.
  Future<void> loadMore() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;

    isLoadingMore.value = true;
    final nextPage = _currentPage + 1;

    try {
      final result = await _home.getAtoms(
        page: nextPage,
        limit: _pageSize,
        categoryId: moleculeId,
      );

      // Guard against a reload that landed while this page was in flight.
      if (nextPage == _currentPage + 1) {
        atoms.addAll(result.records);
        _currentPage = nextPage;
      }
      if (result.pagination != null) {
        totalCount.value = result.pagination!.totalCount;
      } else if (atoms.length > totalCount.value) {
        totalCount.value = atoms.length;
      }
      hasMore.value =
          result.pagination?.hasNextPage ??
          (result.records.length >= _pageSize);
    } catch (error) {
      debugPrint('💠 [MoleculeController] loadMore page $nextPage failed: $error');
    } finally {
      isLoadingMore.value = false;
    }
  }
}
