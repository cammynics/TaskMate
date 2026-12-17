import 'package:flutter/material.dart';
import 'package:taskmate_mobile/models/activity.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({required this.api, super.key});

  final TaskMateApi api;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  List<ActivityItem> _items = [];
  int _page = 1;
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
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
      final result = await widget.api.activities(page: reset ? 1 : _page + 1);
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items = result.items;
          _page = 1;
        } else {
          _items.addAll(result.items);
          _page = result.page;
        }
        _total = result.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _items.isEmpty) return loadingView();
    if (_error != null && _items.isEmpty) {
      return errorView(_error!, () => _load(reset: true));
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: ListView(
          children: const [
            SizedBox(
              height: 380,
              child: Center(
                child: Text('When you make changes, they will appear here.',
                    textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(17, 12, 17, 25),
        itemCount: _items.length + (_items.length < _total ? 1 : 0) + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('$_total activities',
                  style: const TextStyle(
                      color: AppTheme.muted, fontWeight: FontWeight.w600)),
            );
          }
          if (index > _items.length) {
            return Center(
              child: TextButton(
                onPressed: _loadingMore ? null : () => _load(reset: false),
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : const Text('Load more'),
              ),
            );
          }
          return _ActivityCard(item: _items[index - 1]);
        },
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.item});
  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final icon = switch (item.type) {
      'Completed task' => Icons.task_alt_rounded,
      'Deleted task' => Icons.delete_outline,
      'Changed password' => Icons.lock_outline,
      'Updated task' => Icons.edit_outlined,
      _ => Icons.bolt_rounded,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFF0F1FF),
            foregroundColor: AppTheme.primary,
            child: Icon(icon, size: 19),
          ),
          title: Text(item.description,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            item.date == null
                ? item.type
                : '${item.type} · ${formatDate(item.date, pattern: 'MMM d, yyyy · h:mm a')}',
          ),
          isThreeLine: false,
        ),
      ),
    );
  }
}
