/// 分类的领域模型：一级分类下挂若干二级分类。
class Category {
  const Category({required this.id, required this.name, required this.subcategories});

  final String id;
  final String name;
  final List<Subcategory> subcategories;
}

class Subcategory {
  const Subcategory({required this.id, required this.name});

  final String id;
  final String name;
}
