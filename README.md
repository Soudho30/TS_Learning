# T&S Learning

Cross-platform Flutter learning app for students and teachers. Production
sign-in uses Firebase Authentication and app data is served by the PostgreSQL
API. The retained local demo can use Firebase Auth, Firestore, and Storage
emulators.

## Firebase setup

Install the required command-line tools:

```sh
npm install --global firebase-tools
dart pub global activate flutterfire_cli
```

The production Firebase project is `tands-learning`. Its Android, iOS, and Web
apps are registered, and `lib/firebase_options.dart` contains their generated
configuration. Enable Email/Password under Firebase Authentication before
sign-in. Re-run FlutterFire configuration if app registrations change.

The production app uses Firebase for identity only. Firestore in
`tands-learning` remains default-deny and is not part of the PostgreSQL data
path. Do not deploy the current Firestore exam rules: those demo rules expose
answer keys and accept client-scored attempts. Production exams use the API's
server-side grading. PostgreSQL stores thumbnail bytes, so a Firebase Storage
bucket is not required for production.

Configure `POSTGRES_API_URL` to the deployed API origin when building or
running production. Its default (`http://127.0.0.1:8080`) is for local work.
After installing dependencies, run checks and launch Chrome with:

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

The workspace's `.firebaserc` default and demo accounts target
`demo-ts-learning`; production Firebase commands must explicitly use
`--project tands-learning`.

## Local Firebase demo

The original Firestore-backed demo remains available. Start the emulators:

On Windows, the launcher starts the emulators, seeds demo teacher/admin
accounts, and opens the app in Chrome:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\run_local_web.ps1
```

The execution-policy option applies only to that PowerShell process; it does
not change the machine's policy.

```sh
firebase emulators:start --only auth,firestore,storage --project demo-ts-learning
```

Seed the demo teacher and admin profiles:

```powershell
node .\tool\seed_demo_accounts.mjs
```

The demo accounts are `demo.student@example.com` / `LearnDemo123!`,
`demo.teacher@example.com` / `TeachDemo123!`, and
`demo.admin@example.com` / `AdminDemo123!`. Emulator data does not create or
modify production accounts.

For Chrome, run with `--dart-define=USE_FIREBASE_EMULATORS=true`. For the
Android emulator, use:

```sh
flutter run --dart-define=USE_FIREBASE_EMULATORS=true --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
```

Use `127.0.0.1` for the iOS simulator.

## PostgreSQL API

The backend is in `backend/`. It verifies Firebase ID tokens, stores app data
in PostgreSQL, and keeps exam answer keys and grading server-side. No cloud
services are provisioned by this repository.

For a local Postgres-backed demo, install Docker Desktop and Node.js. Start the
Firebase Auth emulator:

```powershell
firebase emulators:start --only auth --project demo-ts-learning
```

In another terminal, build and start PostgreSQL and the API from the
repository root:

```powershell
docker compose -f .\backend\docker-compose.yml up --build -d
```

Seed teacher/admin demo roles in the local Auth emulator and database:

```powershell
$env:FIREBASE_PROJECT_ID = 'demo-ts-learning'
$env:FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
$env:DATABASE_URL = 'postgres://ts_learning:change-me@127.0.0.1:5432/ts_learning'
node .\backend\scripts\seed-demo-roles.mjs
```

Launch Flutter with Firebase Auth Emulator and the local API:

```powershell
flutter run -d chrome `
  --dart-define=USE_FIREBASE_EMULATORS=true `
  --dart-define=USE_POSTGRES_BACKEND=true `
  --dart-define=POSTGRES_API_URL=http://127.0.0.1:8080
```

The demo student can register on first sign-in. Teacher and admin accounts
are `demo.teacher@example.com` / `TeachDemo123!` and
`demo.admin@example.com` / `AdminDemo123!`.

For production, deploy the API and PostgreSQL separately, configure
`FIREBASE_PROJECT_ID=tands-learning` on the API, provision teacher/admin roles
through trusted backend operations, and provide the deployed API origin via
`POSTGRES_API_URL`. Do not use the development database password or emulator
configuration in production.

## Roles and implemented functionality

Public registration creates student accounts only. The API or local demo data
determines existing account roles; clients cannot grant teacher or admin
access. Production role provisioning is an operator-controlled backend task.

Sign-in pages are role-specific: students use `/login`, teachers use
`/teacher/login`, and administrators use `/admin/login`.

Implemented functionality includes student/teacher dashboards, account
registration and recovery, profile editing, teacher course creation and
publishing, lesson links/resources and ordering, free enrollment, progress
tracking, in-app notifications, live-stream announcements, admin metrics, and
server-graded exams in PostgreSQL mode.

Paid checkout is intentionally not implemented: clients cannot create
paid-course enrollments. Paid lessons remain locked until a trusted backend
verifies payment and grants enrollment. Push notification delivery is also
not implemented.
