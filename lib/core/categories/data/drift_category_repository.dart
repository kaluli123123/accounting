import 'package:drift/drift.dart';

import '../../database/app_database.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';

/// `CategoryRepository` 的 drift 实现，替换掉原来的
/// `InMemoryCategoryRepository`。首次启动(两张表都是空的)时写入和内存版
/// 一样的种子数据(8 个一级 × 4 个二级)，保证分类选择器/分类管理页看到的
/// 默认分类不变；之后的增删改都真正落盘到 sqlite。
class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final AppDatabase _db;

  Future<void> _ensureSeeded() async {
    final hasAny = await (_db.select(_db.categoriesTable)..limit(1)).getSingleOrNull();
    if (hasAny != null) return;

    await _db.transaction(() async {
      for (var i = 0; i < _seed.length; i++) {
        final category = _seed[i];
        await _db.into(_db.categoriesTable).insert(
              CategoriesTableCompanion.insert(
                id: category.id,
                name: category.name,
                sortOrder: i,
              ),
            );
        for (var j = 0; j < category.subcategories.length; j++) {
          final sub = category.subcategories[j];
          await _db.into(_db.subcategories).insert(
                SubcategoriesCompanion.insert(
                  id: sub.id,
                  categoryId: category.id,
                  name: sub.name,
                  sortOrder: j,
                ),
              );
        }
      }
    });
  }

  @override
  Future<List<Category>> getAll() async {
    await _ensureSeeded();
    final categoryRows = await (_db.select(_db.categoriesTable)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    final subcategoryRows = await (_db.select(_db.subcategories)
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();

    return categoryRows.map((row) {
      final subs = subcategoryRows
          .where((sub) => sub.categoryId == row.id)
          .map((sub) => Subcategory(id: sub.id, name: sub.name))
          .toList();
      return Category(id: row.id, name: row.name, subcategories: subs);
    }).toList();
  }

  @override
  Future<Category> addCategory(String name) async {
    final maxOrderExpr = _db.categoriesTable.sortOrder.max();
    final query = _db.selectOnly(_db.categoriesTable)..addColumns([maxOrderExpr]);
    final maxRow = await query.getSingle();
    final maxOrder = maxRow.read(maxOrderExpr) ?? -1;
    final id = 'cat_${DateTime.now().microsecondsSinceEpoch}';
    await _db.into(_db.categoriesTable).insert(
          CategoriesTableCompanion.insert(id: id, name: name, sortOrder: maxOrder + 1),
        );
    return Category(id: id, name: name, subcategories: const []);
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.subcategories)..where((t) => t.categoryId.equals(categoryId))).go();
      await (_db.delete(_db.categoriesTable)..where((t) => t.id.equals(categoryId))).go();
    });
  }

  @override
  Future<Subcategory> addSubcategory(String categoryId, String name) async {
    final maxOrderExpr = _db.subcategories.sortOrder.max();
    final query = _db.selectOnly(_db.subcategories)
      ..addColumns([maxOrderExpr])
      ..where(_db.subcategories.categoryId.equals(categoryId));
    final maxRow = await query.getSingle();
    final maxOrder = maxRow.read(maxOrderExpr) ?? -1;
    final id = 'sub_${DateTime.now().microsecondsSinceEpoch}';
    await _db.into(_db.subcategories).insert(
          SubcategoriesCompanion.insert(
            id: id,
            categoryId: categoryId,
            name: name,
            sortOrder: maxOrder + 1,
          ),
        );
    return Subcategory(id: id, name: name);
  }

  @override
  Future<void> deleteSubcategory(String categoryId, String subcategoryId) async {
    await (_db.delete(_db.subcategories)
          ..where((t) => t.id.equals(subcategoryId) & t.categoryId.equals(categoryId)))
        .go();
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) async {
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (_db.update(_db.categoriesTable)..where((t) => t.id.equals(orderedIds[i])))
            .write(CategoriesTableCompanion(sortOrder: Value(i)));
      }
    });
  }

  @override
  Future<void> reorderSubcategories(String categoryId, List<String> orderedSubcategoryIds) async {
    await _db.transaction(() async {
      for (var i = 0; i < orderedSubcategoryIds.length; i++) {
        await (_db.update(_db.subcategories)
              ..where((t) => t.id.equals(orderedSubcategoryIds[i]) & t.categoryId.equals(categoryId)))
            .write(SubcategoriesCompanion(sortOrder: Value(i)));
      }
    });
  }

}

class _SeedCategory {
  const _SeedCategory({required this.id, required this.name, required this.subcategories});
  final String id;
  final String name;
  final List<_SeedSubcategory> subcategories;
}

class _SeedSubcategory {
  const _SeedSubcategory({required this.id, required this.name});
  final String id;
  final String name;
}

/// 和原 `InMemoryCategoryRepository._seed` 完全一致的默认分类数据，
/// 对齐低保真原型(19-记账软件手机端低保真原型.html)的分类结构。
const _seed = <_SeedCategory>[
  _SeedCategory(id: 'food', name: '食品酒水', subcategories: [
    _SeedSubcategory(id: 'food_meal', name: '早餐晚餐'),
    _SeedSubcategory(id: 'food_drink', name: '烟酒茶'),
    _SeedSubcategory(id: 'food_snack', name: '水果零食'),
    _SeedSubcategory(id: 'food_other', name: '其他支出'),
  ]),
  _SeedCategory(id: 'transport', name: '行车交通', subcategories: [
    _SeedSubcategory(id: 'transport_bus', name: '公交地铁'),
    _SeedSubcategory(id: 'transport_taxi', name: '打车租车'),
    _SeedSubcategory(id: 'transport_fuel', name: '加油'),
    _SeedSubcategory(id: 'transport_parking', name: '停车'),
  ]),
  _SeedCategory(id: 'housing', name: '居家物业', subcategories: [
    _SeedSubcategory(id: 'housing_rent', name: '房租'),
    _SeedSubcategory(id: 'housing_utility', name: '水电煤'),
    _SeedSubcategory(id: 'housing_daily', name: '日常用品'),
    _SeedSubcategory(id: 'housing_repair', name: '维修保养'),
  ]),
  _SeedCategory(id: 'communication', name: '交流通讯', subcategories: [
    _SeedSubcategory(id: 'comm_phone', name: '手机话费'),
    _SeedSubcategory(id: 'comm_internet', name: '上网费'),
    _SeedSubcategory(id: 'comm_social', name: '社交聚会'),
    _SeedSubcategory(id: 'comm_gift', name: '礼物请客'),
  ]),
  _SeedCategory(id: 'clothing', name: '衣服饰品', subcategories: [
    _SeedSubcategory(id: 'clothing_wear', name: '衣服鞋帽'),
    _SeedSubcategory(id: 'clothing_beauty', name: '美容美发'),
    _SeedSubcategory(id: 'clothing_accessory', name: '饰品'),
    _SeedSubcategory(id: 'clothing_care', name: '洗护'),
  ]),
  _SeedCategory(id: 'entertainment', name: '休闲娱乐', subcategories: [
    _SeedSubcategory(id: 'ent_movie', name: '电影演出'),
    _SeedSubcategory(id: 'ent_game', name: '游戏'),
    _SeedSubcategory(id: 'ent_travel', name: '旅行'),
    _SeedSubcategory(id: 'ent_sport', name: '运动'),
  ]),
  _SeedCategory(id: 'health', name: '医疗保健', subcategories: [
    _SeedSubcategory(id: 'health_medicine', name: '买药'),
    _SeedSubcategory(id: 'health_clinic', name: '看病'),
    _SeedSubcategory(id: 'health_insurance', name: '保险'),
    _SeedSubcategory(id: 'health_care', name: '保健'),
  ]),
  _SeedCategory(id: 'education', name: '学习进修', subcategories: [
    _SeedSubcategory(id: 'edu_book', name: '书籍'),
    _SeedSubcategory(id: 'edu_course', name: '课程'),
    _SeedSubcategory(id: 'edu_training', name: '培训'),
    _SeedSubcategory(id: 'edu_exam', name: '考试'),
  ]),
];
