import 'package:flutter/material.dart';

import '../models/home_room.dart';
import '../models/home_task.dart';
import '../theme/app_theme.dart';
import 'room_audit_screen.dart';

class AuditScreen extends StatelessWidget {
  const AuditScreen({
    super.key,
    required this.tasks,
    required this.customRooms,
    required this.onReviewFixes,
    required this.onAddRoom,
  });

  final List<HomeTask> tasks;
  final List<String> customRooms;
  final VoidCallback onReviewFixes;
  final Future<void> Function(String) onAddRoom;

  @override
  Widget build(BuildContext context) {
    final completedCount = tasks.where((task) => task.isComplete).length;
    final openCount = tasks.length - completedCount;
    final rooms = <String, List<HomeTask>>{
      for (final room in [...HomeRoom.defaultNames, ...customRooms])
        room: <HomeTask>[],
    };
    for (final task in tasks) {
      final room = HomeRoom.canonicalize(task.category);
      rooms.putIfAbsent(room, () => []).add(task);
    }
    final roomNames = rooms.keys.toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Home audit',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showAddRoomDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add room'),
              ),
            ],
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
          ...roomNames.map(
            (room) => _RoomAuditCard(
              room: room,
              tasks: rooms[room]!,
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => RoomAuditScreen(
                      room: room,
                      tasks: rooms[room]!,
                      onReviewFixes: onReviewFixes,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddRoomDialog(BuildContext context) async {
    final controller = TextEditingController();
    final existingRooms = [
      HomeRoom.generalCategory,
      ...HomeRoom.defaultNames,
      ...customRooms,
    ];
    String? errorText;
    final roomName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submitRoom() {
            final name = HomeRoom.canonicalize(controller.text);
            if (name.isEmpty) {
              setDialogState(() => errorText = 'Enter a room name.');
              return;
            }
            if (HomeRoom.containsName(existingRooms, name)) {
              setDialogState(() => errorText = 'That room already exists.');
              return;
            }
            Navigator.of(dialogContext).pop(name);
          }

          return AlertDialog(
            title: const Text('Create a room'),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 30,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Room name',
                helperText: 'Give your space a name.',
                errorText: errorText,
              ),
              onChanged: (_) {
                if (errorText != null) {
                  setDialogState(() => errorText = null);
                }
              },
              onSubmitted: (_) => submitRoom(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: submitRoom,
                child: const Text('Create room'),
              ),
            ],
          );
        },
      ),
    );
    controller.dispose();
    if (roomName != null) await onAddRoom(roomName);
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
              semanticsLabel: 'Household task completion',
              semanticsValue: '$completedCount of $totalCount tasks complete',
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
  const _RoomAuditCard({
    required this.room,
    required this.tasks,
    required this.onTap,
  });

  final String room;
  final List<HomeTask> tasks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final completedCount = tasks.where((task) => task.isComplete).length;
    final openCount = tasks.length - completedCount;
    final hasTasks = tasks.isNotEmpty;
    final statusIcon = !hasTasks
        ? Icons.circle_outlined
        : openCount == 0
            ? Icons.check_circle_rounded
            : Icons.pending_outlined;
    final statusColor =
        hasTasks && openCount == 0 ? AppTheme.orange : AppTheme.muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppTheme.line),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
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
                        !hasTasks
                            ? 'No tasks yet'
                            : openCount == 0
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
                  statusIcon,
                  color: statusColor,
                  size: 20,
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
