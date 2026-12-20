import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app.dart';
import 'core/config/app_config.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '127.0.0.1',
  );
  final webOptions = kIsWeb && !useFirebaseEmulators
      ? _webFirebaseOptions()
      : null;
  if (kIsWeb && !useFirebaseEmulators && webOptions == null) {
    runApp(const FirebaseSetupRequiredApp());
    return;
  }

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
          : webOptions,
    );
    if (useFirebaseEmulators) {
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
      FirebaseStorage.instance.useStorageEmulator(emulatorHost, 9199);
    }
    if (!kIsWeb && !useFirebaseEmulators) {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      FirebaseMessaging.instance.onRegistered.listen((token) async {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'fcmTokens': FieldValue.arrayUnion([token]),
              }, SetOptions(merge: true));
        }
      });
      await FirebaseMessaging.instance.register();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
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

FirebaseOptions? _webFirebaseOptions() {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  const storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  if (apiKey.isEmpty ||
      appId.isEmpty ||
      messagingSenderId.isEmpty ||
      projectId.isEmpty) {
    return null;
  }

  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    authDomain: authDomain.isEmpty ? null : authDomain,
    storageBucket: storageBucket.isEmpty ? null : storageBucket,
  );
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
                          'Configure the Firebase web app settings in '
                              'FIREBASE_API_KEY, FIREBASE_APP_ID, '
                              'FIREBASE_MESSAGING_SENDER_ID, and '
                              'FIREBASE_PROJECT_ID dart-defines, or start '
                              'the local Firebase emulators.',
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
