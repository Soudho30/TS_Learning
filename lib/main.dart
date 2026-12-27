import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '127.0.0.1',
  );

  try {
    await Firebase.initializeApp(
      options: useFirebaseEmulators
          ? const FirebaseOptions(
              apiKey: 'demo-api-key',
              appId: '1:1234567890:android:abcdef1234567890',
              messagingSenderId: '1234567890',
              projectId: 'demo-ts-learning',
              storageBucket: 'demo-ts-learning.appspot.com',
            )
          : DefaultFirebaseOptions.currentPlatform,
    );
    if (useFirebaseEmulators) {
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      FirebaseStorage.instance.useStorageEmulator(emulatorHost, 9199);
    }
  } on FirebaseException catch (error) {
    runApp(FirebaseSetupRequiredApp(errorMessage: error.message ?? error.code));
    return;
  } on PlatformException catch (error) {
    runApp(FirebaseSetupRequiredApp(errorMessage: error.message ?? error.code));
    return;
  }
  runApp(const ProviderScope(child: TSLearningApp()));
}

class FirebaseSetupRequiredApp extends StatelessWidget {
  const FirebaseSetupRequiredApp({this.errorMessage, super.key});

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'T&S Learning',
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_off_outlined, size: 48),
                    SizedBox(height: 16),
                    Text(
                      errorMessage == null
                          ? 'Firebase is not configured for web yet.'
                          : 'Firebase could not start.',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 12),
                    Text(
                      errorMessage ??
                          'Run `flutterfire configure` for this platform, '
                              'or start the local Firebase emulators.',
                      textAlign: TextAlign.center,
                    ),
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
