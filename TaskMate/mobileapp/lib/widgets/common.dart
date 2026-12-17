import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:taskmate_mobile/models/task.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? const Color(0xFFB54755) : AppTheme.ink,
      behavior: SnackBarBehavior.floating,
    ));
}

String formatDate(DateTime? date, {String pattern = 'MMM d, yyyy'}) =>
    date == null ? 'No due date' : DateFormat(pattern).format(date.toLocal());

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Delete',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Widget loadingView() => const Center(child: CircularProgressIndicator());

Widget errorView(Object error, VoidCallback retry) => Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 42, color: AppTheme.muted),
            const SizedBox(height: 12),
            Text(
                error is ApiException
                    ? error.toString()
                    : 'Something went wrong.',
                textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );

Widget emptyView(String title, String subtitle,
        {IconData icon = Icons.checklist}) =>
    Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppTheme.primary),
            const SizedBox(height: 12),
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.muted)),
          ],
        ),
      ),
    );

class TaskStatusChip extends StatelessWidget {
  const TaskStatusChip({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Completed' => const Color(0xFF278361),
      'In Progress' => const Color(0xFFB57B2F),
      _ => AppTheme.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w700)),
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    this.onTap,
    this.onComplete,
    this.onDelete,
    super.key,
  });

  final TaskItem task;
  final VoidCallback? onTap;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final priorityColor = switch (task.priority) {
      'High' => const Color(0xFFD75C6A),
      'Low' => const Color(0xFF39A27C),
      _ => const Color(0xFFE3A34F),
    };
    final overdue = task.dueDate != null &&
        task.status != 'Completed' &&
        task.dueDate!.isBefore(DateTime.now().copyWith(
          hour: 0,
          minute: 0,
          second: 0,
          millisecond: 0,
        ));
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(task.title,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                  TaskStatusChip(status: task.status),
                ],
              ),
              if (task.description?.isNotEmpty == true) ...[
                const SizedBox(height: 7),
                Text(task.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.muted)),
              ],
              const SizedBox(height: 11),
              Wrap(
                spacing: 13,
                runSpacing: 7,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _meta(Icons.flag_rounded, task.priority, priorityColor),
                  _meta(Icons.folder_outlined,
                      task.categoryName ?? 'Uncategorized', AppTheme.muted),
                  _meta(
                    Icons.event_outlined,
                    formatDate(task.dueDate, pattern: 'MMM d'),
                    overdue ? const Color(0xFFD75C6A) : AppTheme.muted,
                  ),
                ],
              ),
              if (onComplete != null || onDelete != null) ...[
                const Divider(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onComplete != null)
                      TextButton.icon(
                        onPressed: onComplete,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Complete'),
                      ),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Delete task',
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline),
                        color: const Color(0xFFD75C6A),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(IconData icon, String text, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 11, color: color)),
        ],
      );
}
