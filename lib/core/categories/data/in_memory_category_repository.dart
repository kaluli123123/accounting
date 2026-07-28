import '../domain/category.dart';
import '../domain/category_repository.dart';

/// 默认分类种子数据，对齐低保真原型(19-记账软件手机端低保真原型.html)里
/// 分类管理/分类选择器展示的一级(8个) + 二级(每个4个)结构。
/// 当前是内存实现，真实的增删改在接入 Firestore 后落地
/// （见 CLAUDE.md/AGENTS.md"尚未完成"一节），届时新增
/// `FirestoreCategoryRepository` 替换掉 service_locator 里的注册即可。
///
/// 增删操作只影响进程内的 `_categories`，不做持久化，应用重启或
/// 换设备后会回退到 `_seed`，这是接入 Firestore 前的已知边界。
class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository() : _categories = List.of(_seed);

  final List<Category> _categories;

  static const _seed = <Category>[
    Category(
      id: 'food',
      name: '食品酒水',
      subcategories: [
        Subcategory(id: 'food_meal', name: '早餐晚餐'),
        Subcategory(id: 'food_drink', name: '烟酒茶'),
        Subcategory(id: 'food_snack', name: '水果零食'),
        Subcategory(id: 'food_other', name: '其他支出'),
      ],
    ),
    Category(
      id: 'transport',
      name: '行车交通',
      subcategories: [
        Subcategory(id: 'transport_bus', name: '公交地铁'),
        Subcategory(id: 'transport_taxi', name: '打车租车'),
        Subcategory(id: 'transport_fuel', name: '加油'),
        Subcategory(id: 'transport_parking', name: '停车'),
      ],
    ),
    Category(
      id: 'housing',
      name: '居家物业',
      subcategories: [
        Subcategory(id: 'housing_rent', name: '房租'),
        Subcategory(id: 'housing_utility', name: '水电煤'),
        Subcategory(id: 'housing_daily', name: '日常用品'),
        Subcategory(id: 'housing_repair', name: '维修保养'),
      ],
    ),
    Category(
      id: 'communication',
      name: '交流通讯',
      subcategories: [
        Subcategory(id: 'comm_phone', name: '手机话费'),
        Subcategory(id: 'comm_internet', name: '上网费'),
        Subcategory(id: 'comm_social', name: '社交聚会'),
        Subcategory(id: 'comm_gift', name: '礼物请客'),
      ],
    ),
    Category(
      id: 'clothing',
      name: '衣服饰品',
      subcategories: [
        Subcategory(id: 'clothing_wear', name: '衣服鞋帽'),
        Subcategory(id: 'clothing_beauty', name: '美容美发'),
        Subcategory(id: 'clothing_accessory', name: '饰品'),
        Subcategory(id: 'clothing_care', name: '洗护'),
      ],
    ),
    Category(
      id: 'entertainment',
      name: '休闲娱乐',
      subcategories: [
        Subcategory(id: 'ent_movie', name: '电影演出'),
        Subcategory(id: 'ent_game', name: '游戏'),
        Subcategory(id: 'ent_travel', name: '旅行'),
        Subcategory(id: 'ent_sport', name: '运动'),
      ],
    ),
    Category(
      id: 'health',
      name: '医疗保健',
      subcategories: [
        Subcategory(id: 'health_medicine', name: '买药'),
        Subcategory(id: 'health_clinic', name: '看病'),
        Subcategory(id: 'health_insurance', name: '保险'),
        Subcategory(id: 'health_care', name: '保健'),
      ],
    ),
    Category(
      id: 'education',
      name: '学习进修',
      subcategories: [
        Subcategory(id: 'edu_book', name: '书籍'),
        Subcategory(id: 'edu_course', name: '课程'),
        Subcategory(id: 'edu_training', name: '培训'),
        Subcategory(id: 'edu_exam', name: '考试'),
      ],
    ),
  ];

  @override
  Future<List<Category>> getAll() async => List.unmodifiable(_categories);

  @override
  Future<Category> addCategory(String name) async {
    final category = Category(
      id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      subcategories: const [],
    );
    _categories.add(category);
    return category;
  }

  @override
  Future<void> renameCategory(String categoryId, String name) async {
    final index = _categories.indexWhere(
      (category) => category.id == categoryId,
    );
    if (index == -1) {
      throw StateError('Category does not exist: $categoryId');
    }
    final target = _categories[index];
    _categories[index] = Category(
      id: target.id,
      name: name,
      subcategories: target.subcategories,
    );
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    _categories.removeWhere((category) => category.id == categoryId);
  }

  @override
  Future<Subcategory> addSubcategory(String categoryId, String name) async {
    final index = _categories.indexWhere(
      (category) => category.id == categoryId,
    );
    if (index == -1) {
      throw ArgumentError('分类不存在: $categoryId');
    }
    final subcategory = Subcategory(
      id: 'sub_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
    );
    final target = _categories[index];
    _categories[index] = Category(
      id: target.id,
      name: target.name,
      subcategories: [...target.subcategories, subcategory],
    );
    return subcategory;
  }

  @override
  Future<void> renameSubcategory(
    String categoryId,
    String subcategoryId,
    String name,
  ) async {
    final index = _categories.indexWhere(
      (category) => category.id == categoryId,
    );
    if (index == -1) {
      throw StateError('Category does not exist: $categoryId');
    }
    final target = _categories[index];
    final subIndex = target.subcategories.indexWhere(
      (subcategory) => subcategory.id == subcategoryId,
    );
    if (subIndex == -1) {
      throw StateError('Subcategory does not exist: $subcategoryId');
    }
    final updated = [...target.subcategories];
    updated[subIndex] = Subcategory(id: subcategoryId, name: name);
    _categories[index] = Category(
      id: target.id,
      name: target.name,
      subcategories: updated,
    );
  }

  @override
  Future<void> deleteSubcategory(
    String categoryId,
    String subcategoryId,
  ) async {
    final index = _categories.indexWhere(
      (category) => category.id == categoryId,
    );
    if (index == -1) return;
    final target = _categories[index];
    _categories[index] = Category(
      id: target.id,
      name: target.name,
      subcategories: target.subcategories
          .where((sub) => sub.id != subcategoryId)
          .toList(),
    );
  }

  @override
  Future<void> reorderCategories(List<String> orderedIds) async {
    final byId = {for (final category in _categories) category.id: category};
    _categories
      ..clear()
      ..addAll(orderedIds.map((id) => byId[id]!));
  }

  @override
  Future<void> reorderSubcategories(
    String categoryId,
    List<String> orderedSubcategoryIds,
  ) async {
    final index = _categories.indexWhere(
      (category) => category.id == categoryId,
    );
    if (index == -1) return;
    final target = _categories[index];
    final byId = {for (final sub in target.subcategories) sub.id: sub};
    _categories[index] = Category(
      id: target.id,
      name: target.name,
      subcategories: orderedSubcategoryIds.map((id) => byId[id]!).toList(),
    );
  }
}
