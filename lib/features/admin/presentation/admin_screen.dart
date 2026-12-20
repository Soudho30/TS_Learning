import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firestore = ref.watch(firestoreProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Admin workspace')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.admin_panel_settings_outlined),
              title: Text('Teacher provisioning'),
              subtitle: Text(
                'Create Firebase Authentication users, then create users/{uid} '
                'with role: teacher.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          _CountCard(
            title: 'Users',
            future: firestore.collection('users').count().get(),
          ),
          _CountCard(
            title: 'Courses',
            future: firestore.collection('courses').count().get(),
          ),
          _CountCard(
            title: 'Enrollments',
            future: firestore.collection('enrollments').count().get(),
          ),
          _CountCard(
            title: 'Exams',
            future: firestore.collection('exams').count().get(),
          ),
        ],
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.title, required this.future});

  final String title;
  final Future<AggregateQuerySnapshot> future;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FutureBuilder<AggregateQuerySnapshot>(
        future: future,
        builder: (context, snapshot) {
          final count = snapshot.data?.count;
          return ListTile(
            title: Text(title),
            trailing: Text(count?.toString() ?? '...'),
          );
        },
      ),
    );
  }
}
