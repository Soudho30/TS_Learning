import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers/firebase_providers.dart';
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
      UserRole.student => 'Welcome back',
      UserRole.teacher => 'Teacher sign in',
      UserRole.admin => 'Administrator sign in',
    };
    final subtitle = switch (portalRole) {
      UserRole.student => 'Sign in to continue learning.',
      UserRole.teacher => 'Sign in with your provisioned teacher account.',
      UserRole.admin => 'Sign in with your provisioned administrator account.',
    };

    return AuthPageFrame(
      title: title,
      subtitle: subtitle,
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
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                validator: AuthFormValidators.email,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: (value) => value == null || value.isEmpty
                    ? 'Enter your password.'
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go('/forgot-password'),
                  child: const Text('Forgot password?'),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                _ErrorMessage(_error!),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Sign in'),
              ),
              if (useFirebaseEmulators && portalRole == UserRole.student) ...[
                _DemoAccountPanel(
                  title: 'Demo student (local emulator)',
                  email: demoStudentEmail,
                  password: demoStudentPassword,
                  buttonLabel: 'Sign in as demo student',
                  onSignIn: _isSubmitting ? null : _signInWithDemoStudent,
                ),
              ],
              if (useFirebaseEmulators && portalRole == UserRole.teacher) ...[
                _DemoAccountPanel(
                  title: 'Demo teacher (local emulator)',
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
              if (useFirebaseEmulators && portalRole == UserRole.admin) ...[
                _DemoAccountPanel(
                  title: 'Demo administrator (local emulator)',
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
              const SizedBox(height: 12),
              TextButton(
                onPressed: portalRole == UserRole.student
                    ? () => context.go('/register')
                    : () => context.go('/login'),
                child: Text(
                  portalRole == UserRole.student
                      ? 'New to T&S Learning? Create an account'
                      : 'Student sign in',
                ),
              ),
              if (portalRole == UserRole.student) ...[
                const Divider(height: 28),
                TextButton(
                  onPressed: () => context.go('/teacher/login'),
                  child: const Text('Teacher sign in'),
                ),
                TextButton(
                  onPressed: () => context.go('/admin/login'),
                  child: const Text('Administrator sign in'),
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
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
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
      title: 'Create your account',
      subtitle: 'Join T&S Learning as a student.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: AuthFormValidators.name,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              validator: AuthFormValidators.email,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              decoration: const InputDecoration(
                labelText: 'Password',
                helperText: 'Use at least 8 characters.',
              ),
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: AuthFormValidators.password,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            const Text(
              'Teacher accounts are created by a trusted administrator.',
              style: TextStyle(fontSize: 13),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _ErrorMessage(_error!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create account'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('Already have an account? Sign in'),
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
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              validator: AuthFormValidators.email,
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
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send reset link'),
            ),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('Back to sign in'),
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
      child: FilledButton.tonal(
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
        child: const Text('Sign out'),
      ),
    );
  }
}

class AuthPageFrame extends StatelessWidget {
  const AuthPageFrame({
    required this.title,
    required this.subtitle,
    required this.child,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 0,
                color: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.school_outlined,
                        size: 40,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: colors.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
      textAlign: TextAlign.center,
    );
  }
}

class _InfoMessage extends StatelessWidget {
  const _InfoMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.primary),
      textAlign: TextAlign.center,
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
    return Column(
      children: [
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 12),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        SelectableText('Email: $email'),
        SelectableText('Password: $password'),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onSignIn,
          icon: const Icon(Icons.science_outlined),
          label: Text(buttonLabel),
        ),
      ],
    );
  }
}
