import 'package:flutter/material.dart';

import '../models/home_role.dart';
import '../theme/app_theme.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({
    super.key,
    required this.selectedRole,
    required this.onRoleSelected,
    required this.onGetStarted,
  });

  final HomeRole? selectedRole;
  final ValueChanged<HomeRole> onRoleSelected;
  final ValueChanged<HomeRole> onGetStarted;

  @override
  Widget build(BuildContext context) {
    final role = selectedRole;
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppTheme.orangeSoft,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.home_rounded,
                    color: AppTheme.orange,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'HOMEBASE',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _WelcomeIllustration(),
            const SizedBox(height: 24),
            Text(
              'A little easier to care for home.',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              'HOMEBASE keeps everyday home tasks and the rooms they belong to '
              'together, so it is easier to know what needs a little attention.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.muted,
                    height: 1.45,
                  ),
            ),
            const SizedBox(height: 18),
            Text(
              'Who are you using HOMEBASE for?',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.ink,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HomeRole.values.map((option) {
                return ChoiceChip(
                  label: Text(option.label),
                  selected: selectedRole == option,
                  onSelected: (selected) {
                    if (selected) onRoleSelected(option);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
            Text(
              selectedRole?.description ??
                  'Choose an option to set up your home profile.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                    height: 1.35,
                  ),
            ),
            const SizedBox(height: 20),
            const _BenefitRow(
              icon: Icons.checklist_rounded,
              title: 'Keep tasks in one place',
              detail: 'Add a to-do and check it off when it is done.',
            ),
            const SizedBox(height: 10),
            const _BenefitRow(
              icon: Icons.weekend_outlined,
              title: 'Give every room some care',
              detail: 'Keep tasks connected to the space they belong to.',
            ),
            const SizedBox(height: 10),
            const _BenefitRow(
              icon: Icons.cloud_off_outlined,
              title: 'Yours, wherever you are',
              detail: 'Your list is saved on this device and works offline.',
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: role == null ? null : () => onGetStarted(role),
                child: const Text('Get started'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No account needed. Just a little more at home.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.muted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 174,
      decoration: BoxDecoration(
        color: AppTheme.orangeSoft,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 20,
            left: 30,
            child: _DecorativeDot(
              size: 12,
              color: AppTheme.orange.withValues(alpha: 0.25),
            ),
          ),
          Positioned(
            bottom: 24,
            right: 38,
            child: _DecorativeDot(
              size: 18,
              color: AppTheme.orange.withValues(alpha: 0.18),
            ),
          ),
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: AppTheme.orange,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.orange.withValues(alpha: 0.2),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(
              Icons.home_rounded,
              color: Colors.white,
              size: 48,
            ),
          ),
          Positioned(
            right: 24,
            bottom: 23,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.ink.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.orange,
                    size: 17,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Home, handled',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppTheme.orangeSoft,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 20, color: AppTheme.orange),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.muted,
                      height: 1.3,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DecorativeDot extends StatelessWidget {
  const _DecorativeDot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      );
}
