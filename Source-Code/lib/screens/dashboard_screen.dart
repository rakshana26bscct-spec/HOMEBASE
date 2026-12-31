import 'package:flutter/material.dart';

import '../models/home_task.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.tasks,
    required this.onOpenTasks,
    required this.onToggleTask,
  });

  final List<HomeTask> tasks;
  final VoidCallback onOpenTasks;
  final ValueChanged<HomeTask> onToggleTask;

  @override
  Widget build(BuildContext context) {
    final openTasks = tasks.where((task) => !task.isComplete).toList();
    final completedCount = tasks.length - openTasks.length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.home_rounded, color: AppTheme.green),
              ),
              const SizedBox(width: 11),
              Text(
                'HOMEBASE',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.ink,
                    ),
              ),
              const Spacer(),
              const CircleAvatar(
                backgroundColor: Color(0xFFE5EEE6),
                child: Icon(Icons.spa_outlined, color: AppTheme.green),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            _greeting(),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Make yourself at home.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 22),
          _HomeCard(
            openCount: openTasks.length,
            onOpenTasks: onOpenTasks,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Completed',
                  value: '$completedCount',
                  tint: const Color(0xFFE4EFE7),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: _StatCard(
                  icon: Icons.weekend_outlined,
                  label: 'Your spaces',
                  value: '4',
                  tint: Color(0xFFF2EBDD),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Coming up',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
              ),
              TextButton(
                onPressed: onOpenTasks,
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (openTasks.isEmpty)
            const _EmptyTasks()
          else
            ...openTasks.take(3).map(
                  (task) => _DashboardTask(
                    task: task,
                    onToggle: () => onToggleTask(task),
                  ),
                ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.green),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'A little care goes a long way. Keep your home tasks in one calm place.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.muted,
                          height: 1.35,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _HomeCard extends StatelessWidget {
  const _HomeCard({required this.openCount, required this.onOpenTasks});

  final int openCount;
  final VoidCallback onOpenTasks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.green,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'YOUR HOME, IN GOOD HANDS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            openCount == 0
                ? 'You’re all caught up.'
                : '$openCount ${openCount == 1 ? 'thing' : 'things'} to take care of',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Small steps make a happy home.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.75)),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onOpenTasks,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE8EFE6),
              foregroundColor: AppTheme.green,
            ),
            child: const Text('View your tasks'),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: AppTheme.green),
          ),
          const SizedBox(height: 12),
          Text(value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w800,
                  )),
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                  )),
        ],
      ),
    );
  }
}

class _DashboardTask extends StatelessWidget {
  const _DashboardTask({required this.task, required this.onToggle});

  final HomeTask task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: ListTile(
        onTap: onToggle,
        leading: IconButton(
          tooltip: 'Mark ${task.title} complete',
          onPressed: onToggle,
          icon: const Icon(Icons.circle_outlined, color: AppTheme.green),
        ),
        title: Text(
          task.title,
          style: const TextStyle(
            color: AppTheme.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(task.category),
      ),
    );
  }
}

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.line),
        ),
        child: const Row(
          children: [
            Icon(Icons.done_all_rounded, color: AppTheme.green),
            SizedBox(width: 12),
            Text('Nothing on your list right now.'),
          ],
        ),
      );
}
