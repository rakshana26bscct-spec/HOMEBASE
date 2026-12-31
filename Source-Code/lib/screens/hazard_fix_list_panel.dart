import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fall_hazard_check.dart';
import '../models/home_room.dart';
import '../services/hazard_audit_storage_keys.dart';
import '../services/safety_reminder_service.dart';
import '../theme/app_theme.dart';

enum _HazardRiskFilter { all, unrated, low, medium, high }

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
  bool _reminderEnabled = false;
  int _reminderHour = 9;
  int _reminderMinute = 0;
  String? _reminderError;
  final TextEditingController _searchController = TextEditingController();
  String _selectedRoom = '';
  _HazardRiskFilter _selectedRisk = _HazardRiskFilter.all;

  @override
  void initState() {
    super.initState();
    _loadHazards();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      String? recheckLoadError;
      final rooms = [
        ...HomeRoom.defaultNames,
        ...HomeRoom.normalizeCustomNames(widget.rooms),
      ];

      for (final room in rooms) {
        final checkedIds =
            preferences.getStringList(HazardAuditStorageKeys.checklist(room)) ??
            const [];
        for (final check in FallHazardChecks.forRoom(room)) {
          if (checkedIds.contains(check.id)) {
            try {
              await _clearStoredRecheck(preferences, room, check.id);
            } on Object catch (error) {
              recheckLoadError = 'Could not clear a completed re-check: $error';
            }
            continue;
          }

          final storedRisk = preferences.getString(
            HazardAuditStorageKeys.risk(room, check.id),
          );
          var recheckAt = DateTime.tryParse(
            preferences.getString(
                  HazardAuditStorageKeys.recheckReminder(room, check.id),
                ) ??
                '',
          )?.toLocal();
          if (recheckAt != null && !recheckAt.isAfter(DateTime.now())) {
            await preferences.remove(
              HazardAuditStorageKeys.recheckReminder(room, check.id),
            );
            recheckAt = null;
          }
          final risk = _riskLevelFromStorage(storedRisk);
          final note = preferences.getString(
            HazardAuditStorageKeys.note(room, check.id),
          );
          final photoCount =
              preferences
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
              recheckAt: recheckAt,
            ),
          );
        }
      }

      final reminderEnabled =
          preferences.getBool(SafetyReminderService.enabledPreferenceKey) ??
          false;
      final reminderHour =
          preferences.getInt(SafetyReminderService.hourPreferenceKey) ?? 9;
      final reminderMinute =
          preferences.getInt(SafetyReminderService.minutePreferenceKey) ?? 0;

      if (mounted) {
        setState(() {
          _hazards = hazards;
          _reminderEnabled = reminderEnabled;
          _reminderHour = reminderHour;
          _reminderMinute = reminderMinute;
          _loadError = null;
          _isLoading = false;
        });
      }
      if (reminderEnabled && SafetyReminderService.instance.isSupported) {
        await _syncReminder(hazards.length);
      }
      if (SafetyReminderService.instance.isSupported) {
        for (final hazard in hazards) {
          final recheckAt = hazard.recheckAt;
          if (recheckAt == null) continue;
          try {
            await _scheduleStoredRecheck(hazard, recheckAt);
          } on Object catch (error) {
            recheckLoadError = 'Could not restore a re-check reminder: $error';
          }
        }
      }
      if (recheckLoadError != null && mounted) {
        setState(() => _reminderError = recheckLoadError);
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

  List<_HazardFixItem> get _filteredHazards {
    final query = _searchController.text.trim().toLowerCase();
    return _hazards.where((item) {
      if (_selectedRoom.isNotEmpty && item.room != _selectedRoom) return false;
      final matchesRisk = switch (_selectedRisk) {
        _HazardRiskFilter.all => true,
        _HazardRiskFilter.unrated => item.risk == null,
        _HazardRiskFilter.low => item.risk == HazardRiskLevel.low,
        _HazardRiskFilter.medium => item.risk == HazardRiskLevel.medium,
        _HazardRiskFilter.high => item.risk == HazardRiskLevel.high,
      };
      if (!matchesRisk) return false;
      if (query.isEmpty) return true;

      final searchableText = [
        item.room,
        item.check.label,
        item.check.solution,
        item.note ?? '',
        item.risk?.label ?? '',
      ].join(' ').toLowerCase();
      return searchableText.contains(query);
    }).toList();
  }

  void _clearHazardFilters() {
    _searchController.clear();
    setState(() {
      _selectedRoom = '';
      _selectedRisk = _HazardRiskFilter.all;
    });
  }

  Future<void> _clearStoredRecheck(
    SharedPreferences preferences,
    String room,
    String hazardId,
  ) async {
    final key = HazardAuditStorageKeys.recheckReminder(room, hazardId);
    if (!preferences.containsKey(key)) return;
    if (SafetyReminderService.instance.isSupported) {
      await SafetyReminderService.instance.cancelRecheck(
        room: room,
        hazardId: hazardId,
      );
    }
    final removed = await preferences.remove(key);
    if (!removed) throw StateError('The device did not clear this reminder.');
  }

  Future<void> _scheduleStoredRecheck(
    _HazardFixItem item,
    DateTime scheduledAt,
  ) {
    return SafetyReminderService.instance.scheduleRecheck(
      room: item.room,
      hazardId: item.check.id,
      hazardLabel: item.check.label,
      scheduledAt: scheduledAt,
    );
  }

  Future<void> _scheduleRecheck(_HazardFixItem item) async {
    final now = DateTime.now();
    final previousTime = item.recheckAt;
    final initialDate = previousTime != null && previousTime.isAfter(now)
        ? previousTime
        : now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(
        initialDate.year,
        initialDate.month,
        initialDate.day,
      ),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;

    final initialTime = previousTime != null && previousTime.isAfter(now)
        ? TimeOfDay.fromDateTime(previousTime)
        : TimeOfDay.fromDateTime(now.add(const Duration(hours: 1)));
    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (time == null || !mounted) return;

    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduledAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a re-check time in the future.')),
      );
      return;
    }

    final service = SafetyReminderService.instance;
    try {
      if (!await service.requestPermission()) {
        throw StateError('Notification permission was not granted.');
      }
      final preferences = await SharedPreferences.getInstance();
      final key = HazardAuditStorageKeys.recheckReminder(
        item.room,
        item.check.id,
      );
      final previousStoredTime = preferences.getString(key);
      final saved = await preferences.setString(
        key,
        scheduledAt.toIso8601String(),
      );
      if (!saved) throw StateError('The device did not save this reminder.');

      try {
        await _scheduleStoredRecheck(item, scheduledAt);
      } on Object {
        if (previousStoredTime == null) {
          await preferences.remove(key);
          await service.cancelRecheck(room: item.room, hazardId: item.check.id);
        } else {
          await preferences.setString(key, previousStoredTime);
          final oldTime = DateTime.tryParse(previousStoredTime)?.toLocal();
          if (oldTime != null && oldTime.isAfter(DateTime.now())) {
            await _scheduleStoredRecheck(item, oldTime);
          }
        }
        rethrow;
      }

      if (mounted) {
        setState(() {
          _replaceHazard(
            item,
            _HazardFixItem(
              room: item.room,
              check: item.check,
              risk: item.risk,
              note: item.note,
              photoCount: item.photoCount,
              recheckAt: scheduledAt,
            ),
          );
          _reminderError = null;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not schedule re-check: $error')),
        );
      }
    }
  }

  Future<void> _cancelRecheck(_HazardFixItem item) async {
    try {
      await SafetyReminderService.instance.cancelRecheck(
        room: item.room,
        hazardId: item.check.id,
      );
      final preferences = await SharedPreferences.getInstance();
      final removed = await preferences.remove(
        HazardAuditStorageKeys.recheckReminder(item.room, item.check.id),
      );
      if (!removed) {
        throw StateError('The device did not clear this reminder.');
      }
      if (mounted) {
        setState(() {
          _replaceHazard(
            item,
            _HazardFixItem(
              room: item.room,
              check: item.check,
              risk: item.risk,
              note: item.note,
              photoCount: item.photoCount,
            ),
          );
          _reminderError = null;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not cancel re-check: $error')),
        );
      }
    }
  }

  void _replaceHazard(_HazardFixItem previous, _HazardFixItem updated) {
    final index = _hazards.indexWhere(
      (hazard) =>
          hazard.room == previous.room && hazard.check.id == previous.check.id,
    );
    if (index >= 0) _hazards[index] = updated;
  }

  Future<void> _syncReminder(int pendingHazardCount) async {
    try {
      await SafetyReminderService.instance.scheduleDaily(
        hour: _reminderHour,
        minute: _reminderMinute,
        pendingHazardCount: pendingHazardCount,
      );
      if (mounted) setState(() => _reminderError = null);
    } on Object catch (error) {
      if (mounted) {
        setState(() => _reminderError = 'Could not schedule reminder: $error');
      }
    }
  }

  Future<void> _setReminderEnabled(bool enabled) async {
    final service = SafetyReminderService.instance;
    try {
      if (enabled && !await service.requestPermission()) {
        throw StateError('Notification permission was not granted.');
      }

      final preferences = await SharedPreferences.getInstance();
      final previousValue = _reminderEnabled;
      final saved = await preferences.setBool(
        SafetyReminderService.enabledPreferenceKey,
        enabled,
      );
      if (!saved) throw StateError('The device did not save this setting.');

      try {
        if (enabled) {
          await service.scheduleDaily(
            hour: _reminderHour,
            minute: _reminderMinute,
            pendingHazardCount: _hazards.length,
          );
        } else {
          await service.cancel();
        }
      } on Object {
        await preferences.setBool(
          SafetyReminderService.enabledPreferenceKey,
          previousValue,
        );
        rethrow;
      }

      if (mounted) {
        setState(() {
          _reminderEnabled = enabled;
          _reminderError = null;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update reminder: $error')),
        );
      }
    }
  }

  Future<void> _selectReminderTime() async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderHour, minute: _reminderMinute),
    );
    if (selectedTime == null || !mounted) return;

    final preferences = await SharedPreferences.getInstance();
    final previousHour = _reminderHour;
    final previousMinute = _reminderMinute;
    try {
      final hourSaved = await preferences.setInt(
        SafetyReminderService.hourPreferenceKey,
        selectedTime.hour,
      );
      final minuteSaved = await preferences.setInt(
        SafetyReminderService.minutePreferenceKey,
        selectedTime.minute,
      );
      if (!hourSaved || !minuteSaved) {
        throw StateError('The device did not save this setting.');
      }

      if (_reminderEnabled) {
        await SafetyReminderService.instance.scheduleDaily(
          hour: selectedTime.hour,
          minute: selectedTime.minute,
          pendingHazardCount: _hazards.length,
        );
      }
      if (mounted) {
        setState(() {
          _reminderHour = selectedTime.hour;
          _reminderMinute = selectedTime.minute;
          _reminderError = null;
        });
      }
    } on Object catch (error) {
      await preferences.setInt(
        SafetyReminderService.hourPreferenceKey,
        previousHour,
      );
      await preferences.setInt(
        SafetyReminderService.minutePreferenceKey,
        previousMinute,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update reminder time: $error')),
        );
      }
    }
  }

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
      try {
        await _clearStoredRecheck(preferences, item.room, item.check.id);
      } on Object catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not cancel re-check reminder: $error'),
            ),
          );
        }
      }
      if (_reminderEnabled) await _syncReminder(_hazards.length);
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
    return CustomScrollView(
      key: const ValueKey('hazard-fix-list-scroll-view'),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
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
                  'Unresolved room checks appear here. Mark a repair complete after fixing the hazard.',
                  style: TextStyle(color: AppTheme.muted, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: _buildReminderCard()),
        SliverToBoxAdapter(child: _buildHazardFilters()),
        ..._buildHazardSlivers(),
      ],
    );
  }

  Widget _buildHazardFilters() {
    final rooms = [
      ...HomeRoom.defaultNames,
      ...HomeRoom.normalizeCustomNames(widget.rooms),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 4),
      child: Column(
        children: [
          TextField(
            key: const ValueKey('hazard-search'),
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Search hazards',
              hintText: 'Search hazards, rooms, fixes, or notes',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      key: const ValueKey('hazard-search-clear'),
                      onPressed: () => setState(_searchController.clear),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Clear search',
                    ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Room',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const ValueKey('hazard-room-filter'),
                      value: _selectedRoom,
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('All rooms'),
                        ),
                        ...rooms.map(
                          (room) => DropdownMenuItem(
                            value: room,
                            child: Text(room, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (room) {
                        if (room != null) {
                          setState(() => _selectedRoom = room);
                        }
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Risk',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<_HazardRiskFilter>(
                      key: const ValueKey('hazard-risk-filter'),
                      value: _selectedRisk,
                      isExpanded: true,
                      items: _HazardRiskFilter.values
                          .map(
                            (filter) => DropdownMenuItem(
                              value: filter,
                              child: Text(_riskFilterLabel(filter)),
                            ),
                          )
                          .toList(),
                      onChanged: (filter) {
                        if (filter != null) {
                          setState(() => _selectedRisk = filter);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_searchController.text.isNotEmpty ||
              _selectedRoom.isNotEmpty ||
              _selectedRisk != _HazardRiskFilter.all)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const ValueKey('hazard-clear-filters'),
                onPressed: _clearHazardFilters,
                child: const Text('Clear filters'),
              ),
            ),
        ],
      ),
    );
  }

  String _riskFilterLabel(_HazardRiskFilter filter) => switch (filter) {
    _HazardRiskFilter.all => 'All risks',
    _HazardRiskFilter.unrated => 'Unrated',
    _HazardRiskFilter.low => 'Low',
    _HazardRiskFilter.medium => 'Medium',
    _HazardRiskFilter.high => 'High',
  };

  Widget _buildReminderCard() {
    final service = SafetyReminderService.instance;
    if (!service.isSupported) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Daily safety reminders are available on Android.',
            style: TextStyle(color: AppTheme.muted),
          ),
        ),
      );
    }

    final reminderTime = TimeOfDay(
      hour: _reminderHour,
      minute: _reminderMinute,
    ).format(context);
    final description = _hazards.isEmpty
        ? 'No open hazards. Reminders resume if a safety item needs attention.'
        : _reminderEnabled
        ? 'A daily summary of ${_hazards.length} pending ${_hazards.length == 1 ? 'improvement' : 'improvements'}.'
        : 'Get a daily reminder about pending safety improvements.';

    return Card(
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 8),
      child: Column(
        children: [
          SwitchListTile(
            key: const ValueKey('safety-reminder-toggle'),
            dense: true,
            value: _reminderEnabled,
            onChanged: _setReminderEnabled,
            title: const Text('Daily safety reminder'),
            subtitle: Text(description),
            activeThumbColor: AppTheme.orange,
          ),
          ListTile(
            key: const ValueKey('safety-reminder-time'),
            dense: true,
            title: const Text('Reminder time'),
            trailing: TextButton(
              onPressed: _selectReminderTime,
              child: Text(reminderTime),
            ),
          ),
          if (_reminderError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                _reminderError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildHazardSlivers() {
    if (_isLoading) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_loadError != null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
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
          ),
        ),
      ];
    }
    if (_hazards.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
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
          ),
        ),
      ];
    }

    final filteredHazards = _filteredHazards;
    if (filteredHazards.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.search_off_rounded,
                    size: 44,
                    color: AppTheme.orange,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No hazards match these filters',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _clearHazardFilters,
                    child: const Text('Clear filters'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Showing ${filteredHazards.length} of ${_hazards.length} unresolved hazards',
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final item = filteredHazards[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HazardFixTile(
                key: ValueKey(_itemKey(item)),
                item: item,
                isResolving: _resolvingRooms.contains(item.room),
                onMarkRepairComplete: () => _markRepairComplete(item),
                isRecheckSupported: SafetyReminderService.instance.isSupported,
                onScheduleRecheck: () => _scheduleRecheck(item),
                onCancelRecheck: () => _cancelRecheck(item),
              ),
            );
          }, childCount: filteredHazards.length),
        ),
      ),
    ];
  }
}

class _HazardFixItem {
  const _HazardFixItem({
    required this.room,
    required this.check,
    required this.risk,
    required this.note,
    required this.photoCount,
    this.recheckAt,
  });

  final String room;
  final FallHazardCheck check;
  final HazardRiskLevel? risk;
  final String? note;
  final int photoCount;
  final DateTime? recheckAt;
}

class _HazardFixTile extends StatelessWidget {
  const _HazardFixTile({
    super.key,
    required this.item,
    required this.isResolving,
    required this.onMarkRepairComplete,
    required this.isRecheckSupported,
    required this.onScheduleRecheck,
    required this.onCancelRecheck,
  });

  final _HazardFixItem item;
  final bool isResolving;
  final VoidCallback onMarkRepairComplete;
  final bool isRecheckSupported;
  final VoidCallback onScheduleRecheck;
  final VoidCallback onCancelRecheck;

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
            style: TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w700),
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
          if (item.recheckAt != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  size: 18,
                  color: AppTheme.orange,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Re-check: '
                    '${MaterialLocalizations.of(context).formatMediumDate(item.recheckAt!)} '
                    'at ${TimeOfDay.fromDateTime(item.recheckAt!).format(context)}',
                    style: const TextStyle(color: AppTheme.ink),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              if (isRecheckSupported)
                TextButton.icon(
                  onPressed: isResolving ? null : onScheduleRecheck,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(
                    item.recheckAt == null ? 'Schedule re-check' : 'Change',
                  ),
                ),
              if (item.recheckAt != null)
                TextButton(
                  onPressed: isResolving ? null : onCancelRecheck,
                  child: const Text('Cancel reminder'),
                ),
              OutlinedButton.icon(
                onPressed: isResolving ? null : onMarkRepairComplete,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(isResolving ? 'Saving...' : 'Mark repair complete'),
              ),
            ],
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
