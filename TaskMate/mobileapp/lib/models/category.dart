class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    this.description,
    this.taskCount = 0,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? description;
  final int taskCount;
  final DateTime? createdAt;

  factory CategoryItem.fromJson(Map<String, dynamic> json) => CategoryItem(
        id: _asInt(json['category_id']),
        name: json['category_name']?.toString() ?? '',
        description: json['description']?.toString(),
        taskCount: _asInt(json['task_count']),
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at'].toString()),
      );

  static int _asInt(dynamic value) =>
      value is int ? value : int.tryParse('$value') ?? 0;
}
