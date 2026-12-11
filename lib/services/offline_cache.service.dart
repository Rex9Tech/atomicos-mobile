// lib/services/offline_cache.service.dart
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/data/models/category.model.dart';
import 'package:atomicos_mobile/modules/recap/data/models/atom_recap.model.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

/// Lightweight local cache for past atoms, neurons (categories), and recap
/// analytics so users can read recent history when offline.
///
/// Bounded to [maxCachedAtoms] (matching the first lazy-load page) to keep
/// local device storage small.
class OfflineCacheService extends GetxService {
  static const int maxCachedAtoms = 20;

  StorageService? get _storage =>
      Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;

  // ============================================================
  // ATOMS (most recent 20)
  // ============================================================

  List<AtomModel> _readAtomList() {
    final raw = _storage?.readRaw(StorageKeys.offlineAtomsCache);
    if (raw is! List) return const [];
    final items = <AtomModel>[];
    for (final entry in raw) {
      if (entry is Map) {
        final model = AtomModel.fromJson(Map<String, dynamic>.from(entry));
        if (model.id.isNotEmpty) {
          items.add(model);
        }
      }
    }
    return items;
  }

  void _writeAtomList(List<AtomModel> items) {
    final sorted = List<AtomModel>.from(items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final trimmed = sorted.length > maxCachedAtoms
        ? sorted.sublist(0, maxCachedAtoms)
        : sorted;
    _storage?.writeRaw(
      StorageKeys.offlineAtomsCache,
      trimmed.map((a) => a.toJson()).toList(growable: false),
    );
  }

  /// Preserves richer details (summary, transcript, notes, assets) when a
  /// summary-only list item arrives for the same atom id.
  AtomModel _mergeAtom(AtomModel? existing, AtomModel incoming) {
    if (existing == null) return incoming;
    return AtomModel(
      id: incoming.id,
      title: incoming.title.isNotEmpty ? incoming.title : existing.title,
      source: incoming.source.isNotEmpty ? incoming.source : existing.source,
      status: incoming.status.isNotEmpty ? incoming.status : existing.status,
      durationSecs: incoming.durationSecs ?? existing.durationSecs,
      participantsCount:
          incoming.participantsCount ?? existing.participantsCount,
      summaryBlocks: incoming.summaryBlocks.isNotEmpty
          ? incoming.summaryBlocks
          : existing.summaryBlocks,
      transcriptSegments: incoming.transcriptSegments.isNotEmpty
          ? incoming.transcriptSegments
          : existing.transcriptSegments,
      note: (incoming.note != null && incoming.note!.isNotEmpty)
          ? incoming.note
          : existing.note,
      roomId: incoming.roomId ?? existing.roomId,
      recordingStatus: incoming.recordingStatus ?? existing.recordingStatus,
      recordingId: incoming.recordingId ?? existing.recordingId,
      metadata: incoming.metadata.isNotEmpty
          ? incoming.metadata
          : existing.metadata,
      assets: incoming.assets.isNotEmpty ? incoming.assets : existing.assets,
      contacts:
          incoming.contacts.isNotEmpty ? incoming.contacts : existing.contacts,
      categoryId: incoming.categoryId ?? existing.categoryId,
      meetingStartedAt: incoming.meetingStartedAt ?? existing.meetingStartedAt,
      meetingEndedAt: incoming.meetingEndedAt ?? existing.meetingEndedAt,
      shareToken: incoming.shareToken ?? existing.shareToken,
      sharedAt: incoming.sharedAt ?? existing.sharedAt,
      shareUrl: incoming.shareUrl ?? existing.shareUrl,
      createdAt: incoming.createdAt.isNotEmpty
          ? incoming.createdAt
          : existing.createdAt,
      updatedAt: incoming.updatedAt.isNotEmpty
          ? incoming.updatedAt
          : existing.updatedAt,
    );
  }

  void cacheAtoms(List<AtomModel> incoming) {
    if (_storage == null || incoming.isEmpty) return;
    final byId = <String, AtomModel>{
      for (final item in _readAtomList()) item.id: item,
    };
    for (final atom in incoming) {
      if (atom.id.isEmpty) continue;
      byId[atom.id] = _mergeAtom(byId[atom.id], atom);
    }
    _writeAtomList(byId.values.toList());
  }

  void upsertAtom(AtomModel atom) {
    if (_storage == null || atom.id.isEmpty) return;
    final byId = <String, AtomModel>{
      for (final item in _readAtomList()) item.id: item,
    };
    byId[atom.id] = atom;
    _writeAtomList(byId.values.toList());
  }

  void removeAtom(String atomId) {
    if (_storage == null || atomId.isEmpty) return;
    final current = _readAtomList();
    final filtered = current.where((a) => a.id != atomId).toList();
    if (filtered.length != current.length) {
      _writeAtomList(filtered);
    }
  }

  List<AtomModel> getCachedAtoms({
    String? categoryId,
    String? source,
    int? limit,
  }) {
    var list = _readAtomList();
    if (categoryId != null && categoryId.isNotEmpty) {
      list = list.where((a) => a.categoryId == categoryId).toList();
    }
    if (source != null && source.isNotEmpty) {
      list = list.where((a) => a.source == source).toList();
    }
    if (limit != null && list.length > limit) {
      return list.sublist(0, limit);
    }
    return list;
  }

  AtomModel? getCachedAtom(String id) {
    if (id.isEmpty) return null;
    for (final atom in _readAtomList()) {
      if (atom.id == id) return atom;
    }
    return null;
  }

  // ============================================================
  // CATEGORIES (NEURONS)
  // ============================================================

  void cacheCategories(List<CategoryModel> list) {
    _storage?.writeRaw(
      StorageKeys.offlineCategoriesCache,
      list.map((c) => c.toJson()).toList(growable: false),
    );
  }

  List<CategoryModel> getCachedCategories() {
    final raw = _storage?.readRaw(StorageKeys.offlineCategoriesCache);
    if (raw is! List) return const [];
    final items = <CategoryModel>[];
    for (final entry in raw) {
      if (entry is Map) {
        final model = CategoryModel.fromJson(Map<String, dynamic>.from(entry));
        if (model.id.isNotEmpty) {
          items.add(model);
        }
      }
    }
    return items;
  }

  // ============================================================
  // RECAP ANALYTICS (per period: week / month / year)
  // ============================================================

  void cacheRecap(String period, AtomRecapModel recap) {
    final storage = _storage;
    if (storage == null) return;
    final raw = storage.readRaw(StorageKeys.offlineRecapCache);
    final map = raw is Map
        ? Map<String, dynamic>.from(
            raw.map((key, value) => MapEntry(key.toString(), value)),
          )
        : <String, dynamic>{};
    map[period] = recap.toJson();
    storage.writeRaw(StorageKeys.offlineRecapCache, map);
  }

  AtomRecapModel? getCachedRecap(String period) {
    final raw = _storage?.readRaw(StorageKeys.offlineRecapCache);
    if (raw is! Map) return null;
    final entry = raw[period];
    if (entry is! Map) return null;
    return AtomRecapModel.fromJson(Map<String, dynamic>.from(entry));
  }

  // ============================================================
  // CLEANUP (on sign-out / account switch)
  // ============================================================

  void clearAll() {
    final storage = _storage;
    if (storage == null) return;
    storage.removeRaw(StorageKeys.offlineAtomsCache);
    storage.removeRaw(StorageKeys.offlineCategoriesCache);
    storage.removeRaw(StorageKeys.offlineRecapCache);
  }
}
