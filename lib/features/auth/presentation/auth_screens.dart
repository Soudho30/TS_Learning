import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import 'auth_form_validators.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.portalRole = UserRole.student, super.key});

  final UserRole portalRole;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _error;

  UserRole get portalRole => widget.portalRole;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithDemoStudent() async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await ref.read(authRepositoryProvider).signInWithDemoStudent();
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithDemoCredentials({
    required String email,
    required String password,
  }) async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password);
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signOutForPortalMismatch() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedInRole = ref
        .watch(currentAppUserProvider)
        .maybeWhen(data: (user) => user?.role, orElse: () => null);
    final isWrongPortalAccount =
        portalRole != UserRole.student &&
        signedInRole != null &&
        signedInRole != portalRole;
    final title = switch (portalRole) {
      UserRole.student => 'Welcome Back',
      UserRole.teacher => 'Teacher sign in',
      UserRole.admin => 'Administrator sign in',
    };
    final subtitle = switch (portalRole) {
      UserRole.student => 'Login to continue your learning journey',
      UserRole.teacher => 'Sign in with your provisioned teacher account.',
      UserRole.admin => 'Sign in with your provisioned administrator account.',
    };

    return AuthPageFrame(
      title: title,
      subtitle: subtitle,
      onBack: portalRole == UserRole.student
          ? () => context.go('/welcome')
          : () => context.go('/login'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isWrongPortalAccount) ...[
              const _InfoMessage(
                'This account does not have access to this portal. Sign out '
                'and use an account provisioned for the correct role.',
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                _ErrorMessage(_error!),
              ],
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _signOutForPortalMismatch,
                child: const Text('Sign out and use another account'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to student sign in'),
              ),
            ] else ...[
              LabeledAuthField(
                controller: _emailController,
                label: 'Email Address',
                hintText: 'Enter your email',
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                validator: AuthFormValidators.email,
              ),
              const SizedBox(height: 14),
              LabeledAuthField(
                controller: _passwordController,
                label: 'Password',
                hintText: 'Enter your password',
                icon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your password.'
                    : null,
                onSubmitted: (_) => _submit(),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.headingInk.withValues(alpha: 0.72),
                    size: 21,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _ErrorMessage(_error!),
              ],
              const SizedBox(height: 22),
              GradientPillButton(
                label: 'Sign In',
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _submit,
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/forgot-password'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.linkBlue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: const Text(
                    'Forgot your password?',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              if (portalRole == UserRole.student) ...[
                _DemoAccountPanel(
                  title: 'Demo student',
                  email: demoStudentEmail,
                  password: demoStudentPassword,
                  buttonLabel: 'Sign in as demo student',
                  onSignIn: _isSubmitting
                      ? null
                      : () => _signInWithDemoCredentials(
                          email: demoStudentEmail,
                          password: demoStudentPassword,
                        ),
                ),
              ],
              if (portalRole == UserRole.teacher) ...[
                _DemoAccountPanel(
                  title: 'Demo teacher',
                  email: demoTeacherEmail,
                  password: demoTeacherPassword,
                  buttonLabel: 'Sign in as demo teacher',
                  onSignIn: _isSubmitting
                      ? null
                      : () => _signInWithDemoCredentials(
                          email: demoTeacherEmail,
                          password: demoTeacherPassword,
                        ),
                ),
              ],
              if (portalRole == UserRole.admin) ...[
                _DemoAccountPanel(
                  title: 'Demo administrator',
                  email: demoAdminEmail,
                  password: demoAdminPassword,
                  buttonLabel: 'Sign in as demo administrator',
                  onSignIn: _isSubmitting
                      ? null
                      : () => _signInWithDemoCredentials(
                          email: demoAdminEmail,
                          password: demoAdminPassword,
                        ),
                ),
              ],
              if (portalRole == UserRole.student) ...[
                const _AllDemoCredentialsPanel(),
              ],
              const SizedBox(height: 18),
              if (portalRole == UserRole.student) ...[
                const _LabeledDivider(label: 'Other portals'),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _PortalChipButton(
                      icon: Icons.co_present_outlined,
                      label: 'Teacher sign in',
                      onPressed: () => context.go('/teacher/login'),
                    ),
                    _PortalChipButton(
                      icon: Icons.admin_panel_settings_outlined,
                      label: 'Administrator sign in',
                      onPressed: () => context.go('/admin/login'),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      "Don't have an account? ",
                      style: TextStyle(color: AppColors.mutedInk, fontSize: 14),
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
                          'Sign Up',
                          style: TextStyle(
                            color: AppColors.linkPurple,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/login'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.linkPurple,
                    ),
                    child: const Text(
                      'Student sign in',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .registerStudent(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageFrame(
      title: 'Create Account',
      subtitle: 'Join T&S Learning today',
      onBack: () => context.go('/login'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledAuthField(
              controller: _nameController,
              label: 'Full Name',
              hintText: 'Enter your name',
              icon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: AuthFormValidators.name,
            ),
            const SizedBox(height: 12),
            LabeledAuthField(
              controller: _emailController,
              label: 'Email Address',
              hintText: 'Enter your email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              validator: AuthFormValidators.email,
            ),
            const SizedBox(height: 12),
            LabeledAuthField(
              controller: _passwordController,
              label: 'Password',
              hintText: 'Create a password (8+ chars)',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: AuthFormValidators.password,
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.headingInk.withValues(alpha: 0.72),
                  size: 21,
                ),
              ),
            ),
            const SizedBox(height: 12),
            LabeledAuthField(
              controller: _confirmPasswordController,
              label: 'Confirm Password',
              hintText: 'Confirm your password',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Confirm your password.';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match.';
                }
                return null;
              },
              onSubmitted: (_) => _submit(),
              suffixIcon: IconButton(
                tooltip: _obscureConfirmPassword
                    ? 'Show password'
                    : 'Hide password',
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.headingInk.withValues(alpha: 0.72),
                  size: 21,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _InfoMessage(
              'Teacher accounts are created by a trusted administrator.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _ErrorMessage(_error!),
            ],
            const SizedBox(height: 20),
            GradientPillButton(
              label: 'Sign Up',
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Already have an account? ',
                  style: TextStyle(color: AppColors.mutedInk, fontSize: 14),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => context.go('/login'),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Text(
                      'Sign In',
                      style: TextStyle(
                        color: AppColors.linkPurple,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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

class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  ConsumerState<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

class _PasswordResetScreenState extends ConsumerState<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordReset(_emailController.text);
      if (mounted) setState(() => _sent = true);
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageFrame(
      title: 'Reset your password',
      subtitle: 'We will email you a link to reset it.',
      onBack: () => context.go('/login'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledAuthField(
              controller: _emailController,
              label: 'Email Address',
              hintText: 'Enter your email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: AuthFormValidators.email,
              onSubmitted: (_) => _submit(),
            ),
            if (_sent) ...[
              const SizedBox(height: 16),
              const _InfoMessage(
                'If an account exists for this address, reset instructions '
                'have been sent.',
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              _ErrorMessage(_error!),
            ],
            const SizedBox(height: 22),
            GradientPillButton(
              label: 'Send reset link',
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _submit,
            ),
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('Back to sign in'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileRecoveryScreen extends ConsumerWidget {
  const ProfileRecoveryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AuthPageFrame(
      title: 'Profile unavailable',
      subtitle:
          'Your sign-in is valid, but your learning profile could not be '
          'loaded. Please contact support.',
      child: GradientPillButton(
        label: 'Sign out',
        onPressed: () async {
          try {
            await ref.read(authRepositoryProvider).signOut();
            if (context.mounted) context.go('/login');
          } on AuthFailure catch (failure) {
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(failure.message)));
            }
          }
        },
      ),
    );
  }
}

class AuthPageFrame extends StatelessWidget {
  const AuthPageFrame({
    required this.title,
    required this.subtitle,
    required this.child,
    this.onBack,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.deepBlue,
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: HeaderWavePainter()),
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final minSheetHeight = (constraints.maxHeight - 180).clamp(
                  0.0,
                  double.infinity,
                );

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            if (onBack != null)
                              Align(
                                alignment: Alignment.topLeft,
                                child: IconButton(
                                  tooltip: 'Back',
                                  onPressed: onBack,
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                              ),
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  BrandLogoBadge(size: 82),
                                  SizedBox(height: 12),
                                  Text(
                                    'T&S Learning',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 27,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.2,
                                      height: 1.15,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Learn  \u2022  Practice  \u2022  Grow',
                                    style: TextStyle(
                                      color: Color(0xEBFFFFFF),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(minHeight: minSheetHeight),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(36),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x1F0A1B4D),
                                blurRadius: 24,
                                offset: Offset(0, -6),
                              ),
                            ],
                          ),
                          child: CustomPaint(
                            painter: const _SheetBottomWavePainter(),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 440,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    24,
                                    28,
                                    24,
                                    68 + bottomInset,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          color: AppColors.headingInk,
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        subtitle,
                                        style: const TextStyle(
                                          color: AppColors.mutedInk,
                                          fontSize: 14,
                                          height: 1.35,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 24),
                                      child,
                                    ],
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
              },
            ),
          ),
        ],
      ),
    );
  }
}

class LabeledAuthField extends StatefulWidget {
  const LabeledAuthField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.icon,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.obscureText = false,
    this.validator,
    this.onSubmitted,
    this.suffixIcon,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final IconData icon;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool obscureText;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  @override
  State<LabeledAuthField> createState() => _LabeledAuthFieldState();
}

class _LabeledAuthFieldState extends State<LabeledAuthField> {
  final _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted && _isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return FormField<String>(
      initialValue: widget.controller.text,
      validator: (_) => widget.validator?.call(widget.controller.text),
      builder: (field) {
        final hasError = field.hasError;
        final borderColor = hasError
            ? errorColor
            : _isFocused
            ? AppColors.primaryBlue
            : AppColors.border;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => _focusNode.requestFocus(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(
                  left: 14,
                  right: widget.suffixIcon != null ? 4 : 14,
                  top: 10,
                  bottom: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: _isFocused || hasError ? 1.5 : 1.1,
                  ),
                  boxShadow: _isFocused
                      ? const [
                          BoxShadow(
                            color: Color(0x14005CFF),
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.icon,
                      size: 22,
                      color: _isFocused
                          ? AppColors.primaryBlue
                          : AppColors.headingInk,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.label,
                            style: TextStyle(
                              color: hasError
                                  ? errorColor
                                  : _isFocused
                                  ? AppColors.primaryBlue
                                  : AppColors.headingInk,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          TextField(
                            controller: widget.controller,
                            focusNode: _focusNode,
                            keyboardType: widget.keyboardType,
                            textInputAction: widget.textInputAction,
                            textCapitalization: widget.textCapitalization,
                            autofillHints: widget.autofillHints,
                            obscureText: widget.obscureText,
                            onChanged: field.didChange,
                            onSubmitted: widget.onSubmitted,
                            style: const TextStyle(
                              color: AppColors.headingInk,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: false,
                              hintText: widget.hintText,
                              hintStyle: const TextStyle(
                                color: AppColors.hintInk,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w400,
                              ),
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.suffixIcon != null) widget.suffixIcon!,
                  ],
                ),
              ),
            ),
            if (hasError) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  field.errorText!,
                  style: TextStyle(color: errorColor, fontSize: 12.5),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _SheetBottomWavePainter extends CustomPainter {
  const _SheetBottomWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    const waveHeight = 64.0;
    if (size.height < waveHeight) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, size.height - waveHeight);
    const BottomWavePainter().paint(canvas, Size(size.width, waveHeight));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LabeledDivider extends StatelessWidget {
  const _LabeledDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFFE3E7F0), thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.mutedInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const Expanded(child: Divider(color: Color(0xFFE3E7F0), thickness: 1)),
      ],
    );
  }
}

class _PortalChipButton extends StatelessWidget {
  const _PortalChipButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.headingInk,
        side: const BorderSide(color: AppColors.border),
        backgroundColor: AppColors.surfaceSoft,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 18, color: AppColors.indigo),
      label: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer
            .withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(
          color: Theme.of(context).colorScheme.error,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _InfoMessage extends StatelessWidget {
  const _InfoMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.linkBlue,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _DemoAccountPanel extends StatelessWidget {
  const _DemoAccountPanel({
    required this.title,
    required this.email,
    required this.password,
    required this.buttonLabel,
    required this.onSignIn,
  });

  final String title;
  final String email;
  final String password;
  final String buttonLabel;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.headingInk,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          SelectableText(
            'Email: $email',
            style: const TextStyle(color: AppColors.mutedInk, fontSize: 13),
          ),
          SelectableText(
            'Password: $password',
            style: const TextStyle(color: AppColors.mutedInk, fontSize: 13),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onSignIn,
            icon: const Icon(Icons.science_outlined, size: 18),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}

class _AllDemoCredentialsPanel extends StatelessWidget {
  const _AllDemoCredentialsPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Demo credentials',
            style: TextStyle(
              color: AppColors.headingInk,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 10),
          _DemoCredentialRow(
            role: 'Student',
            email: demoStudentEmail,
            password: demoStudentPassword,
          ),
          SizedBox(height: 8),
          _DemoCredentialRow(
            role: 'Teacher',
            email: demoTeacherEmail,
            password: demoTeacherPassword,
          ),
          SizedBox(height: 8),
          _DemoCredentialRow(
            role: 'Admin',
            email: demoAdminEmail,
            password: demoAdminPassword,
          ),
        ],
      ),
    );
  }
}

class _DemoCredentialRow extends StatelessWidget {
  const _DemoCredentialRow({
    required this.role,
    required this.email,
    required this.password,
  });

  final String role;
  final String email;
  final String password;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          role,
          style: const TextStyle(
            color: AppColors.headingInk,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        SelectableText(
          'Email: $email',
          style: const TextStyle(color: AppColors.mutedInk, fontSize: 12.5),
        ),
        SelectableText(
          'Password: $password',
          style: const TextStyle(color: AppColors.mutedInk, fontSize: 12.5),
        ),
      ],
    );
  }
}
