import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

import '../../data/models/reminder.dart';
import '../../providers/reminders_provider.dart';

class RemindersPage extends ConsumerStatefulWidget {
  const RemindersPage({super.key});

  @override
  ConsumerState<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends ConsumerState<RemindersPage> {
  String? _error;

  Future<void> _showTypeSheet() async {
    final labelCtrl = TextEditingController();
    Duration? selectedDuration = const Duration(minutes: 15);
    DateTime? customDateTime;
    bool isCustom = false;

    try {
      final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setModal) {
              final bottom = MediaQuery.of(ctx).viewInsets.bottom;
              return Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottom),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Quick Reminder',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: labelCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Label (optional)',
                        hintText: 'Turn off stove',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Remind in',
                        style: Theme.of(ctx).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in const [
                          Duration(minutes: 5),
                          Duration(minutes: 10),
                          Duration(minutes: 15),
                          Duration(minutes: 30),
                          Duration(hours: 1),
                          Duration(hours: 2),
                          Duration(hours: 4),
                          Duration(hours: 6),
                          Duration(hours: 8),
                          Duration(hours: 10),
                        ])
                          ChoiceChip(
                            label: Text(_durLabel(d)),
                            selected: !isCustom && selectedDuration == d,
                            onSelected: (_) {
                              setModal(() {
                                isCustom = false;
                                selectedDuration = d;
                              });
                            },
                          ),
                        ChoiceChip(
                          label: const Text('Custom'),
                          selected: isCustom,
                          onSelected: (_) async {
                            final now = DateTime.now();
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay.fromDateTime(
                                now.add(const Duration(minutes: 30)),
                              ),
                            );
                            if (picked != null) {
                              final target = DateTime(
                                now.year,
                                now.month,
                                now.day,
                                picked.hour,
                                picked.minute,
                              );
                              if (target.isBefore(now)) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Cannot select a time that has already passed for today.',
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                setModal(() {
                                  isCustom = true;
                                  customDateTime = target;
                                });
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    if (isCustom && customDateTime != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Scheduled for: ${DateFormat('EEE, MMM d · h:mm a').format(customDateTime!)}',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () {
                        if (isCustom && customDateTime == null) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Please select a valid custom time.'),
                            ),
                          );
                          return;
                        }
                        Navigator.pop(ctx, true);
                      },
                      child: const Text('Set reminder'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );

      if (ok != true) return;

      final label =
          labelCtrl.text.trim().isEmpty ? 'Reminder' : labelCtrl.text.trim();
      final when = isCustom
          ? customDateTime!
          : DateTime.now().add(selectedDuration ?? const Duration(minutes: 15));

      await ref.read(remindersProvider.notifier).addManual(
            label: label,
            triggerAt: when,
            kind: 'timer',
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Quick Reminder: "$label" · ${_fmt(when)}')),
      );
    } finally {
      labelCtrl.dispose();
    }
  }

  static String _durLabel(Duration d) {
    if (d.inHours >= 1 && d.inMinutes % 60 == 0) return '${d.inHours}h';
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }

  String _fmt(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final time = DateFormat('h:mm a').format(dt);
    if (day == today) return 'today $time';
    if (day == today.add(const Duration(days: 1))) return 'tomorrow $time';
    return DateFormat('EEE, MMM d · h:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reminders = ref.watch(remindersProvider);
    final active = reminders.where((r) => !r.completed).toList()
      ..sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    final done = reminders.where((r) => r.completed).toList()
      ..sort((a, b) => b.triggerAt.compareTo(a.triggerAt));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
      ),
      body: Column(
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          Expanded(
            child: active.isEmpty && done.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Iconsax.notification,
                            size: 64,
                            color: theme.colorScheme.primary.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No reminders yet',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap the button below to add quick reminders.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      if (active.isNotEmpty) ...[
                        Text(
                          'UPCOMING',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...active.map(
                          (r) => _ReminderTile(
                            reminder: r,
                            timeLabel: _fmt(r.triggerAt),
                            onDone: () => ref
                                .read(remindersProvider.notifier)
                                .complete(r.id),
                            onDelete: () => ref
                                .read(remindersProvider.notifier)
                                .delete(r.id),
                          ),
                        ),
                      ],
                      if (done.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'DONE',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.45),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...done.take(10).map(
                              (r) => _ReminderTile(
                                reminder: r,
                                timeLabel: _fmt(r.triggerAt),
                                done: true,
                                onDone: null,
                                onDelete: () => ref
                                    .read(remindersProvider.notifier)
                                    .delete(r.id),
                              ),
                            ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showTypeSheet,
        icon: const Icon(Iconsax.add),
        label: const Text('Add reminder'),
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  final Reminder reminder;
  final String timeLabel;
  final bool done;
  final VoidCallback? onDone;
  final VoidCallback onDelete;

  const _ReminderTile({
    required this.reminder,
    required this.timeLabel,
    this.done = false,
    required this.onDone,
    required this.onDelete,
  });

  IconData get _icon {
    switch (reminder.kind) {
      case 'timer':
        return Iconsax.timer_1;
      case 'alarm':
        return Iconsax.alarm;
      default:
        return Iconsax.notification;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GridStorageCheckShim(
      child: Dismissible(
        key: ValueKey(reminder.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          margin: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.error.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Iconsax.trash, color: theme.colorScheme.error),
        ),
        child: Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: Icon(
              _icon,
              color: done
                  ? theme.colorScheme.onSurface.withValues(alpha: 0.35)
                  : theme.colorScheme.primary,
            ),
            title: Text(
              _ReminderTileShim.getLabel(reminder),
              style: theme.textTheme.titleMedium?.copyWith(
                decoration: done ? TextDecoration.lineThrough : null,
                color: done
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.4)
                    : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${reminder.kindLabel} · $timeLabel',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            trailing: done
                ? null
                : IconButton(
                    tooltip: 'Mark done',
                    onPressed: onDone,
                    icon: const Icon(Iconsax.tick_circle),
                  ),
          ),
        ),
      ),
    );
  }
}

class GridStorageCheckShim extends StatelessWidget {
  final Widget child;
  const GridStorageCheckShim({super.key, required this.child});
  @override
  Widget build(BuildContext context) => child;
}

class _ReminderTileShim {
  static String getLabel(Reminder reminder) => reminder.label;
}
