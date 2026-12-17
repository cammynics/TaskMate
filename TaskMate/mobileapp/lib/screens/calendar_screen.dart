import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:taskmate_mobile/models/task.dart';
import 'package:taskmate_mobile/screens/task_form_screen.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({required this.api, super.key});

  final TaskMateApi api;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _date = DateTime.now();
  DateTime _selected = DateTime.now();
  String _view = 'month';
  Map<String, List<TaskItem>> _days = {};
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _key(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final days = await widget.api.calendar(date: _date, view: _view);
      if (mounted) setState(() => _days = days);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _move(int direction) {
    setState(() {
      _date = _view == 'month'
          ? DateTime(_date.year, _date.month + direction, 1)
          : _date.add(Duration(days: 7 * direction));
      _selected = _date;
    });
    _load();
  }

  List<DateTime> _visibleDates() {
    if (_view == 'week') {
      final monday = _date.subtract(Duration(days: _date.weekday - 1));
      return List.generate(7, (index) => monday.add(Duration(days: index)));
    }
    final first = DateTime(_date.year, _date.month, 1);
    final start = first.subtract(Duration(days: first.weekday - 1));
    final last = DateTime(_date.year, _date.month + 1, 0);
    final cells = ((last.difference(start).inDays + 1) / 7).ceil() * 7;
    return List.generate(cells, (index) => start.add(Duration(days: index)));
  }

  Future<void> _addTask() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TaskFormScreen(api: widget.api, initialDate: _selected),
      ),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final dates = _visibleDates();
    final selectedTasks = _days[_key(_selected)] ?? [];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _view == 'month'
                      ? DateFormat('MMMM yyyy').format(_date)
                      : '${DateFormat('MMM d').format(dates.first)} – ${DateFormat('MMM d, yyyy').format(dates.last)}',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Previous $_view',
                onPressed: () => _move(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next $_view',
                onPressed: () => _move(1),
                icon: const Icon(Icons.chevron_right),
              ),
              PopupMenuButton<String>(
                initialValue: _view,
                onSelected: (value) {
                  setState(() => _view = value);
                  _load();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'month', child: Text('Month view')),
                  PopupMenuItem(value: 'week', child: Text('Week view')),
                ],
                icon: const Icon(Icons.view_week_outlined),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                setState(() {
                  _date = DateTime.now();
                  _selected = DateTime.now();
                });
                _load();
              },
              child: const Text('Today'),
            ),
          ),
          if (_error != null)
            errorView(_error!, _load)
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 10, 7, 9),
                child: Column(
                  children: [
                    Row(
                      children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .map((day) => Expanded(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text(day,
                                        style: const TextStyle(
                                            color: AppTheme.muted,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: dates.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 3,
                        childAspectRatio: .8,
                      ),
                      itemBuilder: (context, index) {
                        final day = dates[index];
                        final key = _key(day);
                        final selected = _key(_selected) == key;
                        final today = _key(DateTime.now()) == key;
                        final inMonth = day.month == _date.month;
                        final tasks = _days[key] ?? [];
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setState(() => _selected = day),
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primary.withValues(alpha: .12)
                                  : null,
                              border: selected
                                  ? Border.all(color: AppTheme.primary)
                                  : null,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 27,
                                  height: 27,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: today ? AppTheme.primary : null,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${day.day}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: today
                                          ? Colors.white
                                          : (inMonth
                                              ? AppTheme.ink
                                              : const Color(0xFFB9BFCC)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                if (tasks.isNotEmpty)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(
                                      tasks.length.clamp(1, 3),
                                      (i) => Container(
                                        width: 4,
                                        height: 4,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 1),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color:
                                              _priorityColor(tasks[i].priority),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(DateFormat('EEEE, MMMM d').format(_selected),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'Add task for this date',
                onPressed: _addTask,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          if (_loading && _days.isEmpty)
            const Padding(
                padding: EdgeInsets.all(25), child: CircularProgressIndicator())
          else if (selectedTasks.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No tasks due on this day.',
                    style: TextStyle(color: AppTheme.muted)),
              ),
            )
          else
            ...selectedTasks.map(
              (task) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: TaskCard(
                  task: task,
                  onTap: () => Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          TaskFormScreen(api: widget.api, task: task),
                    ),
                  ).then((saved) {
                    if (saved == true) _load();
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _priorityColor(String priority) => switch (priority) {
        'High' => const Color(0xFFD75C6A),
        'Low' => const Color(0xFF39A27C),
        _ => const Color(0xFFE3A34F),
      };
}
