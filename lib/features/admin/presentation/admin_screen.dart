import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../../auth/domain/auth_failure.dart';

final _adminCollectionCountProvider = FutureProvider.family<int, String>((
  ref,
  collectionName,
) async {
  final count = await ref
      .watch(firestoreProvider)
      .collection(collectionName)
      .count()
      .get();
  final value = count.count;
  if (value == null) {
    throw StateError('The $collectionName count was not returned.');
  }
  return value;
});

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref
        .watch(currentAppUserProvider)
        .maybeWhen(data: (user) => user, orElse: () => null);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          GradientHeaderPanel(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: ResponsiveContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandLogoBadge(size: 38, borderWidth: 1.5),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'T&S Learning',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      HeaderIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Refresh metrics',
                        onPressed: () {
                          ref.invalidate(
                            _adminCollectionCountProvider('users'),
                          );
                          ref.invalidate(
                            _adminCollectionCountProvider('courses'),
                          );
                          ref.invalidate(
                            _adminCollectionCountProvider('enrollments'),
                          );
                          ref.invalidate(
                            _adminCollectionCountProvider('exams'),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      HeaderIconButton(
                        icon: Icons.account_circle_outlined,
                        tooltip: 'Profile',
                        onPressed: () => context.push('/admin/profile'),
                      ),
                      const SizedBox(width: 8),
                      HeaderIconButton(
                        icon: Icons.logout_rounded,
                        tooltip: 'Sign out',
                        onPressed: () async {
                          try {
                            await ref.read(authRepositoryProvider).signOut();
                          } on AuthFailure catch (failure) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(failure.message)),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      UserAvatarBadge(
                        name: user?.name ?? 'Admin',
                        photoUrl: user?.photoUrl,
                        radius: 28,
                        onDark: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StatusPill(
                              label: 'Administrator',
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.20,
                              ),
                              foregroundColor: Colors.white,
                              icon: Icons.admin_panel_settings_outlined,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Admin workspace',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            if (user != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ResponsiveContent(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader(title: 'Platform overview'),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 640 ? 4 : 2;
                      final spacing = 12.0;
                      final cardWidth =
                          (constraints.maxWidth - (spacing * (columns - 1))) /
                          columns;

                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          SizedBox(
                            width: cardWidth,
                            child: const _MetricCard(
                              title: 'Users',
                              collectionName: 'users',
                              icon: Icons.people_rounded,
                              colors: [Color(0xFF005CFF), Color(0xFF3E7BFA)],
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: const _MetricCard(
                              title: 'Courses',
                              collectionName: 'courses',
                              icon: Icons.menu_book_rounded,
                              colors: [Color(0xFF4F46F5), Color(0xFF7C3AED)],
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: const _MetricCard(
                              title: 'Enrollments',
                              collectionName: 'enrollments',
                              icon: Icons.how_to_reg_rounded,
                              colors: [Color(0xFF10B981), Color(0xFF059669)],
                            ),
                          ),
                          SizedBox(
                            width: cardWidth,
                            child: const _MetricCard(
                              title: 'Exams',
                              collectionName: 'exams',
                              icon: Icons.quiz_rounded,
                              colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Security & governance'),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFEEF4FF), Color(0xFFF3ECFF)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFDDE5FA)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GradientIconBadge(
                          icon: Icons.admin_panel_settings_rounded,
                          colors: [AppColors.primaryBlue, AppColors.violet],
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trusted account provisioning',
                                style: TextStyle(
                                  color: AppColors.headingInk,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Teacher and administrator accounts must be '
                                'provisioned by a trusted backend or '
                                'administrator. This app cannot assign roles.',
                                style: TextStyle(
                                  color: AppColors.mutedInk,
                                  fontSize: 13.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader(title: 'Quick actions'),
                  const SizedBox(height: 12),
                  ModernPanelCard(
                    onTap: () => context.push('/admin/profile'),
                    padding: const EdgeInsets.all(14),
                    child: const Row(
                      children: [
                        SoftIconBadge(
                          icon: Icons.badge_outlined,
                          backgroundColor: AppColors.purpleBg,
                          iconColor: AppColors.linkPurple,
                        ),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Manage profile',
                                style: TextStyle(
                                  color: AppColors.headingInk,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Update your display name and profile photo',
                                style: TextStyle(
                                  color: AppColors.mutedInk,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.mutedInk,
                        ),
                      ],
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

class _MetricCard extends ConsumerWidget {
  const _MetricCard({
    required this.title,
    required this.collectionName,
    required this.icon,
    required this.colors,
  });

  final String title;
  final String collectionName;
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_adminCollectionCountProvider(collectionName));

    return ModernPanelCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIconBadge(
                icon: icon,
                size: 40,
                iconSize: 20,
                radius: 12,
                colors: colors,
              ),
              const Spacer(),
              if (count.hasError)
                IconButton(
                  tooltip: 'Retry',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => ref.invalidate(
                    _adminCollectionCountProvider(collectionName),
                  ),
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 19,
                    color: AppColors.liveRed,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          count.when(
            data: (value) => Text(
              value.toString(),
              style: const TextStyle(
                color: AppColors.headingInk,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                height: 1.05,
              ),
            ),
            loading: () => const SizedBox(
              height: 28,
              width: 28,
              child: Padding(
                padding: EdgeInsets.all(4),
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
            error: (_, _) => const Text(
              'Error',
              style: TextStyle(
                color: AppColors.liveRed,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.mutedInk,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
