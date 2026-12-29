import 'package:flutter/foundation.dart';

const useFirebaseEmulators =
    kDebugMode && bool.fromEnvironment('USE_FIREBASE_EMULATORS');

const usePostgresBackend = bool.fromEnvironment(
  'USE_POSTGRES_BACKEND',
  defaultValue: !useFirebaseEmulators,
);
const useLocalDemoAuth = kReleaseMode || bool.fromEnvironment('USE_DEMO_AUTH');
const postgresApiBaseUrl = String.fromEnvironment(
  'POSTGRES_API_URL',
  defaultValue: 'http://127.0.0.1:8080',
);

const demoStudentEmail = 'demo.student@example.com';
const demoStudentPassword = 'LearnDemo123!';

const demoTeacherEmail = 'demo.teacher@example.com';
const demoTeacherPassword = 'TeachDemo123!';

const demoAdminEmail = 'demo.admin@example.com';
const demoAdminPassword = 'AdminDemo123!';
