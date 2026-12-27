import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 290,
            child: IgnorePointer(
              child: CustomPaint(painter: _WelcomeTopWavePainter()),
            ),
          ),
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 70,
            child: IgnorePointer(
              child: CustomPaint(painter: BottomWavePainter()),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 56),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Column(
                              children: [
                                BrandLogoBadge(size: 88, borderWidth: 3),
                                SizedBox(height: 14),
                                Text(
                                  'T&S Learning',
                                  style: TextStyle(
                                    color: AppColors.headingInk,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Learn  \u2022  Practice  \u2022  Grow',
                                  style: TextStyle(
                                    color: AppColors.mutedInk,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                            const SizedBox(height: 26),
                            const _LearningShowcaseGraphic(),
                            const SizedBox(height: 26),
                            Column(
                              children: [
                                const Text(
                                  'Welcome to\nT&S Learning',
                                  style: TextStyle(
                                    color: AppColors.headingInk,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
                                    height: 1.18,
                                    letterSpacing: -0.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Your complete learning platform\n'
                                  'for a brighter future',
                                  style: TextStyle(
                                    color: AppColors.mutedInk,
                                    fontSize: 14.5,
                                    height: 1.4,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 20),
                                const _FeatureHighlights(),
                                const SizedBox(height: 26),
                                GradientPillButton(
                                  label: 'Get Started',
                                  trailingIcon: Icons.arrow_forward_rounded,
                                  onPressed: () => context.go('/login'),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    const Text(
                                      'New student? ',
                                      style: TextStyle(
                                        color: AppColors.mutedInk,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(6),
                                      onTap: () => context.go('/register'),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          'Create Account',
                                          style: TextStyle(
                                            color: AppColors.linkPurple,
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LearningShowcaseGraphic extends StatelessWidget {
  const _LearningShowcaseGraphic();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAF2FF), Color(0xFFF3ECFF)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE1E8FA)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill(
                  label: 'All-in-one Hub',
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.linkBlue,
                  icon: Icons.auto_awesome_rounded,
                ),
                const SizedBox(height: 12),
                const _MiniHighlightTile(
                  icon: Icons.play_circle_fill_rounded,
                  colors: [Color(0xFF005CFF), Color(0xFF3F6BFF)],
                  label: 'Video Lessons',
                ),
                const SizedBox(height: 8),
                const _MiniHighlightTile(
                  icon: Icons.quiz_rounded,
                  colors: [Color(0xFF5B3FE6), Color(0xFF9327F0)],
                  label: 'Live Exams',
                ),
                const SizedBox(height: 8),
                const _MiniHighlightTile(
                  icon: Icons.live_tv_rounded,
                  colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
                  label: 'Live Classes',
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 108,
            height: 138,
            decoration: BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x334F46F5),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 44,
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(99),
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

class _MiniHighlightTile extends StatelessWidget {
  const _MiniHighlightTile({
    required this.icon,
    required this.colors,
    required this.label,
  });

  final IconData icon;
  final List<Color> colors;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0D1B3E),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          GradientIconBadge(
            icon: icon,
            size: 28,
            iconSize: 16,
            radius: 9,
            colors: colors,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.headingInk,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureHighlights extends StatelessWidget {
  const _FeatureHighlights();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _FeatureCheckRow(label: 'Study Notes & Resources'),
        SizedBox(height: 9),
        _FeatureCheckRow(label: 'Interactive Learning'),
        SizedBox(height: 9),
        _FeatureCheckRow(label: 'Track Your Progress'),
      ],
    );
  }
}

class _FeatureCheckRow extends StatelessWidget {
  const _FeatureCheckRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: AppColors.primaryBlue,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 205,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.headingInk,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeTopWavePainter extends CustomPainter {
  const _WelcomeTopWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final leftWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.54, 0)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.25,
        size.width * 0.16,
        size.height * 0.58,
        0,
        size.height * 0.72,
      )
      ..close();
    canvas.drawPath(
      leftWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryBlue.withValues(alpha: 0.85),
            const Color(0xFF72B5FF).withValues(alpha: 0.25),
          ],
        ).createShader(Offset.zero & size),
    );

    final rightWave = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.68)
      ..cubicTo(
        size.width * 0.88,
        size.height * 0.42,
        size.width * 0.74,
        size.height * 0.22,
        size.width * 0.62,
        0,
      )
      ..close();
    canvas.drawPath(
      rightWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.violet.withValues(alpha: 0.78),
            const Color(0xFFC084FC).withValues(alpha: 0.22),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
