import 'package:flutter/material.dart';
import 'package:taskmate_mobile/models/category.dart';
import 'package:taskmate_mobile/models/task.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({
    required this.api,
    this.task,
    this.initialDate,
    super.key,
  });

  final TaskMateApi api;
  final TaskItem? task;
  final DateTime? initialDate;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late String _priority;
  late String _status;
  int? _categoryId;
  DateTime? _dueDate;
  List<CategoryItem> _categories = [];
  bool _loadingCategories = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _title = TextEditingController(text: task?.title ?? '');
    _description = TextEditingController(text: task?.description ?? '');
    _priority = task?.priority ?? 'Medium';
    _status = task?.status ?? 'Pending';
    _categoryId = task?.categoryId;
    _dueDate = task?.dueDate ?? widget.initialDate;
    _loadCategories();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final values = await widget.api.categories();
      if (mounted) setState(() => _categories = values);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final date = _dueDate == null
          ? null
          : '${_dueDate!.year.toString().padLeft(4, '0')}-'
              '${_dueDate!.month.toString().padLeft(2, '0')}-'
              '${_dueDate!.day.toString().padLeft(2, '0')}';
      await widget.api.saveTask({
        'title': _title.text.trim(),
        'description':
            _description.text.trim().isEmpty ? null : _description.text.trim(),
        'category_id': _categoryId,
        'priority': _priority,
        'status': _status,
        'due_date': date,
      }, id: widget.task?.id);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.task == null ? 'Create a task' : 'Edit task'),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                TextFormField(
                  controller: _title,
                  autofocus: true,
                  maxLength: 150,
                  decoration: const InputDecoration(
                    labelText: 'Task title',
                    hintText: 'e.g. Plan the weekly menu',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a task title'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _description,
                  maxLines: 5,
                  maxLength: 60000,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    alignLabelWithHint: true,
                    hintText: 'Add a few details...',
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int?>(
                  key: ValueKey('${_categoryId}_${_categories.length}'),
                  initialValue:
                      _categories.any((category) => category.id == _categoryId)
                          ? _categoryId
                          : null,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<int?>(
                        value: null, child: Text('Uncategorized')),
                    ..._categories.map((category) => DropdownMenuItem<int?>(
                          value: category.id,
                          child: Text(category.name),
                        )),
                  ],
                  onChanged: _loadingCategories
                      ? null
                      : (value) => setState(() => _categoryId = value),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'Low', child: Text('Low')),
                    DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'High', child: Text('High')),
                  ],
                  onChanged: (value) =>
                      setState(() => _priority = value ?? 'Medium'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                    DropdownMenuItem(
                        value: 'In Progress', child: Text('In Progress')),
                    DropdownMenuItem(
                        value: 'Completed', child: Text('Completed')),
                  ],
                  onChanged: (value) =>
                      setState(() => _status = value ?? 'Pending'),
                ),
                const SizedBox(height: 14),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Due date'),
                    subtitle: Text(formatDate(_dueDate)),
                    trailing: _dueDate == null
                        ? const Icon(Icons.calendar_month_outlined)
                        : IconButton(
                            tooltip: 'Clear due date',
                            onPressed: () => setState(() => _dueDate = null),
                            icon: const Icon(Icons.close),
                          ),
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.task == null
                            ? 'Create task'
                            : 'Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
