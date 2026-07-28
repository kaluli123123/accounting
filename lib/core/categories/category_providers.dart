import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../di/service_locator.dart';
import 'domain/category.dart';
import 'domain/category_repository.dart';

part 'category_providers.g.dart';

@Riverpod(keepAlive: true)
class CategoryList extends _$CategoryList {
  @override
  Future<List<Category>> build() => getIt<CategoryRepository>().getAll();

  /// 新增一级分类，写入仓库后刷新列表状态。
  Future<void> addCategory(String name) async {
    await getIt<CategoryRepository>().addCategory(name);
    ref.invalidateSelf();
    await future;
  }

  /// 修改一级分类名称并刷新所有依赖稳定分类 ID 的展示。
  Future<void> renameCategory(String categoryId, String name) async {
    await getIt<CategoryRepository>().renameCategory(categoryId, name);
    ref.invalidateSelf();
    await future;
  }

  /// 删除一级分类(含其二级分类)，写入仓库后刷新列表状态。
  Future<void> deleteCategory(String categoryId) async {
    await getIt<CategoryRepository>().deleteCategory(categoryId);
    ref.invalidateSelf();
    await future;
  }

  /// 在指定一级分类下新增二级分类，写入仓库后刷新列表状态。
  Future<void> addSubcategory(String categoryId, String name) async {
    await getIt<CategoryRepository>().addSubcategory(categoryId, name);
    ref.invalidateSelf();
    await future;
  }

  /// 修改二级分类名称并刷新分类列表。
  Future<void> renameSubcategory(
    String categoryId,
    String subcategoryId,
    String name,
  ) async {
    await getIt<CategoryRepository>().renameSubcategory(
      categoryId,
      subcategoryId,
      name,
    );
    ref.invalidateSelf();
    await future;
  }

  /// 删除指定一级分类下的二级分类，写入仓库后刷新列表状态。
  Future<void> deleteSubcategory(
    String categoryId,
    String subcategoryId,
  ) async {
    await getIt<CategoryRepository>().deleteSubcategory(
      categoryId,
      subcategoryId,
    );
    ref.invalidateSelf();
    await future;
  }

  /// 按拖拽后的新顺序重排一级分类，写入仓库后刷新列表状态。
  Future<void> reorderCategories(List<String> orderedIds) async {
    await getIt<CategoryRepository>().reorderCategories(orderedIds);
    ref.invalidateSelf();
    await future;
  }

  /// 按拖拽后的新顺序重排指定一级分类下的二级分类，写入仓库后刷新列表状态。
  Future<void> reorderSubcategories(
    String categoryId,
    List<String> orderedSubcategoryIds,
  ) async {
    await getIt<CategoryRepository>().reorderSubcategories(
      categoryId,
      orderedSubcategoryIds,
    );
    ref.invalidateSelf();
    await future;
  }
}
