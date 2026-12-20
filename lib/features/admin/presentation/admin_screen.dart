import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin workspace'),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push('/admin/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              try {
                await ref.read(authRepositoryProvider).signOut();
              } on AuthFailure catch (failure) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(failure.message)));
                }
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.admin_panel_settings_outlined),
              title: Text('Trusted account provisioning'),
              subtitle: Text(
                'Teacher and administrator accounts must be provisioned by a '
                'trusted backend or administrator. This app cannot assign '
                'roles.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _CountCard(title: 'Users', collectionName: 'users'),
          const _CountCard(title: 'Courses', collectionName: 'courses'),
          const _CountCard(title: 'Enrollments', collectionName: 'enrollments'),
          const _CountCard(title: 'Exams', collectionName: 'exams'),
        ],
      ),
    );
  }
}

class _CountCard extends ConsumerWidget {
  const _CountCard({required this.title, required this.collectionName});

  final String title;
  final String collectionName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_adminCollectionCountProvider(collectionName));
    return Card(
      child: count.when(
        data: (value) =>
            ListTile(title: Text(title), trailing: Text(value.toString())),
        loading: () => ListTile(
          title: Text(title),
          trailing: const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        error: (error, stackTrace) => ListTile(
          title: Text(title),
          subtitle: Text('Could not load count: $error'),
          trailing: IconButton(
            tooltip: 'Retry',
            onPressed: () =>
                ref.invalidate(_adminCollectionCountProvider(collectionName)),
            icon: const Icon(Icons.refresh),
          ),
        ),
      ),
    );
  }
}
