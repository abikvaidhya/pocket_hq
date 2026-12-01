import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';

import '../../core/router/app_router.dart';
import '../../providers/habits_provider.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/notes_provider.dart';
import '../../providers/carts_provider.dart';
import '../../providers/trips_provider.dart';
import '../../providers/focus_provider.dart';
import '../bottom_nav_bar.dart';

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();

    return Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      child: Text(
                        'Pocket HQ',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _DrawerDestination(
                      icon: Iconsax.shopping_cart,
                      title: 'To Get',
                      route: AppRoutes.carts,
                    ),
                    _DrawerDestination(
                      icon: Iconsax.notification,
                      title: 'Reminders',
                      route: AppRoutes.reminders,
                    ),
                    _DrawerDestination(
                      icon: Iconsax.map,
                      title: 'Trips',
                      route: AppRoutes.trips,
                    ),
                    _DrawerDestination(
                      icon: Iconsax.chart_2,
                      title: 'Screen time usage',
                      route: AppRoutes.focus,
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: IconButton(
                    tooltip: 'Settings',
                    onPressed: () {
                      AppRouter.push(context, AppRoutes.settings);
                    },
                    icon: const Icon(Iconsax.setting_2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      drawerEnableOpenDragGesture: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Open navigation menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
            icon: const Icon(Icons.menu),
          ),
        ),
        title: Text(
          _greeting(),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          physics: const BouncingScrollPhysics(),
          children: [
            // Date subtitle
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                _formatDate(now),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),

            // 1. Habits & Reminders
            const _HabitsRemindersSection(),
            const SizedBox(height: 14),

            // 2. Notes
            const _NotesSection(),
            const SizedBox(height: 14),

            // 3. Shopping Cart
            const _ShoppingCartSection(),
            const SizedBox(height: 14),

            // 4. Trips
            const _TripsSection(),
            const SizedBox(height: 14),

            // 5. Screen Time Usage
            const _ScreenTimeSection(),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNav(currentIndex: 1),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _formatDate(DateTime date) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }
}

// ── 1. Habits & Reminders Section ──────────────────────────────────────────
class _HabitsRemindersSection extends ConsumerWidget {
  const _HabitsRemindersSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final activeHabits = ref.watch(activeHabitsProvider);
    final completedHabits = activeHabits.where((h) => h.isCompletedToday).length;

    final reminders = ref.watch(remindersProvider);
    final activeReminders = reminders.where((r) => !r.completed).length;
    final completedReminders = reminders.where((r) => r.completed).length;
    final totalReminders = reminders.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Iconsax.task_square,
                    color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Habits & Reminders',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Habits Today',
                    value: '$completedHabits / ${activeHabits.length}',
                    sub: activeHabits.isEmpty
                        ? 'No active habits'
                        : '${(completedHabits / activeHabits.length * 100).toInt()}% completed',
                    onTap: () => AppRouter.push(context, AppRoutes.habits),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniStat(
                    label: 'Reminders',
                    value: '$completedReminders / $totalReminders',
                    sub: '$activeReminders upcoming',
                    onTap: () => AppRouter.push(context, AppRoutes.reminders),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── 2. Notes Section ────────────────────────────────────────────────────────
class _NotesSection extends ConsumerWidget {
  const _NotesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notes = ref.watch(notesProvider);
    final preview = notes.take(4).toList();

    return Card(
      child: InkWell(
        onTap: () => AppRouter.push(context, AppRoutes.notes),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Iconsax.note_2,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Notes',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '${notes.length}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right,
                          size: 20,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (preview.isEmpty)
                Text(
                  'No notes yet. Tap to create one.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                )
              else
                Column(
                  children: preview.map((n) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(Icons.circle,
                              size: 6, color: theme.colorScheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              n.title.isEmpty ? 'Untitled note' : n.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (n.isPinned)
                            Icon(Iconsax.star,
                                size: 14, color: theme.colorScheme.primary),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 3. Shopping Cart Section ────────────────────────────────────────────────
class _ShoppingCartSection extends ConsumerWidget {
  const _ShoppingCartSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cart = ref.watch(pinnedCartProvider);
    final uncheckedItems =
        cart?.items.where((i) => !i.checked).take(5).toList() ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => AppRouter.push(context, AppRoutes.carts),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Iconsax.shopping_cart,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        cart?.title ?? 'Shopping Cart',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        cart == null
                            ? '0 items'
                            : '${cart.items.where((i) => !i.checked).length} left',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right,
                          size: 20,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (cart == null || uncheckedItems.isEmpty)
              InkWell(
                onTap: () => AppRouter.push(context, AppRoutes.carts),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    cart == null
                        ? 'No shopping list created yet.'
                        : 'All items checked off! Tap to view cart.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              )
            else
              Column(
                children: uncheckedItems.map((item) {
                  return CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    title: Text(
                      item.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: item.checked,
                    onChanged: (_) {
                      ref
                          .read(cartsProvider.notifier)
                          .toggleItem(cart.id, item.id);
                    },
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

// ── 4. Trips Section ────────────────────────────────────────────────────────
class _TripsSection extends ConsumerWidget {
  const _TripsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tripsState = ref.watch(tripsProvider);
    final activeTrip = tripsState.activeTrip;
    final totalTrips = tripsState.trips.length;

    return Card(
      child: InkWell(
        onTap: () => AppRouter.push(context, AppRoutes.trips),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Iconsax.map,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Trips',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Icon(Icons.chevron_right,
                      size: 20,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                ],
              ),
              const SizedBox(height: 12),
              if (activeTrip != null)
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: activeTrip.isPaused ? Colors.amber : theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeTrip.isPaused ? 'Paused · ${activeTrip.title}' : 'Recording · ${activeTrip.title}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${activeTrip.formattedDistance} · ${activeTrip.formattedDuration}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                Text(
                  totalTrips == 0
                      ? 'No trips logged yet. Tap to start tracking.'
                      : '$totalTrips logged ${totalTrips == 1 ? 'trip' : 'trips'}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 5. Screen Time Usage Section ───────────────────────────────────────────
class _ScreenTimeSection extends ConsumerWidget {
  const _ScreenTimeSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final focusState = ref.watch(focusProvider);
    final topApps = focusState.apps.take(3).toList();

    return Card(
      child: InkWell(
        onTap: () => AppRouter.push(context, AppRoutes.focus),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Iconsax.chart_2,
                          color: theme.colorScheme.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Screen Time Usage',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        focusState.formatted,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right,
                          size: 20,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!focusState.hasPermission)
                Text(
                  'Tap to grant usage access permission.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                )
              else if (topApps.isEmpty)
                Text(
                  'No app usage recorded today.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                )
              else
                Column(
                  children: topApps.map((app) {
                    final hours = (app.totalTimeMs / 3600000).toStringAsFixed(1);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              app.appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '$hours hrs',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final VoidCallback onTap;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Icons.chevron_right,
                      size: 14,
                      color: theme.colorScheme.primary.withValues(alpha: 0.6)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerDestination extends StatelessWidget {
  final IconData icon;
  final String title;
  final String route;

  const _DrawerDestination({
    required this.icon,
    required this.title,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        AppRouter.push(context, route);
      },
    );
  }
}
