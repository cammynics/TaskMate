import 'dart:async';

import 'package:flutter/material.dart';
import 'package:taskmate_mobile/models/category.dart';
import 'package:taskmate_mobile/models/task.dart';
import 'package:taskmate_mobile/screens/task_form_screen.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({required this.api, super.key});

  final TaskMateApi api;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _search = TextEditingController();
  List<TaskItem> _tasks = [];
  List<CategoryItem> _categories = [];
  String _status = '';
  String _priority = '';
  int? _categoryId;
  bool _loading = true;
  Object? _error;
  bool _hasMore = false;
  int _page = 1;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _load();
    _loadCategories();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await widget.api.categories();
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _load({bool reset = true}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final result = await widget.api.tasks(
        page: reset ? 1 : _page + 1,
        search: _search.text,
        status: _status,
        priority: _priority,
        categoryId: _categoryId,
      );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _tasks = result.items;
          _page = 1;
        } else {
          _tasks.addAll(result.items);
          _page = result.page;
        }
        _hasMore = _tasks.length < result.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _editTask([TaskItem? task]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TaskFormScreen(api: widget.api, task: task),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _complete(TaskItem task) async {
    try {
      await widget.api.completeTask(task.id);
      if (mounted) {
        showMessage(context, 'Task marked complete.');
        _load();
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  Future<void> _delete(TaskItem task) async {
    if (!await confirmAction(context,
        title: 'Delete task?',
        message: '“${task.title}” will be permanently deleted.')) {
      return;
    }
    try {
      await widget.api.deleteTask(task.id);
      if (mounted) {
        showMessage(context, 'Task deleted.');
        _load();
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  void _applyFilters() => _load();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editTask(),
          icon: const Icon(Icons.add),
          label: const Text('Add task'),
        ),
        body: _loading && _tasks.isEmpty
            ? loadingView()
            : _error != null && _tasks.isEmpty
                ? errorView(_error!, _load)
                : RefreshIndicator(
                    onRefresh: () => _load(),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      children: [
                        TextField(
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _applyFilters(),
                          decoration: InputDecoration(
                            hintText: 'Search tasks...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: () {
                                _search.clear();
                                _applyFilters();
                              },
                              icon: const Icon(Icons.close),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _filter<String>(
                                value: _status,
                                hint: 'Any status',
                                values: const [
                                  ('Pending', 'Pending'),
                                  ('In Progress', 'In progress'),
                                  ('Completed', 'Completed'),
                                ],
                                onChanged: (value) {
                                  _status = value ?? '';
                                  _applyFilters();
                                },
                              ),
                              const SizedBox(width: 8),
                              _filter<String>(
                                value: _priority,
                                hint: 'Any priority',
                                values: const [
                                  ('High', 'High'),
                                  ('Medium', 'Medium'),
                                  ('Low', 'Low'),
                                ],
                                onChanged: (value) {
                                  _priority = value ?? '';
                                  _applyFilters();
                                },
                              ),
                              const SizedBox(width: 8),
                              DropdownButtonHideUnderline(
                                child: DropdownButton<int?>(
                                  value: _categoryId,
                                  hint: const Text('All categories'),
                                  items: [
                                    const DropdownMenuItem<int?>(
                                        value: null,
                                        child: Text('All categories')),
                                    ..._categories.map(
                                      (category) => DropdownMenuItem<int?>(
                                        value: category.id,
                                        child: Text(category.name),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    setState(() => _categoryId = value);
                                    _applyFilters();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 13),
                        if (_tasks.isEmpty)
                          SizedBox(
                            height: 330,
                            child: emptyView(
                              'No tasks found',
                              'Change the filters or add a new task.',
                            ),
                          )
                        else ...[
                          Text(
                              '${_tasks.length} task${_tasks.length == 1 ? '' : 's'}',
                              style: const TextStyle(
                                  color: Color(0xFF788198),
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 10),
                          ..._tasks.map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: TaskCard(
                                task: task,
                                onTap: () => _editTask(task),
                                onComplete: task.status == 'Completed'
                                    ? null
                                    : () => _complete(task),
                                onDelete: () => _delete(task),
                              ),
                            ),
                          ),
                          if (_hasMore)
                            Center(
                              child: TextButton(
                                onPressed: _loadingMore
                                    ? null
                                    : () => _load(reset: false),
                                child: _loadingMore
                                    ? const CircularProgressIndicator()
                                    : const Text('Load more'),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
      );

  Widget _filter<T>({
    required T? value,
    required String hint,
    required List<(T, String)> values,
    required ValueChanged<T?> onChanged,
  }) =>
      DropdownButtonHideUnderline(
        child: DropdownButton<T?>(
          value: value == '' ? null : value,
          hint: Text(hint),
          items: [
            DropdownMenuItem<T?>(value: null, child: Text(hint)),
            ...values.map((entry) => DropdownMenuItem<T?>(
                  value: entry.$1,
                  child: Text(entry.$2),
                )),
          ],
          onChanged: onChanged,
        ),
      );
}
