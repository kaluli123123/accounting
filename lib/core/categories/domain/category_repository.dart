import 'category.dart';

/// 分类仍被交易、预算、模板或现金流规则引用时禁止删除，以保留历史可解释性。
class CategoryInUseException implements Exception {
  const CategoryInUseException(this.categoryId);

  final String categoryId;
}

/// 分类数据的抽象接口，纯 Dart；当前由 Drift 持久化实现提供本地能力。
abstract interface class CategoryRepository {
  Future<List<Category>> getAll();

  /// 新增一级分类，返回创建好的分类(初始不带二级分类)。
  Future<Category> addCategory(String name);

  /// 修改一级分类名称，保留稳定 ID 及所有历史引用。
  Future<void> renameCategory(String categoryId, String name);

  /// 删除一级分类，其下的二级分类一并删除。
  Future<void> deleteCategory(String categoryId);

  /// 在指定一级分类下新增二级分类，返回创建好的二级分类。
  Future<Subcategory> addSubcategory(String categoryId, String name);

  /// 修改二级分类名称，保留稳定 ID。
  Future<void> renameSubcategory(
    String categoryId,
    String subcategoryId,
    String name,
  );

  /// 删除指定一级分类下的某个二级分类。
  Future<void> deleteSubcategory(String categoryId, String subcategoryId);

  /// 按 `orderedIds` 给出的顺序重排一级分类列表。
  Future<void> reorderCategories(List<String> orderedIds);

  /// 按 `orderedSubcategoryIds` 给出的顺序重排指定一级分类下的二级分类。
  Future<void> reorderSubcategories(
    String categoryId,
    List<String> orderedSubcategoryIds,
  );
}
