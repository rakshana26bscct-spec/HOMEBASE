import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SpacesScreen extends StatelessWidget {
  const SpacesScreen({super.key});

  static const _spaces = [
    _Space('Kitchen', 'A little heart of the home', Icons.kitchen_rounded,
        Color(0xFFF3EBDD)),
    _Space('Living room', 'Room to unwind', Icons.weekend_rounded,
        Color(0xFFE5EEE6)),
    _Space('Bedroom', 'Your place to recharge', Icons.bed_rounded,
        Color(0xFFEAE6F0)),
    _Space('Bathroom', 'A fresh start', Icons.shower_rounded,
        Color(0xFFE4EDF0)),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        children: [
          Text(
            'Your spaces',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Every room, all in one place.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 20),
          ..._spaces.map(
            (space) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: space.tint,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(space.icon, color: AppTheme.green, size: 26),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          space.name,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppTheme.ink,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          space.description,
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFE5EEE6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.spa_outlined, color: AppTheme.green),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your spaces are ready for a little love.',
                    style: TextStyle(
                      color: AppTheme.green,
                      fontWeight: FontWeight.w600,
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
}

class _Space {
  const _Space(this.name, this.description, this.icon, this.tint);

  final String name;
  final String description;
  final IconData icon;
  final Color tint;
}
