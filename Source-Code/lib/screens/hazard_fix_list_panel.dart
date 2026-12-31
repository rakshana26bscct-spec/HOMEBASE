import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fall_hazard_check.dart';
import '../models/home_room.dart';
import '../services/hazard_audit_storage_keys.dart';
import '../theme/app_theme.dart';

class HazardFixListPanel extends StatefulWidget {
  const HazardFixListPanel({
    super.key,
    required this.rooms,
    required this.refreshToken,
  });

  final List<String> rooms;
  final int refreshToken;

  @override
  State<HazardFixListPanel> createState() => _HazardFixListPanelState();
}

class _HazardFixListPanelState extends State<HazardFixListPanel> {
  List<_HazardFixItem> _hazards = [];
  final Set<String> _resolvingRooms = {};
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadHazards();
  }

  @override
  void didUpdateWidget(covariant HazardFixListPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.rooms, widget.rooms) ||
        oldWidget.refreshToken != widget.refreshToken) {
      _loadHazards(refresh: true);
    }
  }

  Future<void> _loadHazards({bool refresh = false}) async {
    if (refresh && mounted) setState(() => _isLoading = true);

    try {
      final preferences = await SharedPreferences.getInstance();
      final hazards = <_HazardFixItem>[];
      final rooms = [
        ...HomeRoom.defaultNames,
        ...HomeRoom.normalizeCustomNames(widget.rooms),
      ];

      for (final room in rooms) {
        final checkedIds = preferences.getStringList(
              HazardAuditStorageKeys.checklist(room),
            ) ??
            const [];
        for (final check in FallHazardChecks.forRoom(room)) {
          if (checkedIds.contains(check.id)) continue;

          final storedRisk = preferences.getString(
            HazardAuditStorageKeys.risk(room, check.id),
          );
          final risk = _riskLevelFromStorage(storedRisk);
          final note = preferences.getString(
            HazardAuditStorageKeys.note(room, check.id),
          );
          final photoCount = preferences
                  .getStringList(HazardAuditStorageKeys.photos(room, check.id))
                  ?.length ??
              0;
          hazards.add(
            _HazardFixItem(
              room: room,
              check: check,
              risk: risk,
              note: note,
              photoCount: photoCount,
            ),
          );
        }
      }

      if (mounted) {
        setState(() {
          _hazards = hazards;
          _loadError = null;
          _isLoading = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _hazards = [];
          _loadError = 'Could not load saved hazards: $error';
          _isLoading = false;
        });
      }
    }
  }

  HazardRiskLevel? _riskLevelFromStorage(String? storedRisk) {
    for (final level in HazardRiskLevel.values) {
      if (level.name == storedRisk) return level;
    }
    return null;
  }

  String _itemKey(_HazardFixItem item) =>
      'fix-hazard-${Uri.encodeComponent(item.room)}-${item.check.id}';

  Future<void> _markRepairComplete(_HazardFixItem item) async {
    if (_resolvingRooms.contains(item.room)) return;
    setState(() => _resolvingRooms.add(item.room));

    try {
      final preferences = await SharedPreferences.getInstance();
      final key = HazardAuditStorageKeys.checklist(item.room);
      final checkedIds = preferences.getStringList(key) ?? [];
      final updatedIds = {...checkedIds, item.check.id}.toList()..sort();
      final saved = await preferences.setStringList(key, updatedIds);
      if (!saved) throw StateError('The device did not save this update.');
      if (mounted) {
        setState(() {
          _hazards.removeWhere(
            (hazard) =>
                hazard.room == item.room && hazard.check.id == item.check.id,
          );
        });
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update this hazard: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _resolvingRooms.remove(item.room));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hazards to fix',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Unchecked items from each room audit appear here. Mark a repair complete after fixing a hazard or confirming it is clear.',
                style: TextStyle(color: AppTheme.muted, height: 1.4),
              ),
            ],
          ),
        ),
        Expanded(child: _buildHazardList()),
      ],
    );
  }

  Widget _buildHazardList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _loadHazards(refresh: true),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (_hazards.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 48,
                color: AppTheme.orange,
              ),
              SizedBox(height: 12),
              Text(
                'No unresolved hazards',
                style: TextStyle(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Room checklist items you leave unchecked will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
      itemCount: _hazards.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _hazards[index];
        return _HazardFixTile(
          key: ValueKey(_itemKey(item)),
          item: item,
          isResolving: _resolvingRooms.contains(item.room),
          onMarkRepairComplete: () => _markRepairComplete(item),
        );
      },
    );
  }
}

class _HazardFixItem {
  const _HazardFixItem({
    required this.room,
    required this.check,
    required this.risk,
    required this.note,
    required this.photoCount,
  });

  final String room;
  final FallHazardCheck check;
  final HazardRiskLevel? risk;
  final String? note;
  final int photoCount;
}

class _HazardFixTile extends StatelessWidget {
  const _HazardFixTile({
    super.key,
    required this.item,
    required this.isResolving,
    required this.onMarkRepairComplete,
  });

  final _HazardFixItem item;
  final bool isResolving;
  final VoidCallback onMarkRepairComplete;

  @override
  Widget build(BuildContext context) {
    final note = item.note?.trim();
    final riskColor = switch (item.risk) {
      HazardRiskLevel.low => Colors.green.shade700,
      HazardRiskLevel.medium => Colors.orange.shade800,
      HazardRiskLevel.high => Colors.red.shade700,
      null => AppTheme.muted,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.check.label,
            style: const TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _HazardBadge(label: item.room),
              _HazardBadge(
                label: item.risk == null
                    ? 'Risk not rated'
                    : '${item.risk!.label} risk',
                color: riskColor,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Suggested fix',
            style: TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.check.solution,
            style: const TextStyle(color: AppTheme.muted, height: 1.4),
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Note: $note',
              style: const TextStyle(color: AppTheme.ink, height: 1.4),
            ),
          ],
          if (item.photoCount > 0) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.photo_library_outlined,
                  size: 18,
                  color: AppTheme.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.photoCount} ${item.photoCount == 1 ? 'photo' : 'photos'} attached',
                  style: const TextStyle(color: AppTheme.muted),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: isResolving ? null : onMarkRepairComplete,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(isResolving ? 'Saving...' : 'Mark repair complete'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HazardBadge extends StatelessWidget {
  const _HazardBadge({required this.label, this.color = AppTheme.orange});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
