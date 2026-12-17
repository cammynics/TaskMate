import 'package:flutter_test/flutter_test.dart';
import 'package:taskmate_mobile/models/category.dart';
import 'package:taskmate_mobile/models/task.dart';
import 'package:taskmate_mobile/models/user.dart';

void main() {
  test('task model parses nullable category and due date', () {
    final task = TaskItem.fromJson({
      'task_id': 9,
      'title': 'Call the dentist',
      'description': null,
      'category_id': null,
      'category_name': null,
      'priority': 'High',
      'status': 'Pending',
      'due_date': '2026-12-20',
      'created_at': '2026-12-01 09:00:00',
      'updated_at': '2026-12-01 09:00:00',
    });

    expect(task.id, 9);
    expect(task.title, 'Call the dentist');
    expect(task.categoryId, isNull);
    expect(task.dueDate, DateTime(2026, 12, 20));
    expect(task.toJson()['priority'], 'High');
  });

  test('category and user models parse API scalar IDs', () {
    final category = CategoryItem.fromJson({
      'category_id': '4',
      'category_name': 'Home',
      'description': null,
      'task_count': '2',
    });
    final user = UserProfile.fromJson({
      'user_id': '12',
      'fullname': 'Taylor Example',
      'username': 'taylor',
      'email': 'taylor@example.test',
      'created_at': '2026-12-01 09:00:00',
    });

    expect(category.id, 4);
    expect(category.taskCount, 2);
    expect(user.id, 12);
    expect(user.fullName, 'Taylor Example');
  });
}
