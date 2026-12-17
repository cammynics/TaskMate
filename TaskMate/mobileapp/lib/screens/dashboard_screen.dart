import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:taskmate_mobile/screens/task_form_screen.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.api,
    required this.onOpenTab,
    required this.onOpenActivity,
    super.key,
  });

  final TaskMateApi api;
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenActivity;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.dashboard();
  }

  Future<void> _refresh() async {
    final future = widget.api.dashboard();
    setState(() => _future = future);
    await future;
  }

  Future<void> _addTask() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TaskFormScreen(api: widget.api)),
    );
    if (saved == true) _refresh();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return loadingView();
          }
          if (snapshot.hasError && !snapshot.hasData) {
            return errorView(snapshot.error!, _refresh);
          }
          final data = snapshot.data ?? {};
          final stats = Map<String, dynamic>.from(data['stats'] as Map? ?? {});
          final upcoming = (data['upcoming_deadlines'] as List? ?? [])
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          final activities = (data['recent_activities'] as List? ?? [])
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
          final total = _number(stats['total']);
          final completed = _number(stats['completed']);
          final progress = total == 0 ? 0.0 : completed / total;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                const Text('YOUR OVERVIEW',
                    style: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        letterSpacing: 1.4)),
                const SizedBox(height: 7),
                Text('Good to see you.',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        )),
                const SizedBox(height: 4),
                Text(DateFormat('EEEE, MMMM d').format(DateTime.now()),
                    style: const TextStyle(color: AppTheme.muted)),
                const SizedBox(height: 18),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.48,
                  children: [
                    _StatCard(
                        label: 'All tasks',
                        value: total,
                        hint: 'Everything you track',
                        color: AppTheme.primary,
                        icon: Icons.checklist_rounded),
                    _StatCard(
                        label: 'To do',
                        value: _number(stats['pending']),
                        hint: 'Ready when you are',
                        color: const Color(0xFF8970D6),
                        icon: Icons.radio_button_unchecked),
                    _StatCard(
                        label: 'In progress',
                        value: _number(stats['in_progress']),
                        hint: 'Currently underway',
                        color: const Color(0xFFDD9A40),
                        icon: Icons.pending_actions_rounded),
                    _StatCard(
                        label: 'Completed',
                        value: completed,
                        hint: 'Nice work so far',
                        color: const Color(0xFF39A27C),
                        icon: Icons.task_alt_rounded),
                    _StatCard(
                        label: 'Overdue',
                        value: _number(stats['overdue']),
                        hint: 'Past their due date',
                        color: const Color(0xFFD36370),
                        icon: Icons.warning_amber_rounded),
                  ],
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text('Task progress',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800)),
                            ),
                            Text('${(progress * 100).round()}%',
                                style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 13),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: progress,
                            backgroundColor: const Color(0xFFEDF0F7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _SectionHeader(
                  title: 'Upcoming deadlines',
                  action: 'Calendar',
                  onTap: () => widget.onOpenTab(3),
                ),
                if (upcoming.isEmpty)
                  const _SoftEmpty(
                      text: 'No upcoming deadlines. Enjoy the space.')
                else
                  ...upcoming.map((item) => _UpcomingRow(
                        item: item,
                        onTap: () => widget.onOpenTab(1),
                      )),
                const SizedBox(height: 18),
                _SectionHeader(
                  title: 'Recent activity',
                  action: 'View all',
                  onTap: widget.onOpenActivity,
                ),
                if (activities.isEmpty)
                  const _SoftEmpty(text: 'Your activity will show up here.')
                else
                  ...activities.take(4).map((activity) => _ActivityRow(
                        description:
                            activity['activity_description']?.toString() ??
                                activity['activity_type']?.toString() ??
                                '',
                        date: activity['activity_date'] == null
                            ? null
                            : DateTime.tryParse(
                                activity['activity_date'].toString()),
                      )),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _addTask,
                  icon: const Icon(Icons.add),
                  label: const Text('Add a task'),
                ),
              ],
            ),
          );
        },
      );

  int _number(dynamic value) =>
      value is int ? value : int.tryParse('$value') ?? 0;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.hint,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final String hint;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 17, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const Spacer(),
              Text('$value',
                  style: TextStyle(
                      color: color, fontSize: 28, fontWeight: FontWeight.w800)),
              Text(hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.muted, fontSize: 10)),
            ],
          ),
        ),
      );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onTap,
  });

  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
            ),
            TextButton(onPressed: onTap, child: Text(action)),
          ],
        ),
      );
}

class _SoftEmpty extends StatelessWidget {
  const _SoftEmpty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_outlined, color: AppTheme.primary),
              const SizedBox(width: 11),
              Expanded(
                  child: Text(text,
                      style: const TextStyle(color: AppTheme.muted))),
            ],
          ),
        ),
      );
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = item['due_date'] == null
        ? null
        : DateTime.tryParse(item['due_date'].toString());
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 43,
          height: 43,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F1FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(formatDate(date, pattern: 'MMM d'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppTheme.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800)),
        ),
        title: Text(item['title']?.toString() ?? '',
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${item['status']} · ${item['priority']} priority'),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.description, this.date});
  final String description;
  final DateTime? date;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(Icons.circle, size: 9, color: AppTheme.primary),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(description,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    date == null
                        ? 'Recent activity'
                        : formatDate(date, pattern: 'MMM d, h:mm a'),
                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
