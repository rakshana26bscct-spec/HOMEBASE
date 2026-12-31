import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fall_hazard_check.dart';
import '../models/home_task.dart';
import '../services/hazard_audit_storage_keys.dart';
import '../services/hazard_photo_storage.dart';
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
  Map<String, List<String>> _hazardPhotos = {};
  Set<String> _savingRiskIds = {};
  Set<String> _uploadingPhotoIds = {};
  bool _isLoadingChecks = true;
  bool _isSavingChecks = false;
  final ImagePicker _imagePicker = ImagePicker();
  String? _roomDetails;

  String get _checklistPreferenceKey =>
      HazardAuditStorageKeys.checklist(widget.room);

  String get _roomDetailsPreferenceKey =>
      HazardAuditStorageKeys.roomDetails(widget.room);

  String _hazardNotePreferenceKey(String id) =>
      HazardAuditStorageKeys.note(widget.room, id);

  String _hazardRiskPreferenceKey(String id) =>
      HazardAuditStorageKeys.risk(widget.room, id);

  String _hazardPhotoPreferenceKey(String id) =>
      HazardAuditStorageKeys.photos(widget.room, id);

  @override
  void initState() {
    super.initState();
    _restoreRoomData();
  }

  Future<void> _restoreRoomData() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedChecks =
          preferences.getStringList(_checklistPreferenceKey) ?? [];
      final roomDetails = preferences.getString(_roomDetailsPreferenceKey);
      final notes = <String, String>{};
      final riskLevels = <String, HazardRiskLevel>{};
      final photos = <String, List<String>>{};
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
        final savedPhotos =
            preferences.getStringList(_hazardPhotoPreferenceKey(hazard.id)) ??
                [];
        if (savedPhotos.isNotEmpty) photos[hazard.id] = savedPhotos;
      }
      if (mounted) {
        setState(() {
          _checkedHazards = savedChecks.toSet();
          _hazardNotes = notes;
          _hazardRiskLevels = riskLevels;
          _hazardPhotos = photos;
          _roomDetails = roomDetails;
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

  Future<void> _editRoomDetails() async {
    final controller = TextEditingController(text: _roomDetails ?? '');
    final details = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Room details'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Details',
            hintText: 'Add access notes or anything to remember about this room.',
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
            child: const Text('Save details'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (details == null || !mounted) return;

    final trimmedDetails = details.trim();
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = trimmedDetails.isEmpty
          ? await preferences.remove(_roomDetailsPreferenceKey)
          : await preferences.setString(
              _roomDetailsPreferenceKey,
              trimmedDetails,
            );
      if (!saved) throw StateError('The device did not save these details.');
      if (mounted) {
        setState(() {
          _roomDetails = trimmedDetails.isEmpty ? null : trimmedDetails;
        });
      }
    } on Object catch (error) {
      _showStorageError('Could not save room details: $error');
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

  Future<void> _addHazardPhoto(FallHazardCheck hazard) async {
    if (!HazardPhotoStorage.isSupported) {
      _showStorageError(
        'Photo attachments are not available on this platform.',
      );
      return;
    }
    if (_uploadingPhotoIds.contains(hazard.id)) return;

    setState(() => _uploadingPhotoIds.add(hazard.id));
    String? savedPath;
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take a photo'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            ],
          ),
        ),
      );
      if (source == null || !mounted) return;

      final photo = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 75,
      );
      if (photo == null || !mounted) return;

      final photoPath = await HazardPhotoStorage.save(photo);
      savedPath = photoPath;
      final preferences = await SharedPreferences.getInstance();
      final photoKey = _hazardPhotoPreferenceKey(hazard.id);
      final currentPhotos = preferences.getStringList(photoKey) ?? [];
      final updatedPhotos = [...currentPhotos, photoPath];
      final saved = await preferences.setStringList(photoKey, updatedPhotos);
      if (!saved) throw StateError('The device did not save this photo.');
      if (mounted) {
        setState(() => _hazardPhotos[hazard.id] = updatedPhotos);
      }
    } on Object catch (error) {
      if (savedPath != null) {
        try {
          await HazardPhotoStorage.delete(savedPath);
        } on Object catch (cleanupError) {
          if (mounted) {
            _showStorageError(
              'Could not clean up the temporary photo: $cleanupError',
            );
          }
        }
      }
      _showStorageError('Could not attach this photo: $error');
    } finally {
      if (mounted) {
        setState(() => _uploadingPhotoIds.remove(hazard.id));
      }
    }
  }

  Future<void> _removeHazardPhoto(String hazardId, String photoPath) async {
    final currentPhotos = _hazardPhotos[hazardId] ?? [];
    final updatedPhotos = currentPhotos
        .where((existingPath) => existingPath != photoPath)
        .toList();
    if (updatedPhotos.length == currentPhotos.length) return;

    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setStringList(
        _hazardPhotoPreferenceKey(hazardId),
        updatedPhotos,
      );
      if (!saved) throw StateError('The device did not remove this photo.');
      if (mounted) {
        setState(() {
          if (updatedPhotos.isEmpty) {
            _hazardPhotos.remove(hazardId);
          } else {
            _hazardPhotos[hazardId] = updatedPhotos;
          }
        });
      }
    } on Object catch (error) {
      _showStorageError('Could not remove this photo: $error');
      return;
    }

    try {
      await HazardPhotoStorage.delete(photoPath);
    } on Object catch (error) {
      _showStorageError(
        'Photo removed from the audit, but its file remains: $error',
      );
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
            const SizedBox(height: 14),
            _RoomDetailsCard(
              details: _roomDetails,
              onEdit: _editRoomDetails,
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
            if (!HazardPhotoStorage.isSupported) ...[
              const SizedBox(height: 4),
              Text(
                'Photo attachments are available in the Android app.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.muted,
                    ),
              ),
            ],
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
                  solution: hazard.solution,
                  isChecked: _checkedHazards.contains(hazard.id),
                  note: _hazardNotes[hazard.id],
                  riskLevel: _hazardRiskLevels[hazard.id],
                  photoPaths: _hazardPhotos[hazard.id] ?? const [],
                  photosSupported: HazardPhotoStorage.isSupported,
                  isUploadingPhoto: _uploadingPhotoIds.contains(hazard.id),
                  enabled: !_isSavingChecks,
                  isSavingRisk: _savingRiskIds.contains(hazard.id),
                  onEditNote: () => _editHazardNote(hazard),
                  onAddPhoto: () => _addHazardPhoto(hazard),
                  onRemovePhoto: (path) =>
                      _removeHazardPhoto(hazard.id, path),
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

class _RoomDetailsCard extends StatelessWidget {
  const _RoomDetailsCard({
    required this.details,
    required this.onEdit,
  });

  final String? details;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final content = details?.trim() ?? '';
    final hasDetails = content.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Room details',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: Icon(
                  hasDetails
                      ? Icons.edit_outlined
                      : Icons.add_circle_outline_rounded,
                ),
                label: Text(hasDetails ? 'Edit details' : 'Add details'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              hasDetails
                  ? content
                  : 'Add access notes or anything to remember about this room.',
              style: TextStyle(
                color: hasDetails ? AppTheme.ink : AppTheme.muted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HazardCheckTile extends StatelessWidget {
  const _HazardCheckTile({
    super.key,
    required this.hazardId,
    required this.label,
    required this.solution,
    required this.isChecked,
    required this.note,
    required this.riskLevel,
    required this.photoPaths,
    required this.photosSupported,
    required this.isUploadingPhoto,
    required this.enabled,
    required this.isSavingRisk,
    required this.onEditNote,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onRiskChanged,
    required this.onChanged,
  });

  final String hazardId;
  final String label;
  final String solution;
  final bool isChecked;
  final String? note;
  final HazardRiskLevel? riskLevel;
  final List<String> photoPaths;
  final bool photosSupported;
  final bool isUploadingPhoto;
  final bool enabled;
  final bool isSavingRisk;
  final VoidCallback onEditNote;
  final VoidCallback onAddPhoto;
  final ValueChanged<String> onRemovePhoto;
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
          ExpansionTile(
            leading: const Icon(
              Icons.lightbulb_outline_rounded,
              color: AppTheme.orange,
            ),
            title: const Text('Practical solutions'),
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  solution,
                  style: const TextStyle(
                    color: AppTheme.ink,
                    height: 1.45,
                  ),
                ),
              ),
            ],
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
          if (photoPaths.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: photoPaths
                    .map(
                      (path) => _HazardPhotoThumbnail(
                        key: ValueKey(path),
                        photoPath: path,
                        onRemove: () => onRemovePhoto(path),
                      ),
                    )
                    .toList(),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(
              alignment: WrapAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: enabled ? onEditNote : null,
                  icon: Icon(
                    note == null
                        ? Icons.note_add_outlined
                        : Icons.edit_note_rounded,
                  ),
                  label: Text(note == null ? 'Add note' : 'Edit note'),
                ),
                if (photosSupported)
                  TextButton.icon(
                    onPressed:
                        enabled && !isUploadingPhoto ? onAddPhoto : null,
                    icon: isUploadingPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      isUploadingPhoto ? 'Adding photo...' : 'Add photo',
                    ),
                  ),
              ],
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

class _HazardPhotoThumbnail extends StatefulWidget {
      const _HazardPhotoThumbnail({
        super.key,
        required this.photoPath,
        required this.onRemove,
      });

      final String photoPath;
      final VoidCallback onRemove;

      @override
      State<_HazardPhotoThumbnail> createState() => _HazardPhotoThumbnailState();
}

class _HazardPhotoThumbnailState extends State<_HazardPhotoThumbnail> {
      late Future<Uint8List> _photoBytes;

      @override
      void initState() {
        super.initState();
        _photoBytes = HazardPhotoStorage.read(widget.photoPath);
      }

      @override
      void didUpdateWidget(covariant _HazardPhotoThumbnail oldWidget) {
        super.didUpdateWidget(oldWidget);
        if (oldWidget.photoPath != widget.photoPath) {
          _photoBytes = HazardPhotoStorage.read(widget.photoPath);
        }
      }

      @override
      Widget build(BuildContext context) {
        return FutureBuilder<Uint8List>(
          future: _photoBytes,
          builder: (context, snapshot) {
            final bytes = snapshot.data;
            return SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Semantics(
                      button: bytes != null,
                      label: bytes == null
                          ? 'Hazard photo preview'
                          : 'Open hazard photo',
                      child: GestureDetector(
                        onTap: bytes == null
                            ? null
                            : () => showDialog<void>(
                                  context: context,
                                  builder: (dialogContext) => Dialog(
                                    child: InteractiveViewer(
                                      child: Image.memory(bytes),
                                    ),
                                  ),
                                ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.line),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: snapshot.hasError
                              ? const Center(
                                  child: Text(
                                    'Photo unavailable',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppTheme.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                )
                              : bytes == null
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Image.memory(bytes, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton(
                      tooltip: 'Remove hazard photo',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.9),
                      ),
                      onPressed: widget.onRemove,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                ],
              ),
            );
          },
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
              semanticsLabel: '$room task completion',
              semanticsValue: '$completedCount of $taskCount tasks complete',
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
