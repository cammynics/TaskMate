class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.type,
    required this.description,
    required this.date,
    this.taskId,
  });

  final int id;
  final String type;
  final String description;
  final DateTime? date;
  final int? taskId;

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: json['log_id'] is int
            ? json['log_id'] as int
            : int.tryParse('${json['log_id']}') ?? 0,
        type: json['activity_type']?.toString() ?? '',
        description: json['activity_description']?.toString() ??
            json['activity_type']?.toString() ??
            '',
        date: json['activity_date'] == null
            ? null
            : DateTime.tryParse(json['activity_date'].toString()),
        taskId: json['task_id'] == null
            ? null
            : (json['task_id'] is int
                ? json['task_id'] as int
                : int.tryParse('${json['task_id']}')),
      );
}
