import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import 'auth_form_validators.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentAppUserProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Scaffold(
          appBar: AppBar(title: const Text('Profile')),
          body: const EmptyStateView(
            icon: Icons.wifi_off_rounded,
            title: 'Profile unavailable',
            message: 'Your profile could not be loaded. Check your connection.',
          ),
        ),
        data: (user) => user == null
            ? Scaffold(
                appBar: AppBar(title: const Text('Profile')),
                body: const EmptyStateView(
                  icon: Icons.person_off_outlined,
                  title: 'Profile unavailable',
                  message: 'Your profile is unavailable.',
                ),
              )
            : _ProfileForm(user: user),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.user});

  final AppUser user;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _photoController;
  bool _isSaving = false;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _photoController = TextEditingController(text: widget.user.photoUrl ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _photoController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
      _success = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .updateProfile(
            name: _nameController.text,
            photoUrl: _photoController.text,
          );
      if (mounted) setState(() => _success = 'Profile updated.');
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleLabel = switch (widget.user.role) {
      UserRole.student => 'Student',
      UserRole.teacher => 'Teacher',
      UserRole.admin => 'Administrator',
    };

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 36),
        children: [
          GradientHeaderPanel(
            padding: const EdgeInsets.fromLTRB(12, 8, 20, 28),
            child: ResponsiveContent(
              maxWidth: 640,
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Back',
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'My profile',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  UserAvatarBadge(
                    name: widget.user.name,
                    photoUrl: widget.user.photoUrl,
                    radius: 42,
                    onDark: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.user.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.user.email,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  StatusPill(
                    label: roleLabel,
                    backgroundColor: Colors.white.withValues(alpha: 0.20),
                    foregroundColor: Colors.white,
                  ),
                ],
              ),
            ),
          ),
          ResponsiveContent(
            maxWidth: 640,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ModernPanelCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionHeader(title: 'Account details'),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          textCapitalization: TextCapitalization.words,
                          maxLength: 100,
                          validator: AuthFormValidators.name,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          initialValue: widget.user.email,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            helperText:
                                'Email address changes are not available '
                                'in-app.',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          readOnly: true,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _photoController,
                          decoration: const InputDecoration(
                            labelText: 'Profile photo URL (optional)',
                            hintText: 'https://...',
                            prefixIcon: Icon(Icons.link_rounded),
                          ),
                          keyboardType: TextInputType.url,
                          maxLength: 2048,
                          validator: _photoUrlValidator,
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.liveRedBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.liveRed,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  if (_success != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _success!,
                        style: const TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  GradientPillButton(
                    label: 'Save profile',
                    leadingIcon: Icons.check_rounded,
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _photoUrlValidator(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasAuthority || uri.scheme != 'https') {
      return 'Enter a valid https URL.';
    }
    return null;
  }
}
