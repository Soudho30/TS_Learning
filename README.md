# T&S Learning

Cross-platform Flutter learning app for students and teachers. The app uses
Firebase Authentication, Cloud Firestore, Cloud Storage, Riverpod, and GoRouter.

## Firebase setup

Install the required command-line tools:

```sh
npm install --global firebase-tools
dart pub global activate flutterfire_cli
```

1. Create a Firebase project and register Android package
   `com.tslearning.ts_learning` and the iOS bundle ID configured in Xcode.
2. Install FlutterFire CLI and run configuration from the project root:

   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

   Keep the generated native configuration (`google-services.json` and
   `GoogleService-Info.plist`) in place. The Android Gradle setup must apply
   Google Services, as configured by FlutterFire CLI.
3. In Firebase Console, enable Email/Password in Authentication and create a
   Firestore database and a Storage bucket.
4. Deploy the restrictive rules and required query indexes before testing:

   ```sh
   firebase use <your-project-id>
   firebase deploy --only firestore,storage
   ```
5. Run checks and the app:

   ```sh
   flutter pub get
   flutter analyze
   flutter test
   flutter run
   ```

The app cannot connect to a real Firebase project until Firebase setup is
completed. Do not deploy the rules to production until they have been tested
against the intended Firebase project and account setup.

For Chrome, add a Web app in Firebase Console and pass its settings when
running Flutter. Get the API key, app ID, messaging sender ID, project ID,
auth domain, and storage bucket from the Web app configuration:

```powershell
flutter run -d chrome --dart-define=FIREBASE_API_KEY=YOUR_WEB_API_KEY --dart-define=FIREBASE_APP_ID=YOUR_WEB_APP_ID --dart-define=FIREBASE_MESSAGING_SENDER_ID=YOUR_SENDER_ID --dart-define=FIREBASE_PROJECT_ID=YOUR_PROJECT_ID --dart-define=FIREBASE_AUTH_DOMAIN=YOUR_PROJECT_ID.firebaseapp.com --dart-define=FIREBASE_STORAGE_BUCKET=YOUR_STORAGE_BUCKET
```

For local Chrome development, start the emulators in another terminal and run
the app with `--dart-define=USE_FIREBASE_EMULATORS=true`. The default emulator
host (`127.0.0.1`) works in Chrome and desktop builds. The login page then provides a demo student
account (`demo.student@example.com` / `LearnDemo123!`) and a one-tap sign-in
button. The account is created in the Auth emulator the first time. Teacher
and admin demo accounts must be seeded into the local emulators; they never
exist in production Firebase.

For local development, start the emulators in another terminal:

```sh
firebase emulators:start --only auth,firestore,storage --project demo-ts-learning
```

In another terminal, run the local-only seed script after the emulators start:

```powershell
node .\tool\seed_demo_accounts.mjs
```

The teacher login shows `demo.teacher@example.com` / `TeachDemo123!`, and the
admin login shows `demo.admin@example.com` / `AdminDemo123!`. The seed script
connects only to `127.0.0.1`, creates the Auth emulator users, and writes their
trusted role profiles to the Firestore emulator. It does not create production
accounts or weaken Firestore rules.

Then run the Android emulator build with:

```sh
flutter run --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
```

Use `127.0.0.1` for an iOS simulator. The Android emulator requires
`FIREBASE_EMULATOR_HOST=10.0.2.2`. The emulator configuration uses demo
Firebase options and cannot connect to a production project; messaging is
disabled while using emulators.

## Roles and account provisioning

Public registration creates student accounts only. Users cannot grant
themselves teacher or admin roles. Provision teacher and administrator
accounts through a trusted administrator or backend: create the Firebase
Authentication user, then create `users/{uid}` with `uid`, `name`, `email`,
the trusted `role` (`"teacher"` or `"admin"`), nullable `photoURL`, and
`createdAt` in Firestore. Use the same profile shape as student registration.
Do not add a role-selection control to the client as a substitute for trusted
provisioning.

Sign-in pages are role-specific: students use `/login`, teachers use
`/teacher/login`, and administrators use `/admin/login`. These routes do not
grant roles; the account's existing Firestore profile determines access. The
admin workspace provides an overview and provisioning guidance, while account
creation and role changes remain trusted backend/administrator operations.

## Implemented MVP

- Email/password sign-in, student registration, sign-out, and password reset.
- Role-specific sign-in routes, student/teacher dashboards, an admin workspace,
  profile recovery, and profile editing.
- Teacher course creation/editing, thumbnails, draft/publish/unpublish, lesson
  links/resources, and lesson ordering.
- Published course search, free enrollment, enrolled-course access, video and
  resource links, lesson completion, and course progress.
- Firestore and Storage rules restrict course/lesson management to the owning
  teacher. Free enrollment is student-created and server-rule-checked; lesson
  and progress access requires an active enrollment.

Course lists currently load at most 100 records per query. Search filters the
loaded courses locally.

## Deferred backend modules

Paid checkout is intentionally not implemented: clients cannot create
paid-course enrollments. Paid lessons remain locked until a trusted backend
verifies payment and grants enrollment. Choose a provider and implement its
server-side verification before enabling paid access. Payment and notification
collections currently deny client reads/writes. The payment backend and
notification repository interfaces are extension points only; they have no
client implementation. Production teacher/admin provisioning remains outside
the client app.
