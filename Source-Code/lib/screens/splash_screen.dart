import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        children: [
          Positioned(
            top: 76,
            right: 34,
            child: const _SoftCircle(
              size: 96,
              color: Color(0xFFE7EDE3),
            ),
          ),
          Positioned(
            bottom: 112,
            left: 28,
            child: const _SoftCircle(
              size: 42,
              color: Color(0xFFEBE8DC),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                children: [
                  const Spacer(),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 750),
                    curve: Curves.easeOutCubic,
                    builder: (context, progress, child) => Opacity(
                      opacity: progress,
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - progress)),
                        child: child,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: AppTheme.green,
                            borderRadius: BorderRadius.circular(34),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.green.withValues(alpha: 0.18),
                                blurRadius: 28,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              const Icon(
                                Icons.home_rounded,
                                size: 54,
                                color: Colors.white,
                              ),
                              Positioned(
                                top: 22,
                                right: 21,
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 16,
                                  color: Color(0xFFE4EBD9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'HOMEBASE',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: AppTheme.ink,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 3.2,
                              ),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          'A little more at home.',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppTheme.muted,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                        const SizedBox(height: 30),
                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFC9D8C8),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.spa_outlined,
                        size: 15,
                        color: AppTheme.green.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'HOME, IN ONE PLACE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppTheme.muted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                      ),
                    ],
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

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.color});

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
