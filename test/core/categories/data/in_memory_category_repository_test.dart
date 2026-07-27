import 'package:flutter_test/flutter_test.dart';

import 'package:accounting/core/categories/data/in_memory_category_repository.dart';

void main() {
  late InMemoryCategoryRepository repository;

  setUp(() {
    repository = InMemoryCategoryRepository();
  });

  group('InMemoryCategoryRepository 一级分类增删', () {
    test('addCategory 追加一条新的一级分类', () async {
      final before = await repository.getAll();

      final added = await repository.addCategory('测试分类');
      final after = await repository.getAll();

      expect(after.length, before.length + 1);
      expect(after.map((c) => c.id), contains(added.id));
      expect(after.last.name, '测试分类');
      expect(after.last.subcategories, isEmpty);
    });

    test('deleteCategory 移除指定一级分类及其二级分类', () async {
      final added = await repository.addCategory('待删除分类');

      await repository.deleteCategory(added.id);
      final after = await repository.getAll();

      expect(after.map((c) => c.id), isNot(contains(added.id)));
    });
  });

  group('InMemoryCategoryRepository 二级分类增删', () {
    test('addSubcategory 在已有一级分类下追加二级分类', () async {
      final categories = await repository.getAll();
      final target = categories.first;

      final addedSub = await repository.addSubcategory(target.id, '测试子分类');
      final after = await repository.getAll();
      final updated = after.firstWhere((c) => c.id == target.id);

      expect(updated.subcategories.length, target.subcategories.length + 1);
      expect(updated.subcategories.last.id, addedSub.id);
      expect(updated.subcategories.last.name, '测试子分类');
    });

    test('deleteSubcategory 只移除目标二级分类，保留同级其他分类', () async {
      final categories = await repository.getAll();
      final target = categories.first;
      final subToDelete = target.subcategories.first;
      final remainingCount = target.subcategories.length - 1;

      await repository.deleteSubcategory(target.id, subToDelete.id);
      final after = await repository.getAll();
      final updated = after.firstWhere((c) => c.id == target.id);

      expect(updated.subcategories.length, remainingCount);
      expect(updated.subcategories.map((s) => s.id), isNot(contains(subToDelete.id)));
    });
  });

  group('InMemoryCategoryRepository 排序', () {
    test('reorderCategories 按给定顺序重排一级分类', () async {
      final before = await repository.getAll();
      final reversedIds = before.map((c) => c.id).toList().reversed.toList();

      await repository.reorderCategories(reversedIds);
      final after = await repository.getAll();

      expect(after.map((c) => c.id).toList(), reversedIds);
    });

    test('reorderSubcategories 按给定顺序重排指定一级分类下的二级分类', () async {
      final categories = await repository.getAll();
      final target = categories.first;
      final reversedSubIds = target.subcategories.map((s) => s.id).toList().reversed.toList();

      await repository.reorderSubcategories(target.id, reversedSubIds);
      final after = await repository.getAll();
      final updated = after.firstWhere((c) => c.id == target.id);

      expect(updated.subcategories.map((s) => s.id).toList(), reversedSubIds);
    });
  });
}
