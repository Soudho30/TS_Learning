import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/providers/firebase_providers.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter(
    auth: ref.watch(firebaseAuthProvider),
    authRepository: ref.watch(authRepositoryProvider),
    onDispose: ref.onDispose,
  );
  return router;
});

class TSLearningApp extends ConsumerWidget {
  const TSLearningApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'T&S Learning',
      theme: AppTheme.light,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
