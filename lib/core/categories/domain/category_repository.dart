import 'category.dart';

/// 分类数据的抽象接口，纯 Dart。`data/in_memory_category_repository.dart`
/// 是当前唯一实现(内存种子数据)；接入 Firestore 后新增一个
/// `FirestoreCategoryRepository` 实现这个接口即可，不用动 domain/application层。
abstract interface class CategoryRepository {
  Future<List<Category>> getAll();

  /// 新增一级分类，返回创建好的分类(初始不带二级分类)。
  Future<Category> addCategory(String name);

  /// 删除一级分类，其下的二级分类一并删除。
  Future<void> deleteCategory(String categoryId);

  /// 在指定一级分类下新增二级分类，返回创建好的二级分类。
  Future<Subcategory> addSubcategory(String categoryId, String name);

  /// 删除指定一级分类下的某个二级分类。
  Future<void> deleteSubcategory(String categoryId, String subcategoryId);

  /// 按 `orderedIds` 给出的顺序重排一级分类列表。
  Future<void> reorderCategories(List<String> orderedIds);

  /// 按 `orderedSubcategoryIds` 给出的顺序重排指定一级分类下的二级分类。
  Future<void> reorderSubcategories(String categoryId, List<String> orderedSubcategoryIds);
}
