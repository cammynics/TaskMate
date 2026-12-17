import 'package:flutter/material.dart';
import 'package:taskmate_mobile/models/category.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({required this.api, super.key});

  final TaskMateApi api;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late Future<List<CategoryItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.categories();
  }

  Future<void> _refresh() async {
    final future = widget.api.categories();
    setState(() => _future = future);
    await future;
  }

  Future<void> _edit([CategoryItem? category]) async {
    final name = TextEditingController(text: category?.name ?? '');
    final description =
        TextEditingController(text: category?.description ?? '');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Add category' : 'Edit category'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                autofocus: true,
                maxLength: 50,
                decoration: const InputDecoration(labelText: 'Category name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a category name'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: description,
                maxLength: 255,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      try {
        await widget.api.saveCategory(
          id: category?.id,
          name: name.text.trim(),
          description: description.text.trim(),
        );
        if (mounted) {
          showMessage(context,
              category == null ? 'Category added.' : 'Category updated.');
          _refresh();
        }
      } on ApiException catch (error) {
        if (mounted) showMessage(context, error.toString(), error: true);
      }
    }
    name.dispose();
    description.dispose();
  }

  Future<void> _delete(CategoryItem category) async {
    if (!await confirmAction(
      context,
      title: 'Delete category?',
      message:
          '“${category.name}” will be removed. Its tasks will stay in your list as uncategorized.',
    )) {
      return;
    }
    try {
      await widget.api.deleteCategory(category.id);
      if (mounted) {
        showMessage(context, 'Category deleted.');
        _refresh();
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Add category'),
        ),
        body: FutureBuilder<List<CategoryItem>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return loadingView();
            }
            if (snapshot.hasError && !snapshot.hasData) {
              return errorView(snapshot.error!, _refresh);
            }
            final categories = snapshot.data ?? [];
            if (categories.isEmpty) {
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    const SizedBox(height: 80),
                    SizedBox(
                      height: 300,
                      child: emptyView(
                        'No categories yet',
                        'Create a category to organize related tasks.',
                        icon: Icons.folder_open_outlined,
                      ),
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                children: [
                  Text(
                      '${categories.length} ${categories.length == 1 ? 'category' : 'categories'}',
                      style: const TextStyle(
                          color: Color(0xFF788198),
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  ...categories.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(15, 12, 8, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F1FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.folder_outlined,
                                    color: Color(0xFF5965E9)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(category.name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                    if (category.description?.isNotEmpty ==
                                        true)
                                      Text(category.description!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF788198))),
                                    Text(
                                      '${category.taskCount} ${category.taskCount == 1 ? 'task' : 'tasks'}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF788198)),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') _edit(category);
                                  if (value == 'delete') _delete(category);
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                      value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(
                                      value: 'delete', child: Text('Delete')),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
}
