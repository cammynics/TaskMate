class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.priority,
    required this.status,
    this.description,
    this.categoryId,
    this.categoryName,
    this.dueDate,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String title;
  final String priority;
  final String status;
  final String? description;
  final int? categoryId;
  final String? categoryName;
  final DateTime? dueDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: _asInt(json['task_id']),
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString(),
        categoryId:
            json['category_id'] == null ? null : _asInt(json['category_id']),
        categoryName: json['category_name']?.toString(),
        priority: json['priority']?.toString() ?? 'Medium',
        status: json['status']?.toString() ?? 'Pending',
        dueDate: _date(json['due_date']),
        createdAt: _date(json['created_at']),
        updatedAt: _date(json['updated_at']),
      );

  Map<String, dynamic> toJson() => {
        'task_id': id,
        'title': title,
        'description': description,
        'category_id': categoryId,
        'category_name': categoryName,
        'priority': priority,
        'status': status,
        'due_date': _dateString(dueDate),
        'created_at': createdAt?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  static int _asInt(dynamic value) =>
      value is int ? value : int.tryParse('$value') ?? 0;

  static DateTime? _date(dynamic value) {
    if (value == null || value.toString().isEmpty) return null;
    return DateTime.tryParse(value.toString());
  }

  static String? _dateString(DateTime? value) {
    if (value == null) return null;
    final date = value.toLocal();
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
