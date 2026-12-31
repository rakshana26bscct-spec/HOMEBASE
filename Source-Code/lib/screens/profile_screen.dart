import 'package:flutter/material.dart';

import '../models/home_room.dart';
import '../models/home_role.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.selectedRole});

  final HomeRole? selectedRole;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
        children: [
          Text(
            'Your home',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppTheme.ink, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          const Text(
            'A few details about your homebase.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppTheme.orange,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppTheme.orangeSoft,
                  child: Icon(Icons.home_rounded, color: AppTheme.orange),
                ),
                SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HOMEBASE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Home sweet home',
                      style: TextStyle(color: Color(0xFFFFD8BD)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _InfoTile(
            icon: Icons.meeting_room_outlined,
            title: 'Spaces',
            detail: '${HomeRoom.defaultNames.length} rooms in your home',
          ),
          _InfoTile(
            icon: Icons.person_outline_rounded,
            title: 'Home profile',
            detail: selectedRole?.label ?? 'Not selected',
          ),
          _InfoTile(
            icon: Icons.checklist_rounded,
            title: 'Home tasks',
            detail: 'Saved on this device',
          ),
          _InfoTile(
            icon: Icons.cloud_off_outlined,
            title: 'Works offline',
            detail: 'Your list stays with you',
          ),
          const SizedBox(height: 18),
          const Text(
            'HOMEBASE  •  A calmer way to care for home',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
      ),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(icon, color: AppTheme.orange),
          title: Text(
            title,
            style: const TextStyle(
              color: AppTheme.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(detail),
        ),
      ),
    );
  }
}
