import 'package:flutter/material.dart';

import '../models/home_task.dart';
import '../theme/app_theme.dart';

class RoomAuditScreen extends StatelessWidget {
  const RoomAuditScreen({
    super.key,
    required this.room,
    required this.tasks,
    required this.onReviewFixes,
  });

  final String room;
  final List<HomeTask> tasks;
  final VoidCallback onReviewFixes;

  @override
  Widget build(BuildContext context) {
    final completedTasks = tasks.where((task) => task.isComplete).toList();
    final openTasks = tasks.where((task) => !task.isComplete).toList();
    final progress =
        tasks.isEmpty ? 0.0 : completedTasks.length / tasks.length;

    return Scaffold(
      appBar: AppBar(title: Text(room)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
          children: [
            Text(
              'Room audit',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Review tasks and progress for $room.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.muted,
                  ),
            ),
            const SizedBox(height: 20),
            _RoomProgressCard(
              room: room,
              taskCount: tasks.length,
              completedCount: completedTasks.length,
              openCount: openTasks.length,
              progress: progress,
            ),
            const SizedBox(height: 24),
            if (openTasks.isNotEmpty) ...[
              _SectionHeading(
                title: 'Needs attention',
                count: openTasks.length,
              ),
              const SizedBox(height: 10),
              ...openTasks.map(
                (task) => _RoomTaskTile(task: task, isComplete: false),
              ),
              const SizedBox(height: 14),
            ],
            if (completedTasks.isNotEmpty) ...[
              _SectionHeading(
                title: 'Completed',
                count: completedTasks.length,
              ),
              const SizedBox(height: 10),
              ...completedTasks.map(
                (task) => _RoomTaskTile(task: task, isComplete: true),
              ),
            ],
            if (tasks.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.line),
                ),
                child: const Text(
                  'No tasks have been added to this room yet.',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                onReviewFixes();
              },
              icon: const Icon(Icons.checklist_rounded),
              label: Text(tasks.isEmpty ? 'Add tasks in Fix List' : 'Open Fix List'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomProgressCard extends StatelessWidget {
  const _RoomProgressCard({
    required this.room,
    required this.taskCount,
    required this.completedCount,
    required this.openCount,
    required this.progress,
  });

  final String room;
  final int taskCount;
  final int completedCount;
  final int openCount;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final status = taskCount == 0
        ? 'No tasks yet'
        : openCount == 0
            ? 'All caught up'
            : '$openCount ${openCount == 1 ? 'task needs' : 'tasks need'} attention';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.orange,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            room.toUpperCase(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            status,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$completedCount of $taskCount tasks complete',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        Text(
          '$count',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppTheme.orange,
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}

class _RoomTaskTile extends StatelessWidget {
  const _RoomTaskTile({required this.task, required this.isComplete});

  final HomeTask task;
  final bool isComplete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line),
      ),
      child: ListTile(
        leading: Icon(
          isComplete
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: isComplete ? AppTheme.orange : AppTheme.muted,
        ),
        title: Text(
          task.title,
          style: TextStyle(
            color: isComplete ? AppTheme.muted : AppTheme.ink,
            decoration: isComplete ? TextDecoration.lineThrough : null,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
