import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/data/models/category.model.dart';
import 'package:atomicos_mobile/modules/recap/data/models/atom_recap.model.dart';
import 'package:atomicos_mobile/services/offline_cache.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../mocks/test_services.dart';

AtomModel _atom(
  String id, {
  String categoryId = 'cat_1',
  String createdAt = '2026-12-10T10:00:00Z',
  List<dynamic> summaryBlocks = const [],
}) {
  return AtomModel(
    id: id,
    title: 'Atom $id',
    source: 'meeting',
    status: 'completed',
    categoryId: categoryId,
    summaryBlocks: summaryBlocks,
    createdAt: createdAt,
    updatedAt: createdAt,
  );
}

void main() {
  late FakeStorageService storage;
  late OfflineCacheService cache;

  setUp(() {
    Get.testMode = true;
    storage = FakeStorageService();
    Get.put<StorageService>(storage);
    cache = OfflineCacheService();
    Get.put<OfflineCacheService>(cache);
  });

  tearDown(Get.reset);

  group('OfflineCacheService', () {
    test('caps cached atoms at maxCachedAtoms (20) sorted newest first', () {
      final items = List.generate(25, (i) {
        final day = (i + 1).toString().padLeft(2, '0');
        return _atom('id_$i', createdAt: '2026-12-10T10:$day:00Z');
      });

      cache.cacheAtoms(items);
      final stored = cache.getCachedAtoms();

      expect(stored.length, OfflineCacheService.maxCachedAtoms);
      expect(stored.first.id, 'id_24');
      expect(stored.last.id, 'id_5');
    });

    test('filters by categoryId and preserves richer detail fields on merge', () {
      cache.upsertAtom(
        _atom(
          'a1',
          categoryId: 'work',
          summaryBlocks: [
            {'type': 'paragraph', 'text': 'Full offline summary'},
          ],
        ),
      );
      cache.cacheAtoms([
        _atom('a1', categoryId: 'work', summaryBlocks: const []),
        _atom('a2', categoryId: 'personal'),
      ]);

      final workAtoms = cache.getCachedAtoms(categoryId: 'work');
      expect(workAtoms.length, 1);
      expect(workAtoms.first.summaryBlocks, isNotEmpty);

      final fetched = cache.getCachedAtom('a1');
      expect(fetched, isNotNull);
      expect(fetched!.title, 'Atom a1');

      cache.removeAtom('a1');
      expect(cache.getCachedAtom('a1'), isNull);
    });

    test('caches categories and recap periods, and clearAll removes all data', () {
      cache.cacheCategories(const [
        CategoryModel(id: 'c1', name: 'General', atomsCount: 4),
      ]);
      expect(cache.getCachedCategories().single.name, 'General');

      cache.cacheRecap(
        'week',
        const AtomRecapModel(
          period: 'week',
          periodLabel: 'Dec 7 - Dec 13',
          atomsCount: 8,
          meetingsCount: 6,
          notesCount: 2,
          totalMinutes: 45,
          uniquePeopleCount: 5,
          personaKey: 'connector',
        ),
      );
      final cachedRecap = cache.getCachedRecap('week');
      expect(cachedRecap, isNotNull);
      expect(cachedRecap!.atomsCount, 8);
      expect(cachedRecap.totalMinutes, 45);

      cache.clearAll();
      expect(cache.getCachedAtoms(), isEmpty);
      expect(cache.getCachedCategories(), isEmpty);
      expect(cache.getCachedRecap('week'), isNull);
    });
  });
}
