import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_failure.dart';
import '../../courses/domain/course.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _DashboardScreen(role: UserRole.student);
}

class TeacherDashboardScreen extends StatelessWidget {
  const TeacherDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _DashboardScreen(role: UserRole.teacher);
}

class _DashboardScreen extends ConsumerWidget {
  const _DashboardScreen({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentAppUserProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const EmptyStateView(
          icon: Icons.wifi_off_rounded,
          title: 'Profile unavailable',
          message:
              'Your profile could not be loaded. Check your connection and '
              'try again.',
        ),
        data: (user) {
          if (user == null) {
            return const EmptyStateView(
              icon: Icons.person_off_outlined,
              title: 'Profile unavailable',
              message: 'Please sign out and sign back in to continue.',
            );
          }

          return role == UserRole.student
              ? _StudentHomeBody(user: user)
              : _TeacherHomeBody(user: user);
        },
      ),
    );
  }
}

class _DashboardHeader extends ConsumerWidget {
  const _DashboardHeader({
    required this.user,
    required this.roleLabel,
    required this.profileRoute,
  });

  final AppUser user;
  final String roleLabel;
  final String profileRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName = user.name.trim().split(RegExp(r'\s+')).first;
    final greeting = firstName.isEmpty ? 'Welcome' : 'Welcome, $firstName';

    return GradientHeaderPanel(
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
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                HeaderIconButton(
                  icon: Icons.account_circle_outlined,
                  tooltip: 'Profile',
                  onPressed: () => context.push(profileRoute),
                ),
                const SizedBox(width: 8),
                HeaderIconButton(
                  icon: Icons.logout_rounded,
                  tooltip: 'Sign out',
                  onPressed: () => _signOut(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                UserAvatarBadge(
                  name: user.name,
                  photoUrl: user.photoUrl,
                  radius: 28,
                  onDark: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusPill(
                        label: roleLabel,
                        backgroundColor: Colors.white.withValues(alpha: 0.20),
                        foregroundColor: Colors.white,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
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
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentHomeBody extends ConsumerWidget {
  const _StudentHomeBody({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollments = ref
        .watch(studentEnrollmentsProvider)
        .maybeWhen(data: (items) => items, orElse: () => null);
    final notifications = ref
        .watch(notificationsProvider)
        .maybeWhen(data: (items) => items, orElse: () => null);
    final enrolledCount = enrollments?.length;
    final unreadCount = notifications?.where((n) => !n.read).length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _DashboardHeader(
          user: user,
          roleLabel: 'Student Dashboard',
          profileRoute: '/student/profile',
        ),
        ResponsiveContent(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Enrolled Courses',
                        value: enrolledCount?.toString() ?? '—',
                        icon: Icons.bookmark_rounded,
                        iconColor: AppColors.primaryBlue,
                        backgroundColor: AppColors.infoBg,
                        onTap: () => context.push('/student/my-courses'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        label: 'Unread Alerts',
                        value: unreadCount?.toString() ?? '—',
                        icon: Icons.notifications_active_rounded,
                        iconColor: AppColors.violet,
                        backgroundColor: AppColors.purpleBg,
                        onTap: () => context.push('/student/notifications'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Quick actions'),
                const SizedBox(height: 12),
                _ActionGrid(
                  items: [
                    _ActionTileData(
                      title: 'Explore courses',
                      subtitle: 'Browse & enroll for free',
                      icon: Icons.explore_rounded,
                      colors: const [Color(0xFF005CFF), Color(0xFF3E7BFA)],
                      onTap: () => context.push('/student/courses'),
                    ),
                    _ActionTileData(
                      title: 'My courses',
                      subtitle: 'Resume lessons & exams',
                      icon: Icons.menu_book_rounded,
                      colors: const [Color(0xFF4F46F5), Color(0xFF7C3AED)],
                      onTap: () => context.push('/student/my-courses'),
                    ),
                    _ActionTileData(
                      title: 'Live streams',
                      subtitle: 'Join YouTube live classes',
                      icon: Icons.live_tv_rounded,
                      colors: const [Color(0xFFE11D48), Color(0xFFF43F5E)],
                      onTap: () => context.push('/student/live'),
                    ),
                    _ActionTileData(
                      title: 'Notifications',
                      subtitle: unreadCount != null && unreadCount > 0
                          ? '$unreadCount unread update(s)'
                          : 'Updates & reminders',
                      icon: Icons.notifications_rounded,
                      colors: const [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                      badgeCount: unreadCount ?? 0,
                      onTap: () => context.push('/student/notifications'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Continue learning'),
                const SizedBox(height: 12),
                if (enrollments != null && enrollments.isNotEmpty)
                  _ContinueCourseCard(courseId: enrollments.first.courseId)
                else
                  _HighlightBanner(
                    icon: Icons.rocket_launch_rounded,
                    title: 'Start your first course today',
                    subtitle:
                        'Explore courses, enroll for free, and track your '
                        'learning progress.',
                    buttonLabel: 'Explore courses',
                    onPressed: () => context.push('/student/courses'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContinueCourseCard extends ConsumerWidget {
  const _ContinueCourseCard({required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courseAsync = ref.watch(courseProvider(courseId));

    return courseAsync.when(
      loading: () => const ModernPanelCard(
        child: SizedBox(
          height: 56,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      ),
      error: (error, stackTrace) => _HighlightBanner(
        icon: Icons.bookmark_rounded,
        title: 'View your enrolled courses',
        subtitle: 'Pick up right where you left off inside My courses.',
        buttonLabel: 'Open My courses',
        onPressed: () => context.push('/student/my-courses'),
      ),
      data: (course) => ModernPanelCard(
        onTap: () => context.push('/student/courses/${course.id}'),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 72,
                height: 72,
                child: course.thumbnailUrl != null
                    ? Image.network(
                        course.thumbnailUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const CourseCoverPlaceholder(height: 72),
                      )
                    : const CourseCoverPlaceholder(height: 72),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusPill(
                    label: course.category,
                    backgroundColor: AppColors.infoBg,
                    foregroundColor: AppColors.linkBlue,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.headingInk,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'By ${course.teacherName}',
                    style: const TextStyle(
                      color: AppColors.mutedInk,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SoftIconBadge(
              icon: Icons.arrow_forward_rounded,
              size: 38,
              iconSize: 19,
              radius: 12,
            ),
          ],
        ),
      ),
    );
  }
}

class _TeacherHomeBody extends ConsumerWidget {
  const _TeacherHomeBody({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref
        .watch(teacherCoursesProvider(user.uid))
        .maybeWhen(data: (items) => items, orElse: () => null);
    final total = courses?.length;
    final published = courses
        ?.where((c) => c.status == CourseStatus.published)
        .length;
    final drafts = courses
        ?.where((c) => c.status != CourseStatus.published)
        .length;

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _DashboardHeader(
          user: user,
          roleLabel: 'Teacher Dashboard',
          profileRoute: '/teacher/profile',
        ),
        ResponsiveContent(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        label: 'Courses',
                        value: total?.toString() ?? '—',
                        icon: Icons.video_library_rounded,
                        iconColor: AppColors.primaryBlue,
                        backgroundColor: AppColors.infoBg,
                        onTap: () => context.push('/teacher/courses'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: 'Published',
                        value: published?.toString() ?? '—',
                        icon: Icons.check_circle_rounded,
                        iconColor: AppColors.success,
                        backgroundColor: AppColors.successBg,
                        onTap: () => context.push('/teacher/courses'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        label: 'Drafts',
                        value: drafts?.toString() ?? '—',
                        icon: Icons.edit_note_rounded,
                        iconColor: AppColors.warning,
                        backgroundColor: AppColors.warningBg,
                        onTap: () => context.push('/teacher/courses'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader(title: 'Teacher workspace'),
                const SizedBox(height: 12),
                _ActionGrid(
                  items: [
                    _ActionTileData(
                      title: 'Manage courses',
                      subtitle: 'Lessons, exams & status',
                      icon: Icons.video_library_rounded,
                      colors: const [Color(0xFF005CFF), Color(0xFF3E7BFA)],
                      onTap: () => context.push('/teacher/courses'),
                    ),
                    _ActionTileData(
                      title: 'Create course',
                      subtitle: 'Start a new draft course',
                      icon: Icons.add_box_rounded,
                      colors: const [Color(0xFF4F46F5), Color(0xFF9327F0)],
                      onTap: () => context.push('/teacher/courses/new'),
                    ),
                    _ActionTileData(
                      title: 'Manage live streams',
                      subtitle: 'Go live on YouTube',
                      icon: Icons.live_tv_rounded,
                      colors: const [Color(0xFFE11D48), Color(0xFFF43F5E)],
                      onTap: () => context.push('/teacher/live'),
                    ),
                    _ActionTileData(
                      title: 'My profile',
                      subtitle: 'Name & profile photo',
                      icon: Icons.badge_rounded,
                      colors: const [Color(0xFF0EA5E9), Color(0xFF0284C7)],
                      onTap: () => context.push('/teacher/profile'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _HighlightBanner(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Build your next lesson',
                  subtitle:
                      'Create courses, organize lessons, and manage publishing '
                      'from one place.',
                  buttonLabel: 'Create course',
                  onPressed: () => context.push('/teacher/courses/new'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ModernPanelCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftIconBadge(
            icon: icon,
            size: 36,
            iconSize: 19,
            radius: 11,
            backgroundColor: backgroundColor,
            iconColor: iconColor,
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.headingInk,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.mutedInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTileData {
  const _ActionTileData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final int badgeCount;
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid({required this.items});

  final List<_ActionTileData> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 640 ? 4 : 2;
        final spacing = 12.0;
        final tileWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: ModernPanelCard(
                  onTap: item.onTap,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GradientIconBadge(
                            icon: item.icon,
                            size: 44,
                            iconSize: 22,
                            colors: item.colors,
                          ),
                          const Spacer(),
                          if (item.badgeCount > 0)
                            StatusPill(
                              label: item.badgeCount > 99
                                  ? '99+'
                                  : item.badgeCount.toString(),
                              backgroundColor: AppColors.liveRedBg,
                              foregroundColor: AppColors.liveRed,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.headingInk,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.mutedInk,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HighlightBanner extends StatelessWidget {
  const _HighlightBanner({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEF4FF), Color(0xFFF3ECFF)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDDE5FA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradientIconBadge(
            icon: icon,
            size: 42,
            iconSize: 22,
            colors: const [AppColors.primaryBlue, AppColors.violet],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.headingInk,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.mutedInk,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          GradientPillButton(
            label: buttonLabel,
            trailingIcon: Icons.arrow_forward_rounded,
            height: 46,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

Future<void> _signOut(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(authRepositoryProvider).signOut();
  } on AuthFailure catch (failure) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }
}
