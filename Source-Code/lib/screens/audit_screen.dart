import 'package:flutter/material.dart';

import '../models/home_task.dart';
import '../theme/app_theme.dart';

class AuditScreen extends StatelessWidget {
  const AuditScreen({
    super.key,
    required this.tasks,
    required this.onReviewFixes,
  });

  final List<HomeTask> tasks;
  final VoidCallback onReviewFixes;

  @override
  Widget build(BuildContext context) {
    final completedCount = tasks.where((task) => task.isComplete).length;
    final openCount = tasks.length - completedCount;
    final rooms = <String, List<HomeTask>>{};
    for (final task in tasks) {
      rooms.putIfAbsent(task.category, () => []).add(task);
    }
    final roomNames = rooms.keys.toList()..sort();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        children: [
          Text(
            'Home audit',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 5),
          const Text(
            'A room-by-room check of your household tasks.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 20),
          _AuditOverview(
            totalCount: tasks.length,
            completedCount: completedCount,
            openCount: openCount,
            onReviewFixes: onReviewFixes,
          ),
          const SizedBox(height: 26),
          Text(
            'By room',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          if (roomNames.isEmpty)
            const _EmptyAudit()
          else
            ...roomNames.map(
              (room) => _RoomAuditCard(
                room: room,
                tasks: rooms[room]!,
              ),
            ),
        ],
      ),
    );
  }
}

class _AuditOverview extends StatelessWidget {
  const _AuditOverview({
    required this.totalCount,
    required this.completedCount,
    required this.openCount,
    required this.onReviewFixes,
  });

  final int totalCount;
  final int completedCount;
  final int openCount;
  final VoidCallback onReviewFixes;

  @override
  Widget build(BuildContext context) {
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;
    return Container(
      padding: const EdgeInsets.all(20),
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
              const Icon(Icons.fact_check_outlined, color: AppTheme.orange),
              const SizedBox(width: 9),
              Text(
                'Checklist status',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            totalCount == 0
                ? 'Add tasks to start your home audit.'
                : '$completedCount of $totalCount tasks complete',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.muted,
                ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: AppTheme.orange,
              backgroundColor: AppTheme.orangeSoft,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CountMetric(
                  label: 'Completed',
                  count: completedCount,
                ),
              ),
              Expanded(
                child: _CountMetric(
                  label: 'Needs attention',
                  count: openCount,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReviewFixes,
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Open fix list'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountMetric extends StatelessWidget {
  const _CountMetric({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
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

class _RoomAuditCard extends StatelessWidget {
  const _RoomAuditCard({required this.room, required this.tasks});

  final String room;
  final List<HomeTask> tasks;

  @override
  Widget build(BuildContext context) {
    final completedCount = tasks.where((task) => task.isComplete).length;
    final openCount = tasks.length - completedCount;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.orangeSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.meeting_room_outlined,
              color: AppTheme.orange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  openCount == 0
                      ? '$completedCount completed'
                      : '$openCount to do · $completedCount completed',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.muted,
                      ),
                ),
              ],
            ),
          ),
          Icon(
            openCount == 0
                ? Icons.check_circle_rounded
                : Icons.pending_outlined,
            color: openCount == 0 ? AppTheme.orange : AppTheme.muted,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _EmptyAudit extends StatelessWidget {
  const _EmptyAudit();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.line),
        ),
        child: const Text(
          'Your room audit will appear here when you add a task.',
          style: TextStyle(color: AppTheme.muted),
        ),
      );
}
