import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class BrandLogoBadge extends StatelessWidget {
  const BrandLogoBadge({this.size = 80, this.borderWidth = 2.5, super.key});

  final double size;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFEF8F1),
        borderRadius: BorderRadius.circular(size * 0.27),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.94),
          width: borderWidth,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3805194A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        // Slightly zoomed to crop out the black outer squircle corners of the PNG.
        child: Transform.scale(
          scale: 1.09,
          child: Image.asset(
            AppColors.brandLogoAsset,
            fit: BoxFit.cover,
            semanticLabel: 'T&S Learning logo',
          ),
        ),
      ),
    );
  }
}

class GradientPillButton extends StatelessWidget {
  const GradientPillButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.trailingIcon,
    this.leadingIcon,
    this.height = 54,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 160),
      opacity: enabled || isLoading ? 1.0 : 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x404F46F5),
              blurRadius: 16,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading ? null : onPressed,
            borderRadius: BorderRadius.circular(height / 2),
            child: SizedBox(
              height: height,
              child: Center(
                child: isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.3,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (leadingIcon != null) ...[
                            Icon(leadingIcon, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                          ],
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                          if (trailingIcon != null) ...[
                            const SizedBox(width: 8),
                            Icon(trailingIcon, color: Colors.white, size: 20),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GradientHeaderPanel extends StatelessWidget {
  const GradientHeaderPanel({
    required this.child,
    this.bottomRadius = 32,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
    super.key,
  });

  final Widget child;
  final double bottomRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        bottom: Radius.circular(bottomRadius),
      ),
      child: CustomPaint(
        painter: const HeaderWavePainter(),
        child: SafeArea(
          bottom: false,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class HeaderWavePainter extends CustomPainter {
  const HeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = AppColors.headerGradient.createShader(rect),
    );

    final topLeftWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.58, 0)
      ..cubicTo(
        size.width * 0.42,
        size.height * 0.36,
        size.width * 0.18,
        size.height * 0.52,
        0,
        size.height * 0.64,
      )
      ..close();
    canvas.drawPath(
      topLeftWave,
      Paint()..color = const Color(0xFF006BFF).withValues(alpha: 0.42),
    );

    final rightWave = Path()
      ..moveTo(size.width * 0.62, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.82)
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.56,
        size.width * 0.72,
        size.height * 0.28,
        size.width * 0.62,
        0,
      )
      ..close();
    canvas.drawPath(
      rightWave,
      Paint()..color = const Color(0xFF9F4CFF).withValues(alpha: 0.35),
    );

    final ribbon = Path()
      ..moveTo(size.width * 0.82, size.height * 0.32)
      ..quadraticBezierTo(
        size.width * 0.96,
        size.height * 0.62,
        size.width,
        size.height * 0.96,
      )
      ..lineTo(size.width, size.height * 0.44)
      ..close();
    canvas.drawPath(
      ribbon,
      Paint()..color = const Color(0xFFC28BFF).withValues(alpha: 0.24),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BottomWavePainter extends CustomPainter {
  const BottomWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rightWave = Path()
      ..moveTo(0, size.height * 0.92)
      ..cubicTo(
        size.width * 0.32,
        size.height * 0.86,
        size.width * 0.64,
        size.height * 0.24,
        size.width,
        size.height * 0.14,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      rightWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            const Color(0xFF6B4BFF).withValues(alpha: 0.18),
            const Color(0xFF9E44F7).withValues(alpha: 0.58),
          ],
        ).createShader(Offset.zero & size),
    );

    final leftWave = Path()
      ..moveTo(0, size.height * 0.22)
      ..cubicTo(
        size.width * 0.26,
        size.height * 0.28,
        size.width * 0.56,
        size.height * 0.96,
        size.width * 0.96,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      leftWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0A6BFF).withValues(alpha: 0.78),
            const Color(0xFF6D7CFF).withValues(alpha: 0.42),
          ],
        ).createShader(Offset.zero & size),
    );

    final softHighlight = Path()
      ..moveTo(0, size.height * 0.58)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.42,
        size.width * 0.72,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      softHighlight,
      Paint()..color = const Color(0xFF5FA8FF).withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ModernPanelCard extends StatelessWidget {
  const ModernPanelCard({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
    this.radius = 20,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0D1B3E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class GradientIconBadge extends StatelessWidget {
  const GradientIconBadge({
    required this.icon,
    this.size = 46,
    this.iconSize = 24,
    this.colors = const [AppColors.primaryBlue, AppColors.indigo],
    this.foregroundColor = Colors.white,
    this.radius = 14,
    super.key,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final List<Color> colors;
  final Color foregroundColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.24),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: iconSize, color: foregroundColor),
    );
  }
}

class SoftIconBadge extends StatelessWidget {
  const SoftIconBadge({
    required this.icon,
    this.size = 44,
    this.iconSize = 22,
    this.backgroundColor = AppColors.infoBg,
    this.iconColor = AppColors.primaryBlue,
    this.radius = 14,
    super.key,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color backgroundColor;
  final Color iconColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    required this.label,
    this.backgroundColor = AppColors.infoBg,
    this.foregroundColor = AppColors.linkBlue,
    this.icon,
    super.key,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: foregroundColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class UserAvatarBadge extends StatelessWidget {
  const UserAvatarBadge({
    required this.name,
    this.photoUrl,
    this.radius = 26,
    this.onDark = false,
    super.key,
  });

  final String name;
  final String? photoUrl;
  final double radius;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final diameter = radius * 2;

    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: onDark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.30),
                  Colors.white.withValues(alpha: 0.14),
                ],
              )
            : AppColors.brandGradient,
        border: Border.all(
          color: onDark ? Colors.white.withValues(alpha: 0.72) : Colors.white,
          width: 2.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220D1B3E),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: photoUrl != null && photoUrl!.trim().isNotEmpty
            ? Image.network(
                photoUrl!,
                width: diameter,
                height: diameter,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _InitialsText(initials: initials, fontSize: radius * 0.78),
              )
            : _InitialsText(initials: initials, fontSize: radius * 0.78),
      ),
    );
  }
}

class _InitialsText extends StatelessWidget {
  const _InitialsText({required this.initials, required this.fontSize});

  final String initials;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.16),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SoftIconBadge(
              icon: icon,
              size: 68,
              iconSize: 32,
              radius: 22,
              backgroundColor: AppColors.infoBg,
              iconColor: AppColors.indigo,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.headingInk,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.mutedInk,
                fontSize: 14,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    required this.child,
    this.maxWidth = 880,
    super.key,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.headingInk,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class CourseCoverPlaceholder extends StatelessWidget {
  const CourseCoverPlaceholder({this.height = 140, super.key});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B5FFF), Color(0xFF5646F5), Color(0xFF9B38F5)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              top: -24,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
            ),
            Positioned(
              left: -18,
              bottom: -30,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            const Center(
              child: Icon(
                Icons.menu_book_rounded,
                size: 46,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
