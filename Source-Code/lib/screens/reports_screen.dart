import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fall_hazard_check.dart';
import '../models/home_room.dart';
import '../models/home_task.dart';
import '../services/hazard_audit_storage_keys.dart';
import '../theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.tasks,
    required this.rooms,
    required this.refreshToken,
  });

  final List<HomeTask> tasks;
  final List<String> rooms;
  final int refreshToken;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<_RoomAuditResult> _auditResults = [];
  bool _isLoadingAudit = true;
  String? _auditError;

  @override
  void initState() {
    super.initState();
    _loadAuditResults();
  }

  @override
  void didUpdateWidget(covariant ReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken ||
        !listEquals(oldWidget.rooms, widget.rooms)) {
      _loadAuditResults(refresh: true);
    }
  }

  Future<void> _loadAuditResults({bool refresh = false}) async {
    if (refresh && mounted) setState(() => _isLoadingAudit = true);

    try {
      final preferences = await SharedPreferences.getInstance();
      final results = <_RoomAuditResult>[];
      final rooms = [
        ...HomeRoom.defaultNames,
        ...HomeRoom.normalizeCustomNames(widget.rooms),
      ];
      for (final room in rooms) {
        final checks = FallHazardChecks.forRoom(room);
        final checkedIds =
            (preferences.getStringList(
                      HazardAuditStorageKeys.checklist(room),
                    ) ??
                    const <String>[])
                .toSet();
        final riskCounts = {
          for (final level in HazardRiskLevel.values) level: 0,
        };
        for (final check in checks) {
          if (checkedIds.contains(check.id)) continue;
          final storedRisk = preferences.getString(
            HazardAuditStorageKeys.risk(room, check.id),
          );
          for (final level in HazardRiskLevel.values) {
            if (level.name == storedRisk) {
              riskCounts[level] = riskCounts[level]! + 1;
            }
          }
        }
        final reviewedCount = checks
            .where((check) => checkedIds.contains(check.id))
            .length;
        results.add(
          _RoomAuditResult(
            room: room,
            totalCount: checks.length,
            reviewedCount: reviewedCount,
            riskCounts: riskCounts,
          ),
        );
      }

      if (mounted) {
        setState(() {
          _auditResults = results;
          _auditError = null;
          _isLoadingAudit = false;
        });
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _auditError = 'Could not load saved audit results: $error';
          _isLoadingAudit = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = widget.tasks.length;
    final completedCount = widget.tasks.where((task) => task.isComplete).length;
    final openCount = totalCount - completedCount;
    final completionRate = totalCount == 0
        ? 0
        : (completedCount / totalCount * 100).round();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        children: [
          Text(
            'Reports',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppTheme.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            'A snapshot of task progress and room safety checks.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 20),
          _CompletionReport(
            completionRate: completionRate,
            completedCount: completedCount,
            totalCount: totalCount,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ReportMetric(
                  label: 'Total tasks',
                  value: '$totalCount',
                  icon: Icons.checklist_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetric(
                  label: 'Completed',
                  value: '$completedCount',
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ReportMetric(
                  label: 'Open',
                  value: '$openCount',
                  icon: Icons.pending_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Home safety audit',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppTheme.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          _AuditReport(
            results: _auditResults,
            isLoading: _isLoadingAudit,
            error: _auditError,
            onRetry: () => _loadAuditResults(refresh: true),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.line),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: AppTheme.orange),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Reports use task and room-audit details saved on this device.',
                    style: TextStyle(color: AppTheme.muted, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomAuditResult {
  const _RoomAuditResult({
    required this.room,
    required this.totalCount,
    required this.reviewedCount,
    required this.riskCounts,
  });

  final String room;
  final int totalCount;
  final int reviewedCount;
  final Map<HazardRiskLevel, int> riskCounts;

  int get followUpCount => totalCount - reviewedCount;
  bool get isComplete => totalCount > 0 && reviewedCount == totalCount;
}

class _AuditReport extends StatelessWidget {
  const _AuditReport({
    required this.results,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final List<_RoomAuditResult> results;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.line),
        ),
        child: Column(
          children: [
            Text(error!, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    final totalCount = results.fold<int>(
      0,
      (total, result) => total + result.totalCount,
    );
    final reviewedCount = results.fold<int>(
      0,
      (total, result) => total + result.reviewedCount,
    );
    final followUpCount = totalCount - reviewedCount;
    final completedAuditCount = results
        .where((result) => result.isComplete)
        .length;
    final pendingAuditCount = results.length - completedAuditCount;
    final progress = totalCount == 0 ? 0.0 : reviewedCount / totalCount;
    final riskCounts = {
      for (final level in HazardRiskLevel.values)
        level: results.fold<int>(
          0,
          (total, result) => total + result.riskCounts[level]!,
        ),
    };
    final ratedFollowUps = riskCounts.values.fold<int>(
      0,
      (total, count) => total + count,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _ReportMetric(
                key: const ValueKey('completed-audit-count'),
                label: 'Completed audits',
                value: '$completedAuditCount',
                icon: Icons.task_alt_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ReportMetric(
                key: const ValueKey('pending-audit-count'),
                label: 'Pending audits',
                value: '$pendingAuditCount',
                icon: Icons.pending_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CHECKLIST PROGRESS',
                style: TextStyle(
                  color: AppTheme.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$reviewedCount of $totalCount items checked',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$followUpCount '
                '${followUpCount == 1 ? 'item needs' : 'items need'} follow-up '
                'across ${results.length} rooms.',
                style: const TextStyle(color: AppTheme.muted),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  semanticsLabel:
                      'Home safety checklist progress: $reviewedCount of $totalCount items checked',
                  semanticsValue: '${(progress * 100).round()}',
                  minHeight: 8,
                  color: AppTheme.orange,
                  backgroundColor: AppTheme.line,
                ),
              ),
            ],
          ),
        ),
        if (ratedFollowUps > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RATED FOLLOW-UP ITEMS',
                  style: TextStyle(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: HazardRiskLevel.values.map((level) {
                    return _RiskCountBadge(
                      level: level,
                      count: riskCounts[level]!,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        ...results.map(
          (result) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _RoomAuditCard(result: result),
          ),
        ),
      ],
    );
  }
}

class _RoomAuditCard extends StatelessWidget {
  const _RoomAuditCard({required this.result});

  final _RoomAuditResult result;

  @override
  Widget build(BuildContext context) {
    final progress = result.totalCount == 0
        ? 0.0
        : result.reviewedCount / result.totalCount;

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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.room,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${result.reviewedCount}/${result.totalCount} checked',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _AuditStatusBadge(
                key: ValueKey('audit-status-${result.room}'),
                isComplete: result.isComplete,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              semanticsLabel:
                  '${result.room} audit progress: ${result.reviewedCount} of ${result.totalCount} items checked',
              semanticsValue: '${(progress * 100).round()}',
              minHeight: 6,
              color: AppTheme.orange,
              backgroundColor: AppTheme.line,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${result.followUpCount} '
            '${result.followUpCount == 1 ? 'item' : 'items'} need follow-up',
            style: const TextStyle(color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}

class _AuditStatusBadge extends StatelessWidget {
  const _AuditStatusBadge({super.key, required this.isComplete});

  final bool isComplete;

  @override
  Widget build(BuildContext context) {
    final color = isComplete ? Colors.green.shade700 : Colors.orange.shade800;
    final label = isComplete ? 'Completed' : 'Pending';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

class _RiskCountBadge extends StatelessWidget {
  const _RiskCountBadge({required this.level, required this.count});

  final HazardRiskLevel level;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = switch (level) {
      HazardRiskLevel.low => Colors.green.shade700,
      HazardRiskLevel.medium => Colors.orange.shade800,
      HazardRiskLevel.high => Colors.red.shade700,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${level.label}: $count',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _CompletionReport extends StatelessWidget {
  const _CompletionReport({
    required this.completionRate,
    required this.completedCount,
    required this.totalCount,
  });

  final int completionRate;
  final int completedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.orange,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TASK COMPLETION',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$completionRate%',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '$completedCount of $totalCount complete',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              semanticsLabel:
                  'Task completion: $completedCount of $totalCount tasks complete',
              semanticsValue: '${(progress * 100).round()}',
              minHeight: 8,
              color: Colors.white,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.orange),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppTheme.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}
