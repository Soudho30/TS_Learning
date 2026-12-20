import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import 'auth_form_validators.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentAppUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Your profile could not be loaded. Check your connection.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (user) => user == null
            ? const Center(child: Text('Your profile is unavailable.'))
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
    final photoUrl = widget.user.photoUrl;
    final initials = widget.user.name.isEmpty
        ? '?'
        : widget.user.name[0].toUpperCase();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 42,
              child: photoUrl == null
                  ? Text(
                      initials,
                      style: Theme.of(context).textTheme.headlineSmall,
                    )
                  : ClipOval(
                      child: Image.network(
                        photoUrl,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Center(
                          child: Text(
                            initials,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Name'),
            textCapitalization: TextCapitalization.words,
            maxLength: 100,
            validator: AuthFormValidators.name,
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: widget.user.email,
            decoration: const InputDecoration(
              labelText: 'Email',
              helperText: 'Email address changes are not available in-app.',
            ),
            readOnly: true,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _photoController,
            decoration: const InputDecoration(
              labelText: 'Profile photo URL (optional)',
              hintText: 'https://...',
            ),
            keyboardType: TextInputType.url,
            maxLength: 2048,
            validator: _photoUrlValidator,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_success != null) ...[
            const SizedBox(height: 8),
            Text(
              _success!,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save profile'),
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
