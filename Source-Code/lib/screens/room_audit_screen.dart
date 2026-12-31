import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fall_hazard_check.dart';
import '../models/home_task.dart';
import '../theme/app_theme.dart';

class RoomAuditScreen extends StatefulWidget {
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
  State<RoomAuditScreen> createState() => _RoomAuditScreenState();
}

class _RoomAuditScreenState extends State<RoomAuditScreen> {
  Set<String> _checkedHazards = {};
  Map<String, String> _hazardNotes = {};
  Map<String, HazardRiskLevel> _hazardRiskLevels = {};
  Set<String> _savingRiskIds = {};
  bool _isLoadingChecks = true;
  bool _isSavingChecks = false;

  String get _checklistPreferenceKey =>
      'homebase.fall_checks.${Uri.encodeComponent(widget.room)}';

  String _hazardNotePreferenceKey(String id) =>
      'homebase.fall_notes.${Uri.encodeComponent(widget.room)}.$id';

  String _hazardRiskPreferenceKey(String id) =>
      'homebase.fall_risk.${Uri.encodeComponent(widget.room)}.$id';

  @override
  void initState() {
    super.initState();
    _restoreHazardChecks();
  }

  Future<void> _restoreHazardChecks() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedChecks =
          preferences.getStringList(_checklistPreferenceKey) ?? [];
      final notes = <String, String>{};
      final riskLevels = <String, HazardRiskLevel>{};
      for (final hazard in FallHazardChecks.forRoom(widget.room)) {
        final note = preferences.getString(_hazardNotePreferenceKey(hazard.id));
        if (note != null && note.trim().isNotEmpty) {
          notes[hazard.id] = note;
        }
        final savedRisk = preferences.getString(
          _hazardRiskPreferenceKey(hazard.id),
        );
        for (final level in HazardRiskLevel.values) {
          if (level.name == savedRisk) {
            riskLevels[hazard.id] = level;
            break;
          }
        }
      }
      if (mounted) {
        setState(() {
          _checkedHazards = savedChecks.toSet();
          _hazardNotes = notes;
          _hazardRiskLevels = riskLevels;
        });
      }
    } on Object catch (error) {
      _showStorageError('Could not load this room audit: $error');
    } finally {
      if (mounted) setState(() => _isLoadingChecks = false);
    }
  }

  Future<void> _toggleHazard(String id, bool isChecked) async {
    if (_isLoadingChecks || _isSavingChecks) return;

    final previousChecks = _checkedHazards;
    final updatedChecks = Set<String>.from(_checkedHazards);
    if (isChecked) {
      updatedChecks.add(id);
    } else {
      updatedChecks.remove(id);
    }
    setState(() {
      _checkedHazards = updatedChecks;
      _isSavingChecks = true;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setStringList(
        _checklistPreferenceKey,
        updatedChecks.toList()..sort(),
      );
      if (!saved) throw StateError('The device did not save this checklist.');
    } on Object catch (error) {
      if (mounted) {
        setState(() => _checkedHazards = previousChecks);
        _showStorageError('Could not save this checklist: $error');
      }
    } finally {
      if (mounted) setState(() => _isSavingChecks = false);
    }
  }

  Future<void> _editHazardNote(FallHazardCheck hazard) async {
    final controller = TextEditingController(
      text: _hazardNotes[hazard.id] ?? '',
    );
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Note for ${hazard.label}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Hazard note',
            hintText: 'Describe what you noticed or what needs attention.',
            alignLabelWithHint: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Save note'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note == null || !mounted) return;

    final trimmedNote = note.trim();
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = trimmedNote.isEmpty
          ? await preferences.remove(_hazardNotePreferenceKey(hazard.id))
          : await preferences.setString(
              _hazardNotePreferenceKey(hazard.id),
              trimmedNote,
            );
      if (!saved) throw StateError('The device did not save this note.');
      if (!mounted) return;
      setState(() {
        if (trimmedNote.isEmpty) {
          _hazardNotes.remove(hazard.id);
        } else {
          _hazardNotes[hazard.id] = trimmedNote;
        }
      });
    } on Object catch (error) {
      _showStorageError('Could not save this note: $error');
    }
  }

  Future<void> _setHazardRisk(
    String id,
    HazardRiskLevel? riskLevel,
  ) async {
    if (_savingRiskIds.contains(id)) return;

    final previousRisk = _hazardRiskLevels[id];
    setState(() {
      _savingRiskIds.add(id);
      if (riskLevel == null) {
        _hazardRiskLevels.remove(id);
      } else {
        _hazardRiskLevels[id] = riskLevel;
      }
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = riskLevel == null
          ? await preferences.remove(_hazardRiskPreferenceKey(id))
          : await preferences.setString(
              _hazardRiskPreferenceKey(id),
              riskLevel.name,
            );
      if (!saved) throw StateError('The device did not save this risk level.');
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          if (previousRisk == null) {
            _hazardRiskLevels.remove(id);
          } else {
            _hazardRiskLevels[id] = previousRisk;
          }
        });
        _showStorageError('Could not save this risk level: $error');
      }
    } finally {
      if (mounted) setState(() => _savingRiskIds.remove(id));
    }
  }

  void _showStorageError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedTasks =
        widget.tasks.where((task) => task.isComplete).toList();
    final openTasks = widget.tasks.where((task) => !task.isComplete).toList();
    final hazards = FallHazardChecks.forRoom(widget.room);
    final checkedCount =
        hazards.where((hazard) => _checkedHazards.contains(hazard.id)).length;
    final progress = widget.tasks.isEmpty
        ? 0.0
        : completedTasks.length / widget.tasks.length;

    return Scaffold(
      appBar: AppBar(title: Text(widget.room)),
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
              'Review tasks and progress for ${widget.room}.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.muted,
                  ),
            ),
            const SizedBox(height: 20),
            _RoomProgressCard(
              room: widget.room,
              taskCount: widget.tasks.length,
              completedCount: completedTasks.length,
              openCount: openTasks.length,
              progress: progress,
            ),
            const SizedBox(height: 24),
            _SectionHeading(
              title: 'Fall hazard checklist',
              count: '$checkedCount/${hazards.length}',
            ),
            const SizedBox(height: 6),
            Text(
              'Mark items after checking them. Leave concerns unchecked for follow-up.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                    height: 1.4,
                  ),
            ),
            const SizedBox(height: 10),
            if (_isLoadingChecks)
              const Text(
                'Loading checklist...',
                style: TextStyle(color: AppTheme.muted),
              )
            else
              ...hazards.map(
                (hazard) => _HazardCheckTile(
                  key: ValueKey('fall-hazard-${hazard.id}'),
                  hazardId: hazard.id,
                  label: hazard.label,
                  isChecked: _checkedHazards.contains(hazard.id),
                  note: _hazardNotes[hazard.id],
                  riskLevel: _hazardRiskLevels[hazard.id],
                  enabled: !_isSavingChecks,
                  isSavingRisk: _savingRiskIds.contains(hazard.id),
                  onEditNote: () => _editHazardNote(hazard),
                  onRiskChanged: (riskLevel) =>
                      _setHazardRisk(hazard.id, riskLevel),
                  onChanged: (value) =>
                      _toggleHazard(hazard.id, value ?? false),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'This checklist is a starting point, not a full safety assessment.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                  ),
            ),
            const SizedBox(height: 24),
            if (openTasks.isNotEmpty) ...[
              _SectionHeading(
                title: 'Needs attention',
                count: '${openTasks.length}',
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
                count: '${completedTasks.length}',
              ),
              const SizedBox(height: 10),
              ...completedTasks.map(
                (task) => _RoomTaskTile(task: task, isComplete: true),
              ),
            ],
            if (widget.tasks.isEmpty)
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
                widget.onReviewFixes();
              },
              icon: const Icon(Icons.checklist_rounded),
              label: Text(
                widget.tasks.isEmpty
                    ? 'Add tasks in Fix List'
                    : 'Open Fix List',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HazardCheckTile extends StatelessWidget {
  const _HazardCheckTile({
    super.key,
    required this.hazardId,
    required this.label,
    required this.isChecked,
    required this.note,
    required this.riskLevel,
    required this.enabled,
    required this.isSavingRisk,
    required this.onEditNote,
    required this.onRiskChanged,
    required this.onChanged,
  });

  final String hazardId;
  final String label;
  final bool isChecked;
  final String? note;
  final HazardRiskLevel? riskLevel;
  final bool enabled;
  final bool isSavingRisk;
  final VoidCallback onEditNote;
  final ValueChanged<HazardRiskLevel?> onRiskChanged;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CheckboxListTile(
            value: isChecked,
            onChanged: enabled ? onChanged : null,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppTheme.orange,
            title: Text(
              label,
              style: const TextStyle(
                color: AppTheme.ink,
                fontWeight: FontWeight.w500,
              ),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Risk level: ${riskLevel?.label ?? 'Not rated'}',
                  style: const TextStyle(
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: HazardRiskLevel.values.map((level) {
                    final color = _riskColor(level);
                    return ChoiceChip(
                      key: ValueKey('risk-$hazardId-${level.name}'),
                      label: Text(level.label),
                      selected: riskLevel == level,
                      onSelected: isSavingRisk
                          ? null
                          : (selected) => onRiskChanged(
                                selected ? level : null,
                              ),
                      selectedColor: color.withValues(alpha: 0.16),
                      side: BorderSide(
                        color: riskLevel == level ? color : AppTheme.line,
                      ),
                      showCheckmark: false,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                'Note: $note',
                style: const TextStyle(
                  color: AppTheme.muted,
                  height: 1.4,
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: enabled ? onEditNote : null,
              icon: Icon(
                note == null
                    ? Icons.note_add_outlined
                    : Icons.edit_note_rounded,
              ),
              label: Text(note == null ? 'Add note' : 'Edit note'),
            ),
          ),
        ],
      ),
    );
  }

  Color _riskColor(HazardRiskLevel level) => switch (level) {
        HazardRiskLevel.low => Colors.green.shade700,
        HazardRiskLevel.medium => Colors.orange.shade800,
        HazardRiskLevel.high => Colors.red.shade700,
      };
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
  final String count;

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
