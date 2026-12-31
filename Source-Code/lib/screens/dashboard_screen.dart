import 'package:flutter/material.dart';

import '../models/home_task.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.tasks,
    required this.roomCount,
    required this.onOpenTasks,
    required this.onToggleTask,
  });

  final List<HomeTask> tasks;
  final int roomCount;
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
                  color: AppTheme.orangeSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.home_rounded, color: AppTheme.orange),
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
                backgroundColor: AppTheme.orangeSoft,
                child: Icon(Icons.spa_outlined, color: AppTheme.orange),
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
            'Welcome home.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your home, all in one place.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
          const SizedBox(height: 22),
          _HomeCard(
            openCount: openTasks.length,
            onOpenTasks: onOpenTasks,
          ),
          const SizedBox(height: 18),
          _AuditSummaryCard(
            tasks: tasks,
            completedCount: completedCount,
            openCount: openTasks.length,
            onReviewTasks: onOpenTasks,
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
                const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.orange),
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
        color: AppTheme.orange,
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
                fontSize: 12,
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
              backgroundColor: AppTheme.orangeSoft,
              foregroundColor: AppTheme.orange,
            ),
            child: const Text('View your tasks'),
          ),
        ],
      ),
    );
  }
}

class _AuditSummaryCard extends StatelessWidget {
  const _AuditSummaryCard({
    required this.tasks,
    required this.completedCount,
    required this.openCount,
    required this.onReviewTasks,
  });

  final List<HomeTask> tasks;
  final int completedCount;
  final int openCount;
  final VoidCallback onReviewTasks;

  @override
  Widget build(BuildContext context) {
    final totalCount = tasks.length;
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;
    final status = totalCount == 0
        ? 'Start your audit'
        : openCount == 0
            ? 'All caught up'
            : '$openCount ${openCount == 1 ? 'task needs' : 'tasks need'} attention';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.orangeSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  size: 20,
                  color: AppTheme.orange,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Audit summary',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppTheme.ink,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.muted,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            totalCount == 0
                ? 'Add a home task to begin.'
                : '$completedCount of $totalCount tasks complete',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              semanticsLabel: 'Household task completion',
              semanticsValue: '$completedCount of $totalCount tasks complete',
              minHeight: 7,
              color: AppTheme.orange,
              backgroundColor: AppTheme.orangeSoft,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _AuditMetric(label: 'Completed', value: '$completedCount'),
              _AuditMetric(label: 'To do', value: '$openCount'),
              _AuditMetric(
                label: 'Rooms',
                value: roomCount.toString(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReviewTasks,
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Review tasks'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditMetric extends StatelessWidget {
  const _AuditMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.ink,
                fontWeight: FontWeight.w800,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.muted,
              ),
        ),
      ],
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
          icon: const Icon(Icons.circle_outlined, color: AppTheme.orange),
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
            Icon(Icons.done_all_rounded, color: AppTheme.orange),
            SizedBox(width: 12),
            Text('Nothing on your list right now.'),
          ],
        ),
      );
}
