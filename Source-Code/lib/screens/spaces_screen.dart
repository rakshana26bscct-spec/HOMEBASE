import 'package:flutter/material.dart';

import '../models/home_room.dart';
import '../theme/app_theme.dart';

class SpacesScreen extends StatelessWidget {
  const SpacesScreen({super.key});

  static const _spaces = [
    _Space(
      HomeRoom.bedroom,
      'Your place to recharge',
      Icons.bed_rounded,
      Color(0xFFFFE9D9),
    ),
    _Space(
      HomeRoom.bathroom,
      'A fresh start',
      Icons.shower_rounded,
      Color(0xFFFFF7F1),
    ),
    _Space(
      HomeRoom.kitchen,
      'A little heart of the home',
      Icons.kitchen_rounded,
      Color(0xFFFFF0E5),
    ),
    _Space(
      HomeRoom.stairs,
      'Keep the steps safe and clear',
      Icons.home_outlined,
      Color(0xFFFFF5EB),
    ),
    _Space(
      HomeRoom.livingRooms,
      'Room to unwind',
      Icons.weekend_rounded,
      Color(0xFFFFE9D9),
    ),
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
                    child: Icon(space.icon, color: AppTheme.orange, size: 26),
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
              color: AppTheme.orangeSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.spa_outlined, color: AppTheme.orange),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Your spaces are ready for a little love.',
                    style: TextStyle(
                      color: AppTheme.orange,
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
