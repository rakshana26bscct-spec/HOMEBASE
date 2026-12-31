import 'package:flutter/material.dart';

import '../models/home_room.dart';
import '../models/home_task.dart';
import '../theme/app_theme.dart';
import 'hazard_fix_list_panel.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.tasks,
    required this.customRooms,
    required this.hazardRefreshToken,
    required this.onToggleTask,
    required this.onAddTask,
  });

  final List<HomeTask> tasks;
  final List<String> customRooms;
  final int hazardRefreshToken;
  final ValueChanged<HomeTask> onToggleTask;
  final void Function(String title, String category) onAddTask;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String _filter = 'All';
  bool _showHazards = false;

  @override
  Widget build(BuildContext context) {
    final visibleTasks = widget.tasks.where((task) {
      if (_filter == 'To do') return !task.isComplete;
      if (_filter == 'Done') return task.isComplete;
      return true;
    }).toList();

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fix list',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppTheme.ink,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _showHazards
                            ? 'Unresolved checklist items by room'
                            : '${widget.tasks.where((task) => !task.isComplete).length} tasks left to do',
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
                if (!_showHazards)
                  FilledButton.icon(
                    onPressed: _showAddTaskDialog,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Tasks')),
                ButtonSegment(value: true, label: Text('Hazards')),
              ],
              selected: {_showHazards},
              onSelectionChanged: (selection) =>
                  setState(() => _showHazards = selection.single),
            ),
          ),
          if (!_showHazards)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
              child: Row(
                children: ['All', 'To do', 'Done'].map((filter) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                  );
                }).toList(),
              ),
            ),
          Expanded(
            child: _showHazards
                ? HazardFixListPanel(
                    rooms: [...HomeRoom.defaultNames, ...widget.customRooms],
                    refreshToken: widget.hazardRefreshToken,
                  )
                : _buildTaskList(visibleTasks),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(List<HomeTask> visibleTasks) {
    if (visibleTasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.task_alt_rounded,
                size: 48,
                color: AppTheme.orange,
              ),
              const SizedBox(height: 14),
              Text(
                _filter == 'Done'
                    ? 'Nothing completed yet'
                    : "You're all caught up",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add a task whenever something needs doing.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
      itemCount: visibleTasks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final task = visibleTasks[index];
        return _TaskTile(
          task: task,
          onChanged: () => widget.onToggleTask(task),
        );
      },
    );
  }

  Future<void> _showAddTaskDialog() async {
    var titleInput = '';
    var category = HomeRoom.generalCategory;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add a task'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'What needs doing?',
                  hintText: 'e.g. Take out the recycling',
                ),
                onChanged: (value) => setDialogState(() => titleInput = value),
                onSubmitted: (value) {
                  titleInput = value;
                  final title = value.trim();
                  if (title.isNotEmpty) {
                    Navigator.of(context).pop((title, category));
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Room'),
                items:
                    [
                          HomeRoom.generalCategory,
                          ...HomeRoom.defaultNames,
                          ...widget.customRooms,
                        ]
                        .map(
                          (space) => DropdownMenuItem(
                            value: space,
                            child: Text(space),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => category = value);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: titleInput.trim().isEmpty
                  ? null
                  : () {
                      final title = titleInput.trim();
                      Navigator.of(context).pop((title, category));
                    },
              child: const Text('Add task'),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      widget.onAddTask(result.$1, result.$2);
    }
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task, required this.onChanged});

  final HomeTask task;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          value: task.isComplete,
          onChanged: (_) => onChanged(),
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppTheme.orange,
          title: Text(
            task.title,
            style: TextStyle(
              color: task.isComplete ? AppTheme.muted : AppTheme.ink,
              fontWeight: FontWeight.w700,
              decoration: task.isComplete ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(task.category),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
