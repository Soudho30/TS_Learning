const projectId = 'demo-ts-learning';
const authBaseUrl = 'http://127.0.0.1:9099';
const firestoreBaseUrl = 'http://127.0.0.1:8080';
const apiKey = 'demo-api-key';

const demoAccounts = [
  {
    email: 'demo.teacher@example.com',
    password: 'TeachDemo123!',
    name: 'Demo Teacher',
    role: 'teacher',
  },
  {
    email: 'demo.admin@example.com',
    password: 'AdminDemo123!',
    name: 'Demo Administrator',
    role: 'admin',
  },
];

async function requestJson(url, options = {}) {
  const response = await fetch(url, options);
  const body = await response.json().catch(() => ({}));
  if (!response.ok) {
    const message = body.error?.message ?? `${response.status} ${response.statusText}`;
    throw new Error(message);
  }
  return body;
}

async function getOrCreateAuthUser({ email, password }) {
  const request = {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  };
  const signUpUrl =
    `${authBaseUrl}/identitytoolkit.googleapis.com/v1/accounts:signUp` +
    `?key=${apiKey}`;

  try {
    return await requestJson(signUpUrl, request);
  } catch (error) {
    if (error.message !== 'EMAIL_EXISTS') {
      throw error;
    }
  }

  const signInUrl =
    `${authBaseUrl}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword` +
    `?key=${apiKey}`;
  return requestJson(signInUrl, request);
}

async function seedProfile(account) {
  const authUser = await getOrCreateAuthUser(account);
  const profileUrl =
    `${firestoreBaseUrl}/v1/projects/${projectId}/databases/(default)` +
    `/documents/users/${authUser.localId}`;

  await requestJson(profileUrl, {
    method: 'PATCH',
    headers: {
      Authorization: 'Bearer owner',
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      fields: {
        uid: { stringValue: authUser.localId },
        name: { stringValue: account.name },
        email: { stringValue: account.email },
        role: { stringValue: account.role },
        photoURL: { nullValue: null },
        createdAt: { timestampValue: new Date().toISOString() },
      },
    }),
  });

  const profile = await requestJson(profileUrl, {
    headers: { Authorization: 'Bearer owner' },
  });
  if (profile.fields?.role?.stringValue !== account.role) {
    throw new Error(`The ${account.role} profile was not saved correctly.`);
  }

  console.log(`Seeded ${account.role}: ${account.email}`);
}

try {
  for (const account of demoAccounts) {
    await seedProfile(account);
  }
  console.log('Demo roles exist only in the local Firebase emulators.');
} catch (error) {
  console.error(
    'Could not seed demo accounts. Start the Auth and Firestore emulators ' +
      `for ${projectId} first. ${error.message}`,
  );
  process.exitCode = 1;
}
