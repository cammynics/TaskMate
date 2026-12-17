import 'package:taskmate_mobile/models/activity.dart';
import 'package:taskmate_mobile/models/category.dart';
import 'package:taskmate_mobile/models/task.dart';
import 'package:taskmate_mobile/models/user.dart';
import 'package:taskmate_mobile/services/api_client.dart';

class TaskMateApi {
  const TaskMateApi(this.client);

  final ApiClient client;

  Future<Map<String, dynamic>> login(String login, String password) async {
    final response = await client.post('auth/login', {
      'login': login,
      'password': password,
    });
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final response = await client.post('auth/register', {
      'fullname': fullName,
      'username': username,
      'email': email,
      'password': password,
      'confirm_password': confirmPassword,
    });
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<void> logout() async {
    try {
      await client.post('auth/logout');
    } finally {
      await client.clearToken();
    }
  }

  Future<UserProfile> profile() async {
    final response = await client.get('profile');
    return UserProfile.fromJson(
        Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<UserProfile> updateProfile(Map<String, dynamic> values) async {
    final response = await client.patch('profile', values);
    return UserProfile.fromJson(
        Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String confirmPassword,
  }) async {
    await client.put('profile/password', {
      'current_password': currentPassword,
      'password': password,
      'confirm_password': confirmPassword,
    });
  }

  Future<Map<String, dynamic>> dashboard() async {
    final response = await client.get('dashboard');
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<ApiPage<TaskItem>> tasks({
    int page = 1,
    String search = '',
    String status = '',
    String priority = '',
    int? categoryId,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '30',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status.isNotEmpty) 'status': status,
      if (priority.isNotEmpty) 'priority': priority,
      if (categoryId != null) 'category_id': '$categoryId',
    };
    final response = await client.get('tasks', query: query);
    final data = (response['data'] as List)
        .map(
            (item) => TaskItem.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    final meta = Map<String, dynamic>.from(response['meta'] as Map? ?? {});
    return ApiPage(
      items: data,
      page: _toInt(meta['page'], page),
      total: _toInt(meta['total'], data.length),
    );
  }

  Future<TaskItem> task(int id) async {
    final response = await client.get('tasks/$id');
    return TaskItem.fromJson(
        Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<TaskItem> saveTask(Map<String, dynamic> values, {int? id}) async {
    final response = id == null
        ? await client.post('tasks', values)
        : await client.patch('tasks/$id', values);
    return TaskItem.fromJson(
        Map<String, dynamic>.from(response['data'] as Map));
  }

  Future<void> completeTask(int id) async {
    await client.post('tasks/$id/complete', {});
  }

  Future<void> deleteTask(int id) async {
    await client.delete('tasks/$id');
  }

  Future<List<CategoryItem>> categories() async {
    final response = await client.get('categories');
    return (response['data'] as List)
        .map((item) => CategoryItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  Future<void> saveCategory({
    int? id,
    required String name,
    String? description,
  }) async {
    final body = {
      'category_name': name,
      'description': description?.trim().isEmpty == true ? null : description,
    };
    if (id == null) {
      await client.post('categories', body);
    } else {
      await client.patch('categories/$id', body);
    }
  }

  Future<void> deleteCategory(int id) async {
    await client.delete('categories/$id');
  }

  Future<Map<String, List<TaskItem>>> calendar({
    required DateTime date,
    required String view,
  }) async {
    final response = await client.get('calendar', query: {
      'view': view,
      'date': _date(date),
    });
    final days =
        Map<String, dynamic>.from(response['data']['days'] as Map? ?? {});
    return days.map((key, value) => MapEntry(
          key,
          (value as List)
              .map((item) => TaskItem.fromJson(
                    Map<String, dynamic>.from(item as Map),
                  ))
              .toList(),
        ));
  }

  Future<ApiPage<ActivityItem>> activities({int page = 1}) async {
    final response = await client.get('activity', query: {
      'page': '$page',
      'per_page': '30',
    });
    final items = (response['data'] as List)
        .map((item) => ActivityItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
    final meta = Map<String, dynamic>.from(response['meta'] as Map? ?? {});
    return ApiPage(
      items: items,
      page: _toInt(meta['page'], page),
      total: _toInt(meta['total'], items.length),
    );
  }

  static int _toInt(dynamic value, int fallback) =>
      value is int ? value : int.tryParse('$value') ?? fallback;

  static String _date(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
